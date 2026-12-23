"""The support server's tests. Standard library only, and nothing here reaches AWS:

    python3 -m unittest discover infrastructure/support
"""

import base64
import contextlib
import io
import json
import os
import pathlib
import types
import unittest
from unittest import mock

import handler

# The same file `SupportRequestTests` checks the app's own message against, so neither side can change
# the fields without the other's tests failing.
FIXTURE = pathlib.Path(__file__).parents[2] / "PocketTests/Fixtures/support-message.json"

INBOX = "inbox@example.org"
SENDER = "Red Moon support form <support-form@example.org>"


class SESError(Exception):
    """What `botocore` raises: a code in `response`, and text that quotes the address."""

    def __init__(self, name):
        super().__init__(f"{name}: player@example.com is not a valid address")
        self.response = {"Error": {"Code": name, "Message": str(self)}}


class HandlerTests(unittest.TestCase):
    def setUp(self):
        self.ses = mock.Mock()
        self.sent = json.loads(FIXTURE.read_text(encoding="utf-8"))
        for patch in (
            mock.patch.dict(os.environ, {"SUPPORT_INBOX": INBOX, "SENDER": SENDER}),
            mock.patch.object(handler, "ses", return_value=self.ses),
        ):
            patch.start()
            self.addCleanup(patch.stop)

    def post(self, body=None, **changes):
        """Posts the fixture with `changes`, or `body` as it is. Keeps the log for the test to read."""
        if body is None:
            body = json.dumps({**self.sent, **changes})
        event = {"body": body, "isBase64Encoded": False}
        log = io.StringIO()
        with contextlib.redirect_stdout(log):
            answer = handler.handler(event, types.SimpleNamespace(aws_request_id="request-1"))
        self.log = log.getvalue()
        return answer

    def email(self):
        self.ses.send_email.assert_called_once()
        return self.ses.send_email.call_args.kwargs

    def body(self):
        return self.email()["Content"]["Simple"]["Body"]["Text"]["Data"]

    def subject(self):
        return self.email()["Content"]["Simple"]["Subject"]["Data"]

    def assert_refused(self, answer, status, field):
        self.assertEqual(answer["statusCode"], status)
        (error,) = json.loads(answer["body"])["errors"]
        self.assertEqual(error["field"], field)
        self.assertTrue(error["message"])
        self.ses.send_email.assert_not_called()

    # MARK: what is sent

    def test_a_message_becomes_one_email_to_the_support_inbox(self):
        answer = self.post()

        self.assertEqual(answer, {"statusCode": 204})
        self.assertEqual(self.email()["Destination"], {"ToAddresses": [INBOX]})
        self.assertEqual(self.email()["FromEmailAddress"], SENDER)
        self.assertEqual(self.email()["ReplyToAddresses"], ["player@example.com"])
        self.assertEqual(self.subject(), "Red Moon Practice 1.2 (4) — support")
        self.assertTrue(self.body().startswith("The loop keeps jumping back a bar.\n"))

    def test_everything_the_app_sends_is_in_the_email(self):
        self.post()
        for field, value in self.sent.items():
            self.assertIn(value, self.body(), f"{field} is sent and the inbox never sees it")

    def test_a_field_the_server_does_not_know_is_left_out_not_refused(self):
        answer = self.post(somethingNew="a value from a later version")
        self.assertEqual(answer["statusCode"], 204)
        self.assertNotIn("a value from a later version", self.body())

    def test_no_crash_line_unless_the_player_sent_one(self):
        del self.sent["diagnostics"]
        self.post()
        self.assertNotIn("Crashes", self.body())

    def test_the_message_is_trimmed_and_keeps_its_own_line_breaks(self):
        self.post(message="\n  One.\r\nTwo.\rThree. \n")
        self.assertTrue(self.body().startswith("One.\nTwo.\nThree.\n\n"))

    def test_half_an_emoji_and_control_characters_do_not_stop_a_message(self):
        self.post(body=json.dumps({**self.sent, "message": "Stuck\ud83d here\x00"}))
        self.assertTrue(self.body().startswith("Stuck? here\n"))

    def test_a_base64_body_is_read(self):
        # API Gateway encodes a body it takes for binary.
        encoded = base64.b64encode(json.dumps(self.sent).encode()).decode()
        event = {"body": encoded, "isBase64Encoded": True}
        with contextlib.redirect_stdout(io.StringIO()):
            answer = handler.handler(event, types.SimpleNamespace(aws_request_id="request-1"))
        self.assertEqual(answer["statusCode"], 204)
        self.assertIn(self.sent["message"], self.body())

    # MARK: a detail about the phone never refuses a message

    def test_the_dash_the_app_sends_for_an_unknown_version_is_fine(self):
        answer = self.post(appVersion="—", deviceModel="—")
        self.assertEqual(answer["statusCode"], 204)
        self.assertEqual(self.subject(), "Red Moon Practice — — support")

    def test_a_line_break_in_the_version_cannot_reach_the_subject(self):
        self.post(appVersion="1.7\r\nBcc: someone@example.net")
        self.assertEqual(self.subject(), "Red Moon Practice 1.7 Bcc: someone@example.net — support")

    def test_missing_wrong_and_endless_details_are_tidied(self):
        del self.sent["iosVersion"]
        answer = self.post(appVersion=17, deviceModel="x" * 5000, diagnostics="y" * 5000)
        self.assertEqual(answer["statusCode"], 204)
        self.assertIn("App: —\niOS: —\n", self.body())
        self.assertLess(len(self.body()), 600)

    # MARK: what is refused

    def test_addresses_the_app_accepts_are_accepted(self):
        for address in ("a@b.co", "first.last+tag@sub.domain.co.uk", "  player@example.com  "):
            with self.subTest(address):
                self.ses.reset_mock()
                self.assertEqual(self.post(replyAddress=address)["statusCode"], 204)
                self.assertEqual(self.email()["ReplyToAddresses"], [address.strip()])

    def test_a_bad_address_is_refused_with_a_reason(self):
        for address in (
            "me@gmail", "player.example.com", "@example.com", "player@", "a@b@example.com",
            "player name@example.com", "player@example.com\nBcc: someone@example.net",
            "player@example.com\u2028x", "", "x" * 250 + "@a.co", None, 7, ["a@b.co"],
        ):
            with self.subTest(address):
                self.assert_refused(self.post(replyAddress=address), 422, "replyAddress")

    def test_an_empty_message_is_refused(self):
        for message in ("", " \n\t ", None, 7, "\x00"):
            with self.subTest(message):
                self.assert_refused(self.post(message=message), 422, "message")

    def test_the_longest_message_is_sent_and_one_more_character_is_not(self):
        self.assertEqual(self.post(message="x" * handler.MAX_MESSAGE)["statusCode"], 204)
        self.ses.reset_mock()
        self.assert_refused(self.post(message="x" * (handler.MAX_MESSAGE + 1)), 422, "message")

    def test_the_longest_message_fits_in_the_body_limit_in_any_alphabet(self):
        # The app's encoder writes these as they are, at up to four bytes each.
        longest = json.dumps({**self.sent, "message": "🎸" * handler.MAX_MESSAGE}, ensure_ascii=False)
        self.assertEqual(self.post(body=longest)["statusCode"], 204)

    def test_an_oversized_body_is_refused_before_it_is_read(self):
        with mock.patch.object(handler.json, "loads") as loads:
            answer = self.post(body="x" * (handler.MAX_BODY_BYTES + 1))
        loads.assert_not_called()
        self.assert_refused(answer, 413, "message")

    def test_a_body_that_is_not_a_message_is_refused(self):
        for body in ("", "hello", "[]", "null", '"text"', "[" * 90_000):
            with self.subTest(body[:10]):
                self.assert_refused(self.post(body=body), 400, "message")

    def test_a_body_nested_too_deep_to_read_is_refused(self):
        # How deep is too deep depends on the Python build, so this stands in for one that is.
        with mock.patch.object(handler.json, "loads", side_effect=RecursionError):
            answer = self.post(body="[]")
        self.assert_refused(answer, 400, "message")

    # MARK: when SES says no

    def test_a_failed_send_is_an_error_the_app_can_see(self):
        self.ses.send_email.side_effect = SESError("TooManyRequestsException")
        self.assertEqual(self.post(), {"statusCode": 502})
        self.ses.send_email.assert_called_once()

    def test_a_reply_address_ses_will_not_take_still_gets_through(self):
        self.ses.send_email.side_effect = [SESError("BadRequestException"), None]
        self.assertEqual(self.post()["statusCode"], 204)
        first, second = self.ses.send_email.call_args_list
        self.assertIn("ReplyToAddresses", first.kwargs)
        self.assertNotIn("ReplyToAddresses", second.kwargs)
        self.assertIn("player@example.com", second.kwargs["Content"]["Simple"]["Body"]["Text"]["Data"])

    # MARK: what is kept

    def test_the_log_holds_the_outcome_and_nothing_about_the_player(self):
        outcomes = {
            "sent": lambda: self.post(),
            "refused": lambda: self.post(replyAddress="player@example"),
            "failed": lambda: self.fail_then_post("TooManyRequestsException"),
            "sent without a Reply-To": lambda: self.fail_then_post("BadRequestException", None),
        }
        for name, post in outcomes.items():
            with self.subTest(name):
                answer = post()
                line = json.loads(self.log)
                self.assertEqual(set(line), {"requestId", "status", "reason"})
                self.assertEqual(line["requestId"], "request-1")
                self.assertEqual(line["status"], answer["statusCode"])
                for private in ("player", "example", "loop", "iPhone", "18.5", "1.2 (4)", "crashes"):
                    self.assertNotIn(private, self.log)

    def fail_then_post(self, name, *then):
        self.ses.send_email.side_effect = [SESError(name), *then]
        return self.post()


if __name__ == "__main__":
    unittest.main()
