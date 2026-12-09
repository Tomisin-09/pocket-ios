# ADR 0350 — Support messages go through Red Moon's own server, not Formspree

- **Status:** **Proposed.** Tomisin, 2026-12-09: *"Do you think we could set up our own formspree
  backend? Or at least a cheaper alternative"*, then *"yes draft the adr and add the route to the
  brief"*. It depends on the server ADR 0349 proposes. If that server is never built, this ADR does not
  happen and Formspree stays. Nothing is built.
- **Date:** 2026-12-09 (`pocket-522-practice-summaries-adr`)
- **Amends:** ADR 0161 — **D4**: the app's support messages go to Red Moon's own server, which emails
  them through Amazon SES, instead of to Formspree (D1). **D2**: the last check on the reply address
  moves from Formspree to our server, and stays a typo catcher, not a validator (D4). **D7**: the
  ordering holds again: correct the published privacy policy first, then ship the build (D7). **D8**:
  the contract is verified again, against our own route, before the switch (D7). D1, D3, D5 and D6
  stand: the form, the printed diagnostics, the plain-text address and the three manifest entries are
  unchanged.
- **Amends:** ADR 0349 — **D12**'s server gains a support route, with its own App Attest keys that
  are never tied to an install ID (D3). D1's two kinds of network call stay two: summaries, and the
  support message, which now goes to our own server.
- **Relates to:** 0145 (the support address in the FAQ, which this makes more load-bearing, D5) ·
  0183 (the diagnostics line, unchanged) · 0187 D3 (App Attest) · 0306 (the site, whose contact form
  stays on Formspree, D6)
- **Schema:** none. No `@Model` changes and no new keys apart from the support key's id (D3).

## Context

0161 D4 chose Formspree on 2026-08-12. It considered our own endpoint properly and turned it down
"for now", for four reasons:

1. There was no backend to extend.
2. A serverless route would still need an email service, so one third party would only replace
   another, with an API key to hold.
3. A public endpoint shipped in the app needed a rate limiter and a spam story.
4. It was the last item before a closed beta.

0349 proposes the backend. With it, each reason goes:

1. The API, the Lambda, the deploys and App Attest will exist.
2. The email service is SES, inside the AWS account that 0349 already names in the privacy policy, and
   the Lambda calls it with its role, so there is no key. Formspree leaves the app's list of processors
   instead of being swapped for another one.
3. App Attest and the throttle are being built anyway. Today the Formspree URL sits in the binary, and
   anyone who reads it out can post to the inbox.
4. The beta has happened.

**To be plain about why now:** 0161 named two triggers for revisiting, the free tier's 50 submissions
a month starting to bind and the URL being abused. Neither has fired. This move is cheap housekeeping
that 0349 makes possible, not a fix for a failure.

**Cost.** Formspree's free tier is $0 for 50 submissions a month, and its paid tiers are reported at
about $15 a month and up. SES in London costs $0.0001 per email, from AWS's price list on 2026-12-09,
so a hundred support messages cost about one cent.

## Decision

### D1 — The app posts to `/v1/support`, and SES emails it to the support inbox

The Contact Support sheet sends to `POST /v1/support` on Red Moon's server (0349 D12). The Lambda:

1. checks the request (D3, D4);
2. sends one email through SES to **the same inbox Formspree delivers to today**;
3. sets **Reply-To** to the player's address, so answering works exactly as it does now.

The subject line stays *Red Moon Practice <version> — support*, so messages sort together with the
website's (D6). The sender is an address on a Red Moon domain that has been verified in SES.

**The player's address is only ever a Reply-To, never a recipient.** SES sends to one fixed inbox,
and the Lambda's role may not send to any other (an IAM condition on `ses:Recipients`). So nobody can
use the route to send mail to anyone but us.

### D2 — Nothing is stored

The server checks the message, sends it and forgets it. The email in the inbox is the record, as it
is today. Logs carry no message, no address and no device details. There is no table for support,
so retention and deletion are the inbox's, as the privacy policy already says.

### D3 — Support is kept apart from summaries

A support message carries an email address. If it also carried the install ID, a named person could
be joined to their practice record, and 0349 D10's pseudonymity would end for that player. So:

- **Support has its own App Attest key.** It is made and registered the first time a player sends a
  message, and it is never registered against an install ID.
- **The route never receives an install ID,** and the server holds nothing that links a support key to
  an install.
- **The key is stored for the counter only:** the public key and the counter. Nothing about the
  player.

The app stores the support key's id under its own new `UserDefaults` key.

**If App Attest isn't available** (an attestation fails, or Apple's service is down), the message
can't be sent. The sheet says so and gives the plain-text address (D5).

### D4 — The same fields as today, and the same answers

The body carries what `formspreePayload` carries today and nothing more:

- the message;
- the reply address;
- the app version;
- the iOS version;
- the device model;
- the optional diagnostics line.

So 0161 D3's test, *the payload carries nothing the sheet does not show*, keeps its meaning.
`infrastructure/practice-summaries/support.schema.json` is the contract.

- **The reply address is checked for shape only** (0161 D2): one `@`, a domain with a dot, at most 254
  characters, no spaces and no line breaks. Line breaks are refused because the address goes into an
  email header. Anything stricter would lock out addresses that work.
- **The message** can be up to 20,000 characters, which is more than any real support message.
- **The answers keep Formspree's failure shape.** A refusal that the player can fix is `422` with
  `{"errors":[{"field":"…","message":"…"}]}`, so `firstErrorMessage(in:)` and
  `SupportSendError.rejected(detail:)` work unchanged:

  | Code | The app shows |
  |---|---|
  | `204` | sent |
  | `401` (attestation), `429` (too many messages), `5xx` | `.rejected` |
  | a transport failure | `.network` |

### D5 — The plain-text address carries more weight

0161 D5 made the FAQ's support address the fallback for a refusal. It now also covers an App Attest
failure and a server outage. Its test stays, and the address must never leave the FAQ answer.

### D6 — The website stays on Formspree

The site's contact page and the beta guide post from a browser, which can't do App Attest. They stay
on the same Formspree form, on the free tier, which they fit. Support still lands in one inbox. The
format differs slightly, and the shared subject line keeps them together. Moving the site would need
its own spam check (a honeypot and a rate limit, or a challenge), and that is a separate decision on
the `site` branch (0306).

### D7 — The switch, in this order

1. The route runs on the dev stage. Debug builds send there.
2. **Verify it against the live route, as 0161 D8 did against Formspree:** a message accepted, an
   address refused with a correctable reason, and a forged request refused.
3. The prod stage.
4. **Correct the published privacy policy first** (0161 D7): app messages are delivered by AWS (SES),
   and Formspree stays only for the website's form. That means `docs/privacy-policy.md` and the live
   policy on the `site` branch.
5. The Release build switches to the new sender, and `FormspreeSender` is deleted in the same change.
   It would otherwise be dead code. The fallback is the address, not a second sender.

`PrivacyInfo.xcprivacy` and the App Store label don't change. The same three data types are collected
for the same purpose, and are still linked to the player.

## Alternatives rejected

- **Keep Formspree.** It's free and it works. It keeps a second company holding players' messages, a
  monthly cap, and a URL in the binary that anyone can post to. Once 0349's server exists, none of
  0161's reasons for it remain. If that server isn't built, this is the right answer and stands.
- **Another hosted form service** (Web3Forms, or Cloudflare Workers with Email Routing). Cheaper than
  Formspree's paid tiers, but each is another account and another processor in the policy, when AWS
  will already be there.
- **Resend or another email API.** A key to hold, and another processor. SES sits in the same account
  and is called with the Lambda's role.
- **Also keep messages in DynamoDB.** That would add retention and deletion to manage for no gain. The
  inbox is the record.
- **Use the summaries install ID to stop abuse.** It would join a named person to their practice
  record (D3).

## Consequences

- **The app drops a processor.** For in-app messages, Formspree goes and AWS (already there for 0349)
  handles them. Formspree stays in the policy for the website's form.
- **One code change in the app:** a second `SupportSending` conformance, App Attest for support, and
  the base URL by build configuration. 0161 built the protocol for exactly this, and the sheet doesn't
  change. `docs/architecture.md` and `PROJECT.md` (`Pocket/Core/Support/`) change with it.
- **The engineer brief gains a route:** `infrastructure/practice-summaries/README.md`, *Support
  messages*. It is built after the summary routes on dev.
- **A send needs two extra requests the first time,** for the challenge and the registration. After
  that it is one request.
- **Cost:** about a cent for a hundred messages.
