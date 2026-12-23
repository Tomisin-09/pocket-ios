# ADR 0350 — Support messages go through Red Moon's own server, not Formspree

- **Status:** **Accepted** by Tomisin, 2026-12-23. Built on `pocket-580-support-on-aws`.
- **Date:** 2026-12-23. First proposed on 2026-12-09 as a route on the practice-summaries server (0349),
  which Tomisin withdrew on 2026-12-10. This is a rewrite for a server that does nothing else. *What the
  rewrite changed* is at the end.
- **Amends:** ADR 0161 — **D4**: the app's support messages go to Red Moon's own server, which emails them
  through Amazon SES, instead of to Formspree (D1). **D2**: the last check on the reply address moves to
  our server, and stays a typo catcher, not a validator (D4). **D7**: its order holds again, policy first
  and then the build (D8). **D8**: the wire contract is verified again, against our own route (D8). D1, D3,
  D5 and D6 stand: the form, the printed diagnostics, the plain-text address and the manifest entries.
- **Amends:** ADR 0306 — the beta guide comes off the site, so nothing there posts to Formspree (D7).
- **Relates to:** 0145 (the support address in the FAQ, D5) · 0183 (the crash line, unchanged) · 0187 D3
  (App Attest, which this doesn't use, D3) · 0187 D18 (the shared AWS account, D6) · 0239 (Red Moon counts
  nothing, which this leaves alone)
- **Schema:** none.

## Context

0161 D4 chose Formspree on 2026-08-12, days before a closed beta. It turned down our own endpoint "for now",
because there was no backend to extend, because an email service would only swap one third party for another
with a key to hold, and because a public endpoint needs a rate limit and a spam story.

The last two have easy answers now. Deco Operations' AWS account includes SES, which a function calls with
its own role, so there is no key to hold. And API Gateway has a rate limit built in.

**Why now:** the app isn't on sale yet. The address a build posts to is fixed when it ships, so any public
version that carried Formspree's would need that form kept alive for as long as anyone used it. Tomisin
decided on 2026-12-23 that 1.7 is the first version on sale, and that it waits for this.

**Why at all:** one less company holds what players write to us. Neither of 0161's own triggers had fired:
the free tier's 50 messages a month never ran out, and nobody had abused the address.

## Decision

### D1 — One route, which sends one email

The Contact Support sheet posts to `https://api.redmoonpracticestudio.co.uk/v1/support`:

    app → API Gateway (rate limit) → Lambda in London (`handler.py`) → SES → support@decooperations.co.uk

- **The player's address is only ever the Reply-To,** plus a line in the body. The function's role can send
  from one address to one inbox and nothing else, so the route can't be used to email anybody but us.
- **The address is Red Moon's own domain,** not `decooperations.click`, which already sits in this AWS
  account and would have needed no DNS work. That domain belongs to Docket's stack, and winding Docket down
  would have broken support in every copy of the app.
- The subject stays *Red Moon Practice <version> — support*.

### D2 — Nothing is stored

The function checks the message, sends it and forgets it. The email in the inbox is the record, as it was
with Formspree. Logs hold a request ID, a status and a reason code for 14 days: no message, no address, no
device, and no text from an SES error, because that can quote an address. API Gateway's access log stays off,
because it would hold IP addresses.

### D3 — No App Attest, and so no database

App Attest proves a request comes from the real app on a real iPhone. To check it, the server has to remember
a key and a counter for every phone, and that would have been the only thing here worth a database.

Without it, someone who reads the address out of the binary can send junk to the inbox, exactly as they could
with Formspree. Two limits cap it:

- **About one request a second,** for everyone together.
- **200 emails a day,** which is the cap in SES's *sandbox*, where every new account starts. In the sandbox it
  can only email addresses that have confirmed, and this only ever writes to one. We stay in it on purpose.

If junk used up a day's 200, real messages would be refused until it cleared. The app tells the player so and
gives them the address (D5). If that ever happens, App Attest is the next step.

### D4 — Only the message and the reply address can be refused

The body carries what the sheet shows and what the player typed, and nothing else (0161 D3): `message`,
`replyAddress`, `appVersion`, `iosVersion`, `deviceModel`, and `diagnostics` when the player switched it on.

| Answer | When | The app shows |
|---|---|---|
| `204` | Sent | The sheet closes |
| `422` | An empty or endless message, or an address with no `@` or dot | The reason, and our address |
| `400`, `413` | Not a message at all, or over 100 KB | The reason, and our address |
| `429`, `502` | The rate limit, or SES failed | Our address |
| No answer | No connection | *Check your connection and try again* |

- **A detail about the phone never refuses a message.** Each is cut to one short line. The first draft's
  schema would have refused a message whose version was "—", which is what the app sends when it can't read
  its own.
- **A field the server doesn't know is ignored,** so a later version of the app can't break against it.
- **Refusals keep Formspree's shape,** `{"errors": [{"field": …, "message": …}]}`, so the sheet's wording
  didn't have to change.
- **SES doesn't take every working address as a Reply-To.** When it refuses one, the email goes without it,
  and the address is in the body.
- **The contract is one sample message,** `PocketTests/Fixtures/support-message.json`. The app's tests build
  it and the server's tests read it, so neither side can change the fields alone.

### D5 — The plain-text address carries more weight

0161 D5 made the FAQ's support address the fallback for a refusal. It now covers our own outages too, so it
must never leave the FAQ answer. An alarm emails Tomisin when a message fails to send.

### D6 — One live stage, changed from a Mac, apart from Docket

- **No separate test copy.** The function changes about as often as the form does, and nothing public used
  the route before 1.7, so it was tested where it runs.
- **No deploys from GitHub.** This repo is public, and the AWS account also holds Docket's customer data. A
  role that a public repo's workflow can assume is a bigger risk than an occasional `terraform apply` from a
  signed-in Mac. GitHub runs the server's tests and never touches AWS.
- **It shares an account with Docket and nothing else** (0187 D18): its own Terraform state, role, DNS zone
  and logs.

`infrastructure/support/README.md` says how to change it, roll it back, and what would break it.

### D7 — The beta guide comes off the site

It was the only page on Red Moon's site with a form. The beta closed on 2026-09-10, the guide describes 1.2,
and the privacy policy already said the site has no forms. Its two addresses redirect to Support.

**Formspree isn't closed.** The contact forms on decooperations.co.uk and in Docket use the same form, and
they aren't Red Moon's.

### D8 — The order

1. The server, checked live as 0161 D8 checked Formspree.
2. The app switches, and `FormspreeSender` is deleted in the same change. The fallback is the address, not a
   second sender.
3. The published privacy policy names AWS, before 1.7 goes to App Review.
4. 1.7 is cut. Once it's on TestFlight the older builds are expired, because they still post to Formspree.

`PrivacyInfo.xcprivacy`'s entries and the App Store label don't change: the same data, for the same purpose.

**Checked live on 2026-12-23,** before the app switched:

- A real message reached the support inbox within a minute, not Spam, and Reply was addressed to the player
  (Tomisin looked).
- SES refused a reply address with an accent in it (`plàyer@example.com`). The message still arrived, and the
  log said `sent without a Reply-To`.
- A bad address, an empty message, a body that isn't a message and one over 100 KB got the answers in D4.
- 60 requests at once: 17 were answered and 43 refused with `429`. One every second and a half was never
  refused.
- Amazon's own address for the API answered `404`, and so did any other path. TLS 1.1 was refused.
- AWS's policy simulator lets the function email the support inbox. It refuses anyone else, the inbox and
  someone else together, no recipient, another sender, raw or bulk email, and reading S3, a database or a
  secret.
- A real failure, sent before the inbox had confirmed: the app's answer was `502`, the log said
  `not sent: MessageRejected`, and the alarm went off within two minutes. Set off again once Tomisin's address
  had confirmed, its email arrived.
- None of the 117 log lines those checks left held a message, an address or a device.

**Then from the form itself,** in the simulator (iOS 26.5): a message sent, the server logged `sent`, and the
form closed. With an address that can't be reached, the form stayed, kept both fields and said to check the
connection. Opening the form turned up two older faults. It could close itself half a second after it slid
up, because `AboutSection` hung its `.sheet` on a `Section`, and SwiftUI hands that to every row in it.
`AboutSettingsView` presents it now, once. The middle of the row also took no tap.

## Alternatives rejected

- **Keep Formspree.** Free, and it works. It keeps a second company holding players' messages, with a cap of
  50 a month, and shipping 1.7 with it would have tied us to that form for years.
- **Another form service, or another email API.** Another company in the policy, and usually a key to hold.
- **Keep a copy in a database.** Retention and deletion to manage, for no gain. The inbox is the record.
- **A Lambda function URL,** which 0187 D18 chose for the Claude proxy. It can't use our own domain, and the
  address in the app has to be one we control.

## Consequences

- **Formspree leaves Red Moon's privacy policy and AWS joins it,** in London. So does Google, which hosts the
  support inbox and was never listed.
- **The form depends on four DNS records at IONOS,** and on `redmoonpracticestudio.co.uk` being renewed.
- **Cost:** about $0.50 a month for the DNS zone. Emails are 10 to 16 cents a thousand.
- **The next thing Red Moon runs on a server can start from this one:** the domain, the state and the layout.

## What the rewrite changed

The first version put this route on 0349's server and used App Attest with a key for each phone, a table to
hold them, and a dev and a prod stage. It kept the site on Formspree. The brief and the schemas it pointed to
are in git at `0b25dbf0`, under `infrastructure/practice-summaries/`.
