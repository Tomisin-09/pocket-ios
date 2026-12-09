# ADR 0349 — A daily practice summary leaves the phone, and the player can read every line of it

- **Status:** **Proposed.** The direction is Tomisin's call, 2026-12-08, before any public release:
  *"I'm happy to walk back on the public promise now while the app hasn't been publicly released.
  Also happy to include an install ID, the consent by region. I'd also be happy to do automatic
  sending, via consent of course"*; *"let's go with AWS serverless"*; and *"go with labelled count and
  tempo changes"*, and on 2026-12-09 *"could we include routine data i.e. if a routine is created used
  etc..."* (D2, *Routines*). Everything else here was drafted on those two days. It waits for Tomisin's review and
  the professional check (D14). Nothing is built.
- **Date:** 2026-12-08 (`pocket-522-practice-summaries-adr`)
- **Supersedes:** ADR 0239 — **D1** (Red Moon makes no network call on its own) and **D5**'s claim
  that Red Moon doesn't count what you do in it. The app sends a daily summary of the practice log by
  itself, to players who said yes or were told and didn't object (D1, D7).
- **Amends:** ADR 0239 — **D2**. *Settings ▸ Privacy*, a sheet after a first practice, a note under
  the first-run questions and a rung of Home's ladder come back, rebuilt for summaries (D7, D8). The
  SDK, the analytics module, the send sites, Aptabase and the event lint rule stay gone. **D4
  stands**: the four retired keys stay inert, and none of their names is reused (D9).
- **Amends:** ADR 0214 — **D2**'s ladder gets back a rung before the review ask: the summaries sheet
  after a first practice (D7). The review ask stays last. D1 and D3–D6 stand.
- **Amends:** ADR 0162 — **D2**'s *Privacy* destination returns, and **D3** gives its row a value
  (D8). D7's argument, that a control two taps away is a simple, free means of objecting, is the one
  this relies on again.
- **Amends:** ADR 0113 — the profile's *explicit, later, opt-in decision of its own* is taken for
  **Your sound** (D6), as 0236 took it for the artist name. The artist name still never goes in a
  summary.
- **Amended by:** ADR 0350 (proposed 2026-12-09) — **D12**'s server also carries the in-app support
  form: a `/v1/support` route that emails messages through SES. Support has its own App Attest keys,
  never tied to an install ID, so a support message's email address can't be joined to a practice
  record.
- **Revives:** 0147 §1–§4 (the region split, the note under the first-run questions, the sheet's two
  modes, declining at equal weight) and 0120 §3 (asking after a first practice) and §4 (a payload type
  that cannot carry a player's text). Both were superseded by 0239, and 0239 D6 named them as where
  to start if counting came back.
- **Relates to:** 0070 and 0117 (no grading; tempo is a factual log) · 0016, 0066, 0121 (why tempo
  direction is not sent) · 0207 D10 (the labels the app never sets) · 0161 D3 (what's sent is shown)
  · 0002 and 0187 D3 (AWS, App Attest, no secret in the app) · 0092 (your playing never leaves your
  device) · 0120 §1 and 0240 (no advertising identifier, no tracking prompt) · 0306 (the privacy
  policy lives on the `site` branch) · 0243 (temporary sessions, which give a routine its `session`
  origin)
- **Schema:** none. No `@Model` changes. New `UserDefaults` keys only (D9).

## Context

ADR 0239 took analytics out on 2026-10-02 for two reasons. The event vocabulary had fallen behind
the app, so the numbers misled. And the cost was nearly all fixed: consent, a region split, privacy
text in four places, an SDK, a processor, a legal check. Usage questions went to App Store Connect.

App Store Connect says how many people open Red Moon. It cannot say how they practise, and that is
the question Tomisin now wants answered. The answer already exists on every phone, in the practice
log that the Practice log screen reads. That log is not an event stream laid over the app: players
read it every day, so a fault in it is a fault they see. A summary computed from it cannot fall
behind the app the way the vocabulary did.

The app has not been publicly released, so the public claim can change without breaking a promise
anyone has relied on.

The proposal went through four rounds on 2026-12-08:

1. A monthly giveaway in exchange for a player's data.
2. A one-button monthly send by email (mocked on the canvas, *Send my summary*).
3. A daily automatic send, with consent.
4. AWS serverless to receive it.

## Decision

### D1 — Red Moon sends a summary of each day's practice

Once a day is over, the app sends a short summary of it to Red Moon's own server (D12), on its own,
without the player tapping anything. It sends this only to a player who said yes (EEA and
Switzerland) or who was told and didn't turn it off (UK and everywhere else) (D7).

The summary is **computed from what the app already keeps for the player**: the practice log, the
journal and the profile. Nothing is recorded only so it can be sent. There are no events.

The app now makes two kinds of network call: this one, and the support message the player writes
(0161).

### D2 — What a day carries

A day is sent only if the player practised that day. Each field is defined once, in the summary
type, and the Practice log screen and the summary share the definitions (see Consequences).

| Field | Definition | Example |
|---|---|---|
| Install ID | D10 | `5C0F…` |
| Day | The local calendar date. No time, no time zone | `2026-12-08` |
| App version, schema version | | `1.7 (16)`, `1` |
| Country | The App Store storefront's country (D5) | `GBR` |
| Minutes by kind | The practice log's minutes for the day, by `PracticeRunKind` | `exercise 25, loop 15, song 10` |
| Exercise minutes by template | Exercise minutes, by `ExerciseTemplate` | `scales 15, warmup 10` |
| Sittings | Each sitting (`PracticeLog.Sitting`, a 30-minute gap starts a new one): its part of the day and its minutes | `evening 32, morning 12` |
| Journal by type | Notes, takes and pieces added that day | `notes 2, takes 1, pieces 0` |
| Labelled notes | Notes with a label the player picked (D3), without saying which | `1` |
| Tempo changes | Runs played at a different tempo from that drill or loop's previous run, without saying which way (D4) | `3` |
| Routines made | Routines the player saved that day, not starters | `1` |
| Routines played | Routines with at least one run that day, by where they came from | `built 1, starter 0, session 1` |
| Minutes in routines | The day's minutes from runs played inside any routine | `30` |

Parts of the day go by the time a sitting starts:

| Part | Hours |
|---|---|
| Morning | 05:00–11:59 |
| Afternoon | 12:00–16:59 |
| Evening | 17:00–21:59 |
| Late | 22:00–04:59 |

*When you play* uses the same split.

**Routines** (added 2026-12-09) are read from what `Routine` and `PracticeRun` already hold:

- **Made:** a saved routine (`isTemporary` false) with no `presetSlug` and a `dateAdded` on that day.
  A Today's session or Quick session the player saves counts on the day it started. A routine received
  from someone else (0236) counts on the day it arrives. A restored archive keeps each routine's own
  date, so it adds nothing to today.
- **Where a played routine came from:** `starter` has a `presetSlug` (seeded by the app), `session` is
  temporary (Today's session or a Quick session, 0243), and `built` is everything else. Starters are
  never counted as made, because the app made them.
- **Played and minutes:** read from `PracticeRun.routineUID`. A routine counts once a day, however many
  blocks were played.

**Not sent, because the app doesn't keep them:** edits, deletions, and whether a routine was played to
its end. The session cursor is not history. Recording any of them only so it could be sent would bring
back the event log that 0239 found drifting. Finished-or-not would also be a mark against the player.
**Never sent:** a routine's name, its folders, its notes and its links.

**Your sound** (D6) and the **consent record** (D8) are sent separately: once, and again when they
change.

### D3 — Labels are counted, not named

A note counts as labelled when its kind is **Goal, Breakthrough, Struggle or Idea**. These are the
four kinds the player reaches for on purpose and the app never sets (0207 D10). *Note* and *Session*
are defaults, and *Listen*, *Improv* and *Transcribed* are tags a mode can write, so a count of those
would be a count of where a note was written.

The count says that a player uses labels. It never says which one. *Breakthrough* and *Struggle* are
the player's verdict on their own playing, and 0070 makes the player the only judge of that. A
summary that named them would carry what the entry says, which stays on the phone.

### D4 — Tempo changes are counted, not given a direction

A tempo change is an exercise run whose `tempoBPM` or `notesPerBeat` differs from that exercise's
previous run, or a loop run whose `tempoPercent` differs from that loop's previous run. A change of
rhythm counts, because 0121 says a tempo is not comparable without one. Other kinds of run carry no
tempo and never count.

No direction, and no numbers. In Red Moon the tempo moves because the ramp pushes past comfort on
purpose (0066), and because the player decides a tempo is clean and raises it (0016). So *up* would be
the player's own verdict, and *down* is often the right practice. On a chart, up reads as progress and
down as going backwards. That is the grade 0070 refuses, and 0117 kept it off the app's own screens:
*"a factual log of what was practised, never a score"*. A count says that players use the tempo, and
nothing about how well.

The count is of runs, not of the command moves made on the Done screen. A move is written down only
when a note is written with it, so most moves leave nothing to count. The Done screen's *How clean
did that feel?* rating is never sent (D13).

### D5 — The country, not the IP address

The country comes from the App Store storefront (`Storefront.current?.countryCode`) and is printed on
*What's sent* (D8). The same value decides whether the player is asked or told (D7). This replaces
0147's `Locale.current.region`, which is a setting the player chose, not where they live. If the
storefront is unknown the field is empty, and the player is asked.

The country only, never a region or a city. A town, together with an install ID, a day-by-day record
and Your sound, could pick out one player in a small place.

**The IP address is not stored, not logged, and nothing is derived from it.** It reaches the server
with every request because that is how the internet works, and that is the only reason it is there.
A country looked up from the IP was considered and rejected:

- The player could not see it before it was sent, which breaks 0161 D3.
- It is wrong for anyone on a VPN or abroad.
- Keeping the IP would mean keeping personal data for no gain.
- It needs a location database to license and keep up to date.

### D6 — Your sound goes only on its own yes, in every region

0113 says the profile *"never leaves the device without an explicit, later, opt-in decision of its
own"*. 0236 took that decision for the artist name, in a file the player sends. This takes it for
**Your sound**, and only for Your sound:

- **Its own switch, off until the player turns it on, everywhere.** That includes the UK, where
  summaries are on by default. Your sound describes the player, not how they use the app. It goes
  beyond what the UK's statistics exception covers (the soft edge 0147 §5 found), and 0113 promised a
  yes.
- **Fields:** what they play, which neck, experience, genres, dream and time most days. Each is sent
  as its enum's raw value, and an unanswered question is left out. **Never sent:** the artist name and
  long-term goals, because goals can be typed.
- **When it's sent:** when the switch goes on, and again when an answer changes. The server keeps each
  version with the date it took effect, so a day can be read against the Your sound of that day.
- **Turning it off deletes the server's copy.**

### D7 — Who is asked, and who is told

0147's split, rebuilt for summaries. Region comes from D5.

**EEA and Switzerland: asked.** Nothing is sent until the player says yes.

- **When:** a sheet after the first practice, as a rung of Home's one-time ladder, before the review
  ask (0214 D2).
- **What it shows:** the player's own first day, exactly as it would be sent, under *Sent exactly as
  this*, and the Your sound line with its own switch, off.
- **The choice:** *Send each day* and *Don't send* carry equal weight, and every other way out leaves
  sending off.

**UK and everywhere else: told, and able to turn it off.** This is the DUAA 2025 Sch A1 para 5 route
(0147).

- **The note:** one line under the first-run questions, on every step, including the first step,
  where *Skip* leaves:
  > Red Moon sends a daily summary of how much you practised, never what you played or wrote. Turn
  > it off in Settings ▸ Privacy.
- **The default:** on.
- **The sheet:** the same sheet after the first practice, in its second mode. It shows the first day
  as sent, says that it's on, and asks about Your sound, off by default. *Turn summaries off* is
  reachable at equal weight. Installs from before this build get the sheet too, whether or not they
  ever saw the note.
- **The wording:** this is notice and objection, not consent. No copy here may say the player agreed.

**The gate is derived, not stored.** "Has practised" means the practice log has a run. `hasPracticed`
is one of 0239 D4's retired keys and is not reused.

### D8 — Settings ▸ Privacy, and the record of the yes

The *Privacy* destination returns to the Settings hub (0162 D2). Its row says the state: *Sending
summaries* or *Off* (0162 D3). The screen holds:

- **Send practice summaries:** a switch.
- **Include Your sound:** a switch (D6).
- **What's sent:** the last 14 days as they were sent, in the same words and numbers, followed by the
  Your sound line and the country. This is shown, not disclosed (0161 D3). The screen and the request
  body read the same summary value, and a test fails if the body carries anything the screen doesn't
  print, as `testPayloadCarriesNothingTheSheetDoesNotShow` does for the support form.
- **Delete what I've sent:** deletes every day and Your sound version for this install on the server.
  If sending stays on, a new install ID starts.
- **The install ID,** in small type, so a player who writes in can name it.

Turning a switch off stops sending at once. Turning summaries off asks whether to delete what has been
sent.

**The record.** The server keeps, with the install:

- whether the player was asked or told;
- which version of the wording they saw;
- when.

UK GDPR Art 7(1) needs this to show that consent was given. It goes up with the first send, and again
whenever the wording changes.

### D9 — When it sends: on opening the app, never in the background

When the app becomes active and sending is on, it sends every finished day that hasn't been sent yet,
in one request:

- **How far back:** at most 14 days, and never from before sending began.
- **Today:** never sent until it's over, so a day's row is final.
- **No connection:** the days wait for the next time.

There is no background task, no new background mode and no new entitlement. Debug builds send to the
dev stage, and UI tests send nothing.

New `UserDefaults` keys, with names that are not any of 0239 D4's retired four:

- the install ID;
- the two switches;
- the asked-or-told model;
- the wording version;
- the last day sent.

They stay on the device. The store has no iCloud (`PocketStore` sets `cloudKitDatabase: .none`), so
nothing syncs between devices and two phones are two installs.

### D10 — The install ID

A random UUID, made when sending first starts:

- **Not derived from anything:** not the advertising identifier, not `identifierForVendor`, not the
  Apple ID, nothing about the device.
- **New on a reinstall, and after *Delete what I've sent*.**
- **Not used to link anything else.** It is the only identifier in the summary.

The data is therefore **pseudonymous, which makes it personal data** under UK GDPR. 0120's design was
anonymous, and 0120 recorded that an erasure request had nothing to erase. Here it does, so access
(D8's *What's sent*), erasure (D8's *Delete*) and retention (D12) all apply, and all three are built.

### D11 — The payload is a closed type

`PracticeSummary` holds only enums, whole numbers and dates. It has **no `String` property**, apart
from an enum's raw value and the version and country fields, which are pattern-checked. So a song
title, a drill name or a note cannot get in by construction. This is the idea from 0120 §4, in a new
form.

- **A frozen wire format.** Raw values are part of the contract. Renaming a Swift case keeps the old
  raw value. A new case is added to the server's list first, and the server is deployed **before** the
  app build that can send the new value.
- **One contract, checked from both sides.**
  `infrastructure/practice-summaries/summary.schema.json` is the contract. A unit test reads it and
  fails if the app can produce a raw value it doesn't list. The server rejects anything the schema
  doesn't allow.
- **A lint rule.** `practice_summary_no_free_strings`, scoped to the summary's file, fails the build
  on a stored `String` property. It is the old analytics rule's job, under a new name.

### D12 — The server: AWS serverless, in London

Built as 0002 and 0187 D3 planned the backend:

- **The pieces:** an HTTP API, a Lambda and DynamoDB on demand, managed by Terraform in
  `infrastructure/`.
- **Who can send:** App Attest proves that a request comes from Red Moon on a real iPhone. There is no
  secret in the app (AGENTS.md).
- **Region:** `eu-west-2`.
- **Retention:** rows expire 24 months after their day.
- **No backups:** DynamoDB's point-in-time recovery stays off, so a deletion is final.
- **The IP address** is never written anywhere (D5).

`infrastructure/practice-summaries/README.md` is the brief for the cloud engineer who builds it:
endpoints, payload, App Attest, the table, security, cost and what counts as done.

**Cost,** from AWS's London price list on 2026-12-08:

- About $3 per million sends: a few cents a month at 500 players a day, and about $4 at 50,000.
- No fixed cost.
- With the API capped at 10 requests a second, a month of junk requests costs about $40, and a budget
  alert reports it on the first day.

**Considered and rejected:**

- **Formspree** suits only a manual send.
- **TelemetryDeck or Aptabase** would bring back an SDK, a processor and a key carve-out in the client.
  They are built for events, and 0239's fixed costs come back with them.
- **Self-hosted Aptabase** is still built for events.

### D13 — What is never sent

Never sent:

- the artist name;
- the names of songs, drills, routines, loops, folders or goals;
- anything typed, including what notes say;
- takes, recordings or any audio;
- pictures and links;
- tempos and other numbers about the music (D4);
- the Done screen's rating, and mastery or focus;
- exact times (only the part of the day);
- anything finer than the country;
- the advertising identifier.

**"Your playing never leaves your device" stays true** (0092). The line *"Red Moon does not use the
advertising identifier or the App Tracking Transparency prompt, and it never will"* stays word for
word (0120 §1, 0240).

### D14 — A professional check before the public build sends anything

0120 asked for one, and 0147 asked again. 0239 called it moot because nothing was collected, and it
isn't moot any more. The check covers:

- D7's split and its wording;
- D6's separate yes;
- whether a day-by-day record with an install ID stays inside DUAA's statistics exception;
- the lawful basis for the UK half: legitimate interests, with a short written assessment.

If the check disagrees with the UK half, the fallback is to ask everywhere, using the EEA sheet
worldwide. That is a change of default, not a redesign.

## Alternatives rejected

- **Event analytics again.** 0239's two findings stand: the vocabulary drifted, and the cost was
  fixed.
- **A monthly giveaway for the data.** It ties the yes to a prize, which makes "freely given" harder to
  show, and it needs a sponsor. It was Tomisin's first idea, and the summary became the thing to build.
- **A manual monthly send** (the canvas's *Send my summary*). Only the players who remember would send,
  so the sample chooses itself. With no install ID there would be no record over time. Tomisin chose
  automatic sending, with consent.
- **Labels by name, tempo with a direction.** D3, D4.
- **A country from the IP address.** D5.
- **Your sound on by default where summaries are.** D6.
- **Ask everyone, everywhere.** Simpler: one sheet, one path. It sends fewer summaries. Tomisin chose
  the region split, and asking everywhere is the fallback in D14.

## Consequences

- **The claim changes.** *"Red Moon doesn't count what you do in it"* (0239 D5) goes. The new line, to
  agree in every text: *Red Moon sends a daily summary of how much you practised, never what you played
  or wrote, and you can read every line of it in Settings ▸ Privacy.* "Your playing never leaves your
  device" and the advertising-identifier line stay.
- **Owed before the build that sends ships:**
  - `docs/privacy-policy.md`, and the live policy on the `site` branch (`app/privacy/`, 0306), in their
    own PR;
  - `PrivacyInfo.xcprivacy`;
  - the App Store Connect App Privacy label (1.6.1 was submitted as *Data Not Collected*; the label
    changes with the build that sends);
  - `docs/app-store-listing-copy.md`;
  - the FAQ answer *"Does Red Moon listen to or send my playing?"* (`FAQEntry.swift`);
  - the manual's privacy, settings and getting-started pages;
  - `docs/design-brief.md` §4.3;
  - `PROJECT.md`;
  - `docs/architecture.md`;
  - App Review notes (the app now makes a call of its own).
- **The Practice log revamp comes first, and it shares definitions with the summary.** Its *When you
  play* builds the parts of the day, and its breakdowns build minutes by template. The summary reads
  the same functions, so the screen a player reads and the line that is sent cannot disagree. The
  revamp sends nothing and needs its own ADR: it reopens 0186's rejected summary and amends 0171 D6/D7
  and 0295 D1.
- **What 0239 D3 gave up is partly back.** Whether people practise, how and when. Not which features
  they reach.
- **EEA figures are limited by consent.** A comparison across regions compares different groups, as
  0147 noted.
- **The order matters:** the server's dev stage, then the app against dev, then the server's prod
  stage, then the privacy texts, then the build. The server always ships before an app build that
  sends anything new.
- **The app makes a network call of its own** for the first time since 0239. App Review sees an app
  that collects data. The privacy label and the review notes have to say so before submission.
- **Unaffected:** 0070 (nothing that grades playing is sent), 0092's audio boundary, 0161's support
  form, and 0120 §1 as amended by 0240.
