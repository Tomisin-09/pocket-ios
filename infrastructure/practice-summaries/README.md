# Red Moon's backend (practice summaries and support messages): brief for the cloud engineer

- **Owner:** Tomisin (Red Moon's developer). Questions about the app or the decisions go to Tomisin.
- **Why it exists:**
  - [ADR 0349](../../docs/decisions/0349-a-daily-practice-summary-leaves-the-phone.md), practice
    summaries. Read D1–D13 before you start.
  - [ADR 0350](../../docs/decisions/0350-support-messages-go-through-our-own-server.md), the in-app
    support form.

  This brief is the *what* and the *how*; the ADRs are the *why*. Where they disagree, the ADRs win, so
  raise the disagreement with Tomisin.
- **The contracts** (JSON Schema 2020-12). The app and the server both check against these files:
  - [`summary.schema.json`](summary.schema.json), for summaries;
  - [`support.schema.json`](support.schema.json), for support messages.
- **Status:** both ADRs are proposed. Nothing is built, and there is no AWS infrastructure yet.

## In one paragraph

Red Moon is an iOS practice app for musicians, with no accounts. Once a day it will send a small JSON
summary of the player's practice: minutes by kind, sittings, journal counts, routines made and played,
no text. It sends only for
players who said yes or didn't object. You are building the endpoint that receives it, the table that
keeps it for 24 months, the route that deletes it, and the infrastructure as code. App Attest proves
that each request comes from the real app on a real iPhone, so **there is no secret in the app and
there are no accounts**. It is small: one request per player per day, a few hundred bytes each.

The same API also takes the app's **support messages** and emails them to Red Moon's support inbox
through Amazon SES. It stores nothing.

## What exists today

- Nothing on AWS. `infrastructure/` holds only READMEs.
- The app makes one network call today: a support form posted to Formspree. ADR 0350 moves it onto
  this API (*Support messages*, below). The website's contact form stays on Formspree.
- An earlier plan for a Claude API proxy (ADR 0002, 0187) is parked. Don't build it. Do keep the
  account, the Terraform layout and the App Attest verification reusable, because if the proxy comes
  back it will want all three.

## Scope

**In:**

- A dev stage and a prod stage.
- Six routes (below): four for summaries and two for support.
- DynamoDB.
- Amazon SES, sending only to the support inbox.
- App Attest verification.
- Terraform.
- CI deploys.
- Logging, alarms and a budget alert.
- A read-only way for Tomisin to export the data.
- A runbook.
- *Nice to have:* a local stub of the API (same schema, a debug bypass for App Attest), so the app
  can be built against it in the Simulator, where App Attest doesn't work.

**Out:**

- The Swift side (Tomisin builds it).
- Dashboards beyond the export.
- The Claude proxy.
- Anything browser-facing. There is no CORS and no web client.

## Architecture

```
iPhone (Red Moon)
  │  HTTPS, TLS 1.2+, custom domain e.g. api.redmoonpracticestudio.co.uk
  ▼
API Gateway HTTP API ── stage throttle (10 rps, burst 20 to start) · default execute-api endpoint disabled
  ▼
Lambda (arm64, 256 MB, 5 s timeout, reserved concurrency 5)
  │  1. size check  2. JSON Schema check (the route's file)  3. App Attest check  4. write or send
  ├──────────────────────────────────────────────┐
  ▼                                              ▼
DynamoDB, one table, on-demand,              Amazon SES (support only): one verified sending
TTL on `expiresAt`, encryption at rest       domain, one fixed recipient (the support inbox),
(default), PITR OFF                          player's address in Reply-To only
```

Region: **eu-west-2 (London)**, to be confirmed. Language: your choice. Pick one with a maintained
CBOR and X.509 library for App Attest and a JSON Schema validator that loads the two schema files as
they are (for example Ajv on Node, or `jsonschema` on Python), so the server can't drift from them.

## The API

All bodies are JSON. Every route except `GET /v1/challenge` needs App Attest.

| Route | What it does | App Attest |
|---|---|---|
| `GET /v1/challenge` | Returns `{ "challenge": "<base64url, 32 random bytes>" }`. Single use, expires in 5 minutes. | None |
| `POST /v1/installs` | Registers an install: `{ installId, keyId, attestation, challenge }`. | Attestation |
| `POST /v1/summaries` | Stores a summary. The body follows `summary.schema.json`. | Assertion over the body |
| `POST /v1/installs/{installId}/delete` | `{ installId, scope: "all" \| "yourSound", at: "YYYY-MM-DD" }`. Deletes that install's data. | Assertion over the body |
| `POST /v1/support/keys` | Registers a support key: `{ keyId, attestation, challenge }`. **No install ID.** | Attestation |
| `POST /v1/support` | Emails a support message. The body follows `support.schema.json`. Header `X-Key-Id`. | Assertion over the body |

**Flows.**

1. **First send.** `GET /v1/challenge`, then the app generates a key (`DCAppAttestService`) and attests
   it, with `clientDataHash = SHA256(challenge bytes)`, where the challenge bytes are the base64url
   challenge decoded. Then `POST /v1/installs`, then `POST /v1/summaries`.
2. **Every later day.** `POST /v1/summaries` only. Header `X-Assertion: <base64>`, made with
   `clientDataHash = SHA256(raw body bytes)`.
3. **Delete.** `POST …/delete` with an assertion over its body. After `scope: "all"`, the install
   record and key go too, and the app starts a new install ID if sending stays on.

An install ID is written once. Registering an existing `installId` returns `409`. A body's `installId`
must match the install that owns the asserting key.

**Responses.**

| Code | Meaning |
|---|---|
| `204` | Stored or deleted |
| `400` | Schema failure. Return the JSON path of the first failure, never the value |
| `401` | Attestation or assertion failed |
| `409` | Install exists |
| `413` | Body over 16 KB |
| `429` | Throttled, or over the per-install daily cap |
| `5xx` | Our fault. The app retries the next time it opens |

The app treats anything other than `204` as "not sent", keeps the days and tries again later. It sends
at most 14 days at a time.

**Things to get right:**

- **Hash the exact bytes received.** Don't parse and re-serialise the JSON before computing
  `SHA256(body)`. With the HTTP API's v2 payload, decode the body first if `isBase64Encoded` is true.
- **Update the assertion counter with a conditional write**, `counter < :new`, so two copies of one
  request can't both pass.
- **Writing a day is idempotent.** The same install and day overwrite each other, so retries and
  replays can't add rows.
- **Cap requests per install per day,** for example 20, using a counter on the install's `META` item.
  Over the cap returns `429`.

## Support messages (ADR 0350)

The in-app Contact Support form. It goes live after the summary routes work on dev.

**Flow.**

1. **The first message from a phone.** `GET /v1/challenge`, then the app attests a **separate** key
   just for support, then `POST /v1/support/keys`, then `POST /v1/support`.
2. **Every later message.** `POST /v1/support` only, with `X-Key-Id` and `X-Assertion` (over the raw
   body, as for summaries).

**Never connect support to summaries.** A support message carries the player's email address. If you
could join it to an install ID, a named person would be joined to their practice record (ADR 0350 D3).
So:

- the support key's item holds no install ID;
- the route never accepts one (the schema forbids it);
- no log, metric or table links the two.

**What the Lambda does.**

1. **Check.** Size first (100 KB, because 20,000 characters of UTF-8 can run past 32 KB), then `support.schema.json`, then the assertion against the
   `SUPPORTKEY#` item's public key, with the conditional counter update.
2. **Send one email through SES:**
   - **To:** the support inbox, a fixed address from a Terraform variable. Never anything from the
     request.
   - **From:** a verified address on a Red Moon domain.
   - **Reply-To:** the player's `replyAddress`. The schema has already refused whitespace and line
     breaks, so header injection can't get in.
   - **Subject:** `Red Moon Practice <appVersion> — support`, the same as the website's Formspree
     messages, so they sort together.
   - **Body:** the message, then one line each for the app version, the iOS version, the device model
     and the diagnostics line if present. Plain text.
3. **Store nothing.** The inbox is the record. Logs carry no message, no address and no device
   details, only the request ID, the status and a reason code.

**Answers.** The app parses Formspree's failure shape today, so keep it:

| Code | When | Body |
|---|---|---|
| `204` | Sent | none |
| `422` | Something the player can fix, such as the reply address | `{"errors":[{"field":"replyAddress","message":"should be an email"}]}` |
| `401` | Attestation or assertion failed | |
| `429` | Over the per-key cap: 5 an hour, 20 a day to start | |
| `5xx` | SES or our fault | |

Schema failures on this route are `422` (not `400`), with that body, because the app shows the
message to the player.

**SES setup.**

- Verify the sending domain in eu-west-2 with DKIM (and a custom MAIL FROM if you like), so the inbox
  doesn't file the messages as spam.
- Verify the recipient inbox.
- SES's sandbox is enough, because it only ever sends to that verified inbox. Don't request
  production access unless there's a reason.

**Least privilege.** The Lambda's role may call `ses:SendEmail` only on that identity, with a condition
on `ses:Recipients` that allows only the support inbox and on `ses:FromAddress` that allows only the
sender. A bug can't turn the route into a mailer.

## App Attest

Follow Apple's steps exactly: [Validating apps that connect to your
server](https://developer.apple.com/documentation/devicecheck/validating-apps-that-connect-to-your-server).

**Attestation** (`POST /v1/installs` and `POST /v1/support/keys`):

- The `x5c` chain verifies to Apple's App Attestation Root CA.
- The nonce, `SHA256(authData ‖ clientDataHash)`, matches the certificate's extension
  `1.2.840.113635.100.8.2`.
- The key's public-key hash equals `keyId`.
- `rpIdHash` equals `SHA256(appId)`, where `appId` is `<TEAM_ID>.click.decooperations.pocket`. Tomisin
  supplies the Team ID.
- The counter is 0.
- `aaguid` is `appattestdevelop` on dev and `appattest` followed by seven zero bytes on prod.
- `credentialId` equals `keyId`.

Store the public key, the counter, the receipt and the environment.

**Assertion** (`POST /v1/summaries`, `POST …/delete` and `POST /v1/support`):

- Check the signature over `SHA256(authenticatorData ‖ clientDataHash)` against the stored public key.
- `rpIdHash` matches.
- The counter is strictly greater than the stored one. Then store the new counter, using the
  conditional write above.

**Debug bypass.** App Attest doesn't run in the Simulator. **The dev stage only** may accept a debug
bypass behind a Terraform variable that defaults to `false`. Prod must reject it, and a test must prove
that it does (ADR 0187 D3's reasoning).

Test against Apple's documented examples, or against a real device on dev, before prod.

## The data

One DynamoDB table, on demand, with partition key `PK` and sort key `SK`.

| PK | SK | Holds | `expiresAt` (TTL) |
|---|---|---|---|
| `INSTALL#<uuid>` | `META` | keyId, public key, counter, environment, receipt, createdAt, today's request count | 24 months after the last request |
| `INSTALL#<uuid>` | `DAY#2026-12-08` | the day object, plus appVersion, schemaVersion, country, receivedAt | 24 months after the day |
| `INSTALL#<uuid>` | `SOUND#2026-12-08` | a Your sound version, effective from that date | 24 months after it was replaced |
| `INSTALL#<uuid>` | `CONSENT#2026-12-08#2026-12-a` | model, wording, at: a history, never overwritten | with the install |
| `CHALLENGE#<value>` | `CHALLENGE` | a pending challenge, deleted on use with a conditional delete | 5 minutes |
| `SUPPORTKEY#<keyId>` | `META` | public key, counter, environment, the hour's and the day's message counts. **Nothing else** | 24 months after the last message |

**DynamoDB's TTL deletes lazily,** possibly days late, so the code must check `expiresAt` itself.
Challenges especially.

**Deleting an install** is a Query on `PK`, then deletes in batches of 25. `scope: "yourSound"` deletes
only `SOUND#` items.

PITR stays off, so a deletion is final. If you think backups are needed, raise it with Tomisin first:
the privacy policy would have to say that deleted data stays in backups for up to 35 days.

## Security requirements

These are requirements, not suggestions.

**The account**

- The root account has MFA and no access keys. You work as an IAM Identity Center user with MFA, not
  as root.
- A **budget alert**, for example at $10 a month to Tomisin, and **CloudTrail** for management events.
- Deploys run from GitHub Actions through an **OIDC role**. No long-lived AWS keys are stored anywhere.
- Terraform state lives in a private S3 bucket with versioning and encryption, all public access
  blocked, and locking.
- Dev and prod are separate stacks with separate tables, and prod deploys need a manual approval.
  Separate AWS accounts would be better still. Your recommendation, Tomisin's call.

**The endpoint**

- HTTPS only, on a custom domain with a TLS 1.2+ policy. Disable the default `execute-api` endpoint, so
  the URL built into shipped apps never changes.
- App Attest as above. Schema validation with `additionalProperties: false` everywhere. A size check
  before any parsing.
- The stage throttle, Lambda reserved concurrency and the per-install daily cap.

**The data**

- **Never store or log the IP address** (ADR 0349 D5). Turn API Gateway access logs off, or use a
  format without `$context.identity.sourceIp` and without the user agent. Don't derive a location from
  the IP either. The country comes in the body.
- **Lambda logs carry no body and no install ID:** request ID, route, status, a reason code,
  schemaVersion, appVersion and the number of days. On the support route, no message, no address and
  no device details either. Keep logs 14 days.
- **Least privilege.**
  - The Lambda's role may Get, Put, Update, Delete, Query and BatchWrite on this table only, with no
    Scan, and may write its own logs.
  - It may call `ses:SendEmail`, limited to the support inbox and the one sender (*Support messages*).
  - A separate read-only role for exports, which needs MFA.
- Encryption at rest is DynamoDB's default.

## Cost and limits

From AWS's London price list on 2026-12-08:

- **Per send:** HTTP API $1.16 per million requests; DynamoDB $0.7423 per million writes (two per
  send) and $0.1487 per million reads; Lambda $0.20 per million requests after the first million a
  month, which is free.
- **Total:** about **$3 per million sends**, with no fixed cost.

| Players sending a day | Sends a month | Cost a month |
|---|---|---|
| 500 | 15,000 | about $0.04 |
| 5,000 | 150,000 | about $0.42 |
| 50,000 | 1.5 million | about $4.30 |

- **Support:** SES in London costs $0.0001 an email (price list, 2026-12-09), so a hundred messages a
  month cost about a cent, plus their share of the request costs above.
- **Storage:** the first 25 GB is free.
- **Abuse:** at a 10 rps throttle, a month of junk requests costs about $40.
- **Check the figures** against the AWS Pricing Calculator for the real account before launch.

## Reading the data

For Tomisin, to start:

- **A script:** run with the read-only role and MFA, it exports the `DAY#` and `SOUND#` items to CSV.
  At this size a Scan is cheap. DynamoDB's own export to S3 needs PITR, which is off.
- **Later:** Athena, if the data outgrows a spreadsheet.
- **Copies are personal data too.** Document that an export is a copy: it lives on an encrypted disk
  and is deleted after use.

## Environments, deploys and this repo

**Environments.**

| Env | Who sends | URL |
|---|---|---|
| dev | Debug and TestFlight-internal builds, the Simulator through the bypass | e.g. `api-dev.…` |
| prod | Release builds | e.g. `api.…` |

The app picks the base URL by build configuration in `project.yml`.

**Where the code lives:** `infrastructure/practice-summaries/` (Terraform and the Lambda), unless you
and Tomisin choose a separate repo.

**One trap in this repo:** the required CI check builds and tests the iOS app for **any** change that
isn't docs. `scripts/docs-only.sh` is the single rule that decides what counts as docs.

- **Never add `paths-ignore` to `ci.yml`.** The required check would stop reporting and PRs couldn't
  merge (ADR 0133).
- If infrastructure-only PRs should skip the iOS build, change that rule in `scripts/docs-only.sh`,
  and add an infra workflow: `terraform fmt`, `validate` and `plan`, plus the Lambda's tests.

## Definition of done

Run each of these on dev, and the starred ones on prod too:

1. A valid body, such as the schema's example, returns `204`, and the items exist with `expiresAt` set. ★
2. An unknown field at any level, a string where an enum belongs, 15 days, or a duration of 1,441
   minutes returns `400`. A 17 KB body returns `413`.
3. No assertion, a bad assertion, a replayed assertion with the same counter, or an assertion from
   another install's key returns `401`. ★
4. An attestation with the wrong App ID, or a development `aaguid` on prod, is rejected. A challenge
   used twice or out of date is rejected. ★
5. The debug bypass is rejected on prod. ★
6. Delete `all`: a Query returns nothing for that install. Delete `yourSound`: only the `SOUND#` items
   are gone.
7. Search a day's logs for an IP address, a request body and an install ID, and find none. ★
8. Above the throttle the API returns `429`. The budget alert's test notification reaches Tomisin.
9. Terraform applies from scratch into an empty account. State is remote and locked. GitHub stores no
   AWS keys.
10. **Support:**
    - A valid message (the example in `support.schema.json`) arrives in the support inbox, and
      replying goes to the `replyAddress`. ★
    - A reply address with a line break, or an unknown field such as `installId`, returns `422` with
      the `errors` body.
    - A forged or replayed assertion returns `401`. ★
    - The sixth message in an hour returns `429`.
    - Nothing about the message appears in the logs, and no table holds it. ★
11. **SES can't be misused:** a request that tries to send to any other address can't, because the
    IAM condition refuses it. Prove this with a test that calls SES directly with the Lambda's role.
12. The runbook covers:
    - deploy and roll back;
    - a deletion request by install ID that arrives by email;
    - the export;
    - **adding a new enum value: server first, then the app build**;
    - rotating anything that can be rotated;
    - a suspected breach. The ICO must be told within 72 hours if people's rights are at risk, so the
      runbook says who does what.

## Settle these with Tomisin before you start

1. **The AWS account:** Deco Operations' existing one, or a new one? Who holds root and its MFA?
2. **The region:** London, as proposed?
3. **The custom domain,** and where the DNS for `redmoonpracticestudio.co.uk` is hosted.
4. **Retention:** 24 months, as proposed?
5. **The Apple Team ID** for the App ID. The bundle ID is `click.decooperations.pocket`.
6. **Repo access:** this repo, or a separate infrastructure repo?
7. **The budget alert threshold,** and who receives it.
8. **Separate AWS accounts for dev and prod,** or one account with two stacks.
9. **Support email:** which inbox support messages go to (the one Formspree delivers to today), and
   which domain and address they're sent from. The DNS for that domain gets the DKIM records.

## What the app does (for context)

None of this is your work, but it's what you'll be talking to:

- **When it sends:** each time the app opens, if sending is on, it sends the finished days it hasn't
  sent yet: today never, at most 14 days back. No background task.
- **The install ID:** a random UUID made when sending starts. It is new after a reinstall or a delete.
- **What the player sees:** *Settings ▸ Privacy* shows the player every line that was sent, and their
  install ID.
- **Region:** EEA and Swiss players are asked first. Everyone else is told and can turn it off. The
  body's `consent` object records which.

**Rollout order:**

1. Your dev stage.
2. The app against dev.
3. Your prod stage.
4. The privacy policy, the App Store label and the review notes.
5. The App Store build.

The server always ships before an app build that sends anything new.

Support can go live first if it's ready first. It needs only its own privacy policy change (ADR 0350
D7), not the summaries' consent work. Before the switch, check the live route the way ADR 0161 D8 did
for Formspree: one message accepted, one address refused with a reason, one forged request refused.
