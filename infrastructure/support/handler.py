"""Red Moon's support form: check a message, email it to the support inbox, keep nothing (ADR 0350).

The app posts to `POST /v1/support`. This sends one email through Amazon SES and forgets it, so the
inbox is the only record. The logs get a request ID, a status and a reason code. They never get the
message, an address, a device, or an SES error's own text, which can quote an address.
"""

import base64
import functools
import json
import os
import re

MAX_BODY_BYTES = 100_000
MAX_MESSAGE = 20_000
MAX_ADDRESS = 254

# A typo catcher, not a validator (ADR 0161 D2): one @, something either side of it, and a dot in the
# domain. Used with `fullmatch`, so no space or line break gets into the Reply-To header.
ADDRESS = re.compile(r"[^\s@]+@[^\s@]+\.[^\s@]+")

# Control characters an email can't carry. Tabs and line breaks stay: people type them.
UNSENDABLE = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]")


class Refused(Exception):
    """A message we won't send. `detail` finishes the app's sentence, "The reply came back: …"."""

    def __init__(self, status, reason, field, detail):
        super().__init__(reason)
        self.status, self.reason, self.field, self.detail = status, reason, field, detail


def handler(event, context):
    try:
        mail = read(event)
    except Refused as refusal:
        errors = [{"field": refusal.field, "message": refusal.detail}]
        return answer(context, refusal.status, refusal.reason, errors)
    try:
        return answer(context, 204, send(mail))
    except Exception as error:  # pylint: disable=broad-except
        return answer(context, 502, f"not sent: {code(error)}")


def read(event):
    """The email to send, or `Refused`. Only the message and the reply address can be refused."""
    body = event.get("body") or ""
    raw = base64.b64decode(body) if event.get("isBase64Encoded") else body.encode("utf-8", "replace")
    if len(raw) > MAX_BODY_BYTES:
        raise Refused(413, "too big", "message", "the message is too long")
    try:
        sent = json.loads(raw)
    except (ValueError, RecursionError):
        sent = None
    if not isinstance(sent, dict):
        raise Refused(400, "not a message", "message", "the message couldn't be read")

    message = text(sent.get("message"))
    if not message:
        raise Refused(422, "no message", "message", "the message is empty")
    if len(message) > MAX_MESSAGE:
        raise Refused(422, "message too long", "message", "the message is too long")

    address = text(sent.get("replyAddress"))
    if len(address) > MAX_ADDRESS or not ADDRESS.fullmatch(address):
        raise Refused(422, "bad address", "replyAddress", "that email address doesn't look right")

    app_version = line(sent.get("appVersion"), 40)
    details = [
        f"Reply to: {address}",
        f"App: {app_version}",
        f"iOS: {line(sent.get('iosVersion'), 40)}",
        f"Device: {line(sent.get('deviceModel'), 40)}",
    ]
    # Only when the player switched it on (ADR 0183), so its absence says they didn't.
    if text(sent.get("diagnostics")):
        details.append(f"Crashes and freezes: {line(sent['diagnostics'], 300)}")

    return {
        "address": address,
        "subject": f"Red Moon Practice {app_version} — support",
        "body": "\n".join([message, "", "————", *details]),
    }


def text(value):
    """What was typed, trimmed, without anything an email can't carry. Not a string reads as empty."""
    if not isinstance(value, str):
        return ""
    whole = value.encode("utf-8", "replace").decode("utf-8")  # half an emoji can't be encoded
    return UNSENDABLE.sub("", whole.replace("\r\n", "\n").replace("\r", "\n")).strip()


def line(value, limit):
    """One short line, whatever arrived: a detail about the phone is never a reason to refuse."""
    return " ".join(text(value).split())[:limit] or "—"


def send(mail):
    """Emails it to the support inbox, and returns the reason code to log."""
    request = {
        "FromEmailAddress": os.environ["SENDER"],
        "Destination": {"ToAddresses": [os.environ["SUPPORT_INBOX"]]},
        "Content": {
            "Simple": {
                "Subject": {"Data": mail["subject"], "Charset": "UTF-8"},
                "Body": {"Text": {"Data": mail["body"], "Charset": "UTF-8"}},
            }
        },
    }
    try:
        ses().send_email(ReplyToAddresses=[mail["address"]], **request)
        return "sent"
    except Exception as error:  # pylint: disable=broad-except
        if code(error) not in ("BadRequestException", "MessageRejected"):
            raise
    # SES doesn't take every working address as a Reply-To. The body carries it too, so send without.
    ses().send_email(**request)
    return "sent without a Reply-To"


@functools.cache
def ses():
    """The SES client, made once per container. `boto3` comes with the Lambda runtime."""
    import boto3  # pylint: disable=import-outside-toplevel
    from botocore.config import Config  # pylint: disable=import-outside-toplevel

    retries = {"mode": "standard", "total_max_attempts": 3}
    return boto3.client("sesv2", config=Config(connect_timeout=2, read_timeout=5, retries=retries))


def code(error):
    """The error's name. Never its text, which can quote an address."""
    return getattr(error, "response", {}).get("Error", {}).get("Code") or type(error).__name__


def answer(context, status, reason, errors=None):
    """Logs the outcome and answers in the shape the app reads: `{"errors": [{"message": …}]}`."""
    print(json.dumps({"requestId": context.aws_request_id, "status": status, "reason": reason}))
    if errors is None:
        return {"statusCode": status}
    return {
        "statusCode": status,
        "headers": {"content-type": "application/json"},
        "body": json.dumps({"errors": errors}),
    }
