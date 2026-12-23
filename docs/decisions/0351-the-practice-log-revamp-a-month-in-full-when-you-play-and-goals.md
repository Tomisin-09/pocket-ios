# ADR 0351 — The Practice log revamp: a month in full, When you play, and Goals

- **Status:** Accepted on 2026-12-09, once all four slices and the headings had been built and tried
  on a phone (PR #509). Tomisin chose, that day: both recap pictures (D2), with Month first for a
  month that reached no new tempo; *What you played* inline (D3); Goals opening the By goal rows
  with the time line (D6, D7); headings for the three periods (D10); the recap card in the first
  week plus a row for every finished month (D1); and Export as spreadsheet (D8). The rest follows
  the design, the canvas *Red Moon — Building on the practice log*, page *Lighter*
  (https://claude.ai/artifact/9TxjkhSYJUQ9WT5c2q7m1Q). Built in slices (below) on
  `pocket-523-practice-log-revamp`.
- **Date:** 2026-12-09
- **Amends:** ADR 0186 — its rejected alternative, *a weekly or annual summary*, is taken up for one
  month at a time: a recap the player opens on a screen they chose, and may share as a picture (D1,
  D2). The rest stands: the app still never notices an absence, and nothing here notifies.
- **Amends:** ADR 0117 — the deferred *wrapped* card arrives at the scale of a month (D1, D2). The
  year tier and a year in review stay deferred.
- **Amends:** ADR 0171 — **D6**: the read-only echo on the Practice log is replaced by a Goals row
  that opens a screen, so the echo gains a tap-through; the screen is still read-only (D6). **D7**:
  *last practised* is read from the same claims the By goal rows count, not from `CandidateDeriver`
  (D6). D7's ban on a denominator, a percentage or a bar stands.
- **Amends:** ADR 0241 — **D1**: the current month's header names the month alone (*December*), where
  it read *This month · December*, and the section headers become headings in large type (D10). Past
  periods are named as D1 says, and D2's arrows and its way back to now are unchanged.
- **Relates to:** 0070 (never grades) · 0269 (tap-a-day, unchanged by D3) · 0268 (the grid the Month picture draws) · 0298 and 0299 (By goal,
  which Goals opens) · 0258 (a row that says its value) · 0236 (local exports, D8) · 0349 (Send my
  summary, not in this build, D9) · 0113 (account-free: everything here is derived on the phone) ·
  `docs/design-brief.md` §3.5 (numbers shown, never judged).
- **Schema:** none. Everything is derived from `PracticeRun`, `LongTermGoal`, `Profile` and the
  library.

## Context

The Practice log today is This week (figures, bar chart, *What you played*), This month (figures,
the grid of ADR 0268, *What you played*), All-time, and a read-only echo of the long-term goals
(ADR 0171 D6). It answers *how much* and *on what*. Two questions it can't answer were raised on
the canvas on 2026-12-08: *when* do I play, and is my practice going where I said it would.

Three things on the canvas ran into earlier decisions, and Tomisin settled them on 2026-12-09:

- **The recap** collides with ADR 0186, which rejected a weekly or annual summary because *"a
  summary is a verdict wearing statistics… the interesting cell is always the empty one."* Offered
  a recap of tempos alone (no grid, so no empty days in a shared picture), both pictures, or
  nothing, Tomisin chose **both pictures**.
- **Goals.** Per-goal minutes were rejected in ADR 0295, reopened by Tomisin on 2026-11-15 as
  review-and-adjust, and built in ADR 0298 as *What you played › By goal*. The canvas drew a Goals
  screen with its own count. Two counts of one goal is worse than one, and the echo already counts
  differently from By goal: it re-derives skill → unit through `CandidateDeriver` (0171 D7), while By
  goal counts what the planner would schedule, in the mode it would run it (0298 D2). Tomisin chose
  **a Goals row that opens the By goal rows**, with the *Time most days* line.
- **What you played.** The canvas drew it as one row under the month. Tapping a day narrows it in
  place (ADR 0269), and behind a row that list is no longer in view. Tomisin chose to **keep it
  inline**.

## Decisions

### D1 — *‹Month›, in full*: a card in the first week, then a screen

When a month with any practice has ended, a card leads the Practice log for the first seven days of
the next: *November, in full*, over a line of what it holds (*3 new tempos · 6 takes · 11 notes*,
each part only when it isn't zero). It opens the recap screen. After the seventh day the card goes;
nothing counts down to it or marks it missed, and it is not a notification.

**And a row for every finished month** (Tomisin, 2026-12-09). Asked whether a recap should be
reachable once its week has passed, Tomisin chose the card *and* a row: *More about* a month that
is over carries *‹Month›, in full* as its first row, with the card's line as its value (D4). So a
recap missed in its first week is never gone, and the card is a way in, not the only one.

As built (slice 3):

- The card sits above *This week*, since it is about a month that page no longer shows.
- A month with no new tempos, takes or notes reads its time on the line (*6 h 45 min*), so the
  line is never empty and never says *0*.
- The card's month is named by the month section's rule, so the first week of January reads
  *December 2026, in full*.

### D2 — Two pictures, and the player picks one to share

The recap screen shows one of two pictures behind a switch, **Tempos** or **Month**, and *Share
this picture* sends it through the share sheet as a 3:4 image. Nothing leaves the phone unless the
player shares it.

- Both carry the Red Moon wordmark, the player's artist name if they set one, the month, and
  their instrument.
- **Tempos** (what it opens on, unless the month reached no new tempo: then **Month** opens, since
  the Tempos picture would be mostly empty, Tomisin 2026-12-09; `RecapPicture.Kind.opening(for:)`):
  the month's new tempos (`TempoRecord`: faster than that drill had
  been logged at that rhythm), each as *from → to*, at most three, then *and N more*. Then *Played
  most*, the two songs with the most time. Then the month's time, takes and notes. A month with no
  new tempos has a picture without that section, never a line saying there were none.
- **Month**: the month's grid, shaded against the month's own typical day (ADR 0268), with the same
  time, takes and notes.

As built (slice 3):

- **One line per drill and rhythm**, from the best it had before the month's first new tempo to the
  month's last, however many times the month raised it. The count on the card stays every new
  tempo, the month section's figure.
- **Ordered by the month's minutes on the drill**, then by when it first rose: never by the size of
  the jump, which would turn the list into a table of bests. The rhythm is named (*Spider Walk ·
  16ths*) only when one drill has lines at two rhythms (ADR 0121). A deleted drill keeps the name it
  was logged under, as in *What you played*.
- **Played most** counts as *By song* does (ADR 0295) and names only songs still in the library: a
  picture to send names what the player still has, and *Song not recorded* isn't a song.
- **Takes** are the month's recordings (`Recording`), **notes** its journal entries, as *All-time*
  counts notes.
- **The instrument** is Settings ▸ You's answer: *on guitar*, *on keys*, *singing*, *producing*;
  nothing for *something else* or no answer, rather than a guess.
- **The picture is fixed**: 360 × 480 points, drawn at 3× (1080 × 1440), always dark, in point
  sizes rather than text styles, so it looks the same whoever opens it. The mark and the accent
  follow the player's moon theme. It closes on *Made in Red Moon, a practice studio*, as the canvas's
  picture does. `RecapPicture` draws it on screen and `ImageRenderer` (new to the app) draws the
  same view into the image, so what is shown is what is sent.
- **The lockup, not a typed name** (Tomisin, 2026-12-09, on the phone): the theme's own cut of the
  mark beside the wordmark, in `SettingsBrandHeader`'s proportions.
- **Shared as an image, not a file** (the same day). The first build handed the share sheet a PNG
  file through `ShareLink`: WhatsApp opened it as a blank screen, and the sheet offered no *Save
  Image*. It now goes through `SharePresenter.present(image:title:)` as the image itself, which
  every app that takes a photo accepts, with link metadata so the sheet still shows the title and a
  preview. *Save Image* also needs `NSPhotoLibraryAddUsageDescription`, the add-only Photos key,
  asked for the first time the player saves, never at launch.

What answers ADR 0186: nothing compares the month with another, there is no *best*, no streak and
no day count on the Tempos picture, and no word that judges. The empty days appear only on the
Month picture, which the player picks; its shading is against their own month, so it compares them
with no one.

### D3 — *What you played* stays where it is

Under This week and under This month, with its By kind / By song / By goal switch, and tapping a day
still narrows it in place. ADR 0241 and 0269 are unchanged.

### D4 — *More about ‹Month›*: rows that say their value

At the foot of the month section, rows in the shape of ADR 0258, each showing its answer:

- **‹Month›, in full**, once the month is over: the card's line, *3 new tempos · 6 takes · 11 notes*
  (D1, added 2026-12-09).
- **When you play**: *Evenings, mostly · 24 min a sitting* (D5).
- **Goals**: *8 h 45 min on goals · 22 h 55 min free play* (D6), offered once a long-term goal
  exists, as By goal is (0298 D6).

They follow the month the pager shows, so a past month answers for itself.

### D5 — When you play: one answer at a time

A screen with a switch of three, for the month shown:

- **Time of day**: minutes in the morning (5am–12), afternoon (12–5pm), evening (5–10pm) and late
  (after 10pm). A run counts in the part of the day it started.
- **Day**: minutes on each weekday, the month's Mondays together, its Tuesdays together, and so on.
- **Length**: sittings by length: under 10 minutes, 10–20, 20–40, 40 or more. A sitting is the log's
  own, runs with no gap longer than 30 minutes (`PracticeLog.sittingGap`); the canvas's 15 was a
  drawing error.

Each has a headline that states a fact: *Evenings, mostly* and *Sundays, mostly* name the part with
the most minutes, and say nothing when two parts tie; *24 min, the middle sitting* is the median.
Minutes and counts only, never a share. The arithmetic is a pure type in `Core/Stats`, unit-tested.

### D6 — Goals opens the By goal rows, and replaces the echo

The Goals row opens a screen showing the month's By goal rows exactly as ADR 0298 counts them: in
rank order, met goals after, a goal with no time listed once there was practice it could have had,
*Free play* last, and each row opening onto its kinds of work.

Each goal adds when something it counts was last played, read from the same claims over the whole
log, or *not yet*. So one screen has one way of counting a goal. The skill count leaves (the goal's
editor shows it). `LongTermGoalEchoSection` goes, and with it `LongTermGoalEcho`, which nothing
else read.

As built (slice 2):

- **A run two goals could claim dates the higher-ranked one only**, the rule By goal already
  applies to its time (0298 D3). The echo derived each goal alone and credited both, which suited a
  list with no time on it; beside a time figure it would put *No time in November* next to a *last
  practised* that November's practice gave. The order is the player's ranking, not the minutes.
- **The rank number is the goal's place among all unmet goals**, so it matches Practice ▸ Edit goals
  even when a goal above isn't listed that month. A met goal shows a tick instead.
- *Last practised* reads *today*, *yesterday* or *N days ago*, counted in calendar days, and past a
  week the date, since *last month* names no day.
- Each row opens in place, as *What you played* does. No bars (0171 D7).

The screen stays read-only (0171 D6, 0298 *Adjusting stays where it was*): no Edit, no reorder. A
footnote says where each thing is changed: a goal in Practice › Long-term goals, the time in
Settings › Your sound.

### D7 — Time most days, beside a middle day

Under the goals, two figures: *You chose ~30 min* (the Your sound setting, `PracticeMinutes`) and
*A middle day you played: 1 h 20 min*, the median of the days in that month **with** practice (with
an even count, the shorter of the two middle days, as the middle sitting in D5). Days without
practice are not counted, so the line cannot report an absence.

No ratio, colour, arrow or *on track*. With the setting not chosen, only the middle day shows;
*It varies* shows as chosen.

Why this isn't the target 0171 D7 and ADR 0070 rule out: the choice is the player's own description
of themselves, from *How long most days?*, and the planner already uses it to size a session. Seen
beside what happened, it is something to correct, and correcting it changes the sessions the app
builds. It is not per goal: 0298's refusal of a time target per goal stands.

### D8 — Export as spreadsheet, from the ⋯ menu

The Practice log's ⋯ menu offers *Export as spreadsheet*: a CSV of every run (date, start, minutes,
kind, name as it is now, song) handed to the share sheet, local like the other exports (ADR 0236).
Built last. Confirmed by Tomisin on 2026-12-09, once the recap was on the phone.

As built (slice 4):

- **The menu.** `ellipsis.circle` at the top right of the Practice log, labelled *Practice log
  actions*, holding one item, *Export spreadsheet…*: named as *Export take…* is, ellipsis and all,
  because the share sheet comes next. *Export as spreadsheet…* was tried first and the menu broke it
  as *spread-sheet*. Absent when nothing has been logged: a file of one header row says nothing.
- **The columns** (`PracticeLogSpreadsheet.header`): Date, Start, Minutes, Kind, Name, Song,
  Tempo (BPM), Rhythm, Speed (%). The last three are added to D8's list because the log holds them
  and they are what a player charts. A loop's tempo is a percent of the original (ADR 0082) and an
  exercise's a BPM, and a run never has both, so they are two numeric columns rather than one of
  mixed text. The rhythm is given only beside a BPM, which is the only thing it qualifies (ADR 0121).
- **Every run, oldest first**, one row each. No totals, no best, nothing that grades (ADR 0070): a
  spreadsheet can add those, and the file does not.
- **Names as *What you played* gives them** (`PracticeBreakdown.name(of:names:)`): the live name, or
  the name a deleted unit was logged under. **Song** is the song the run counts under in *By song*
  (ADR 0295), so a filter on it gathers a song's play-alongs, its loops, and any exercise linked to that song alone.
- **Date and start in the phone's own calendar**, as `2026-11-03` and `07:30`, which every
  spreadsheet reads as a date and a time. Minutes to one decimal, with a full stop whatever the
  region, because the comma is the separator.
- **Read back as written.** RFC 4180 quoting, CRLF line ends, and a UTF-8 byte-order mark so Excel
  doesn't garble `·` and accented names. A text cell that starts with `=`, `+`, `-` or `@` is led
  with an apostrophe so no spreadsheet runs it as a formula: a name can come from someone else, in a
  routine or song they sent (ADR 0188).
- **A file, not an image** (contrast D2): `PracticeLogSpreadsheetFile` is a `Transferable` CSV
  through `ShareLink`, written into the outbox (ADR 0236) only once a destination is picked, and
  named *Red Moon practice log · 9 Dec 2026.csv*.

### D9 — Send my summary is not in this build

It belonged to ADR 0349 and was to arrive with it, as a link on the recap screen. 0349 was withdrawn on
2026-12-10, so it isn't coming.

### D10 — Headings for the three periods

Asked for by Tomisin on 2026-12-09, with slice 2 on the phone: the week, the month and all-time ran
together. Their headers were small grey capitals, the quietest text on the screen and quieter than
*What you played* inside them, so the eye found the sub-heading and lost the period. And *More
about ‹Month›* had a header just like the month's, so it read as a fourth period.

- *This week*, the month and *All-time* are headings in large type, in the text colour
  (`PracticeLogHeading`). A past period is named as before (*23–29 Nov*, *November*), with ‹ › and
  the way back to now beside it.
- The current month is named alone, *December*. At that size *This month ·* was a prefix to read
  past. The name was the point of 0241 D1's header (a grid scrolled past the top of the screen
  needs its month), and the name stays.
- *More about ‹Month›* moves inside the month section, at its foot, under a small grey sub-heading
  with a rule above it, as *What you played* has. It still follows the month's pager and is still
  absent for an empty month.
- No rule between the periods. Add one only if the headings turn out not to be enough.

Home's *This week* strip keeps its small capitals (`HomeSection`): there it is one section among
Home's, not a part of a long screen.

## Slices

1. **When you play**: the pure type, the screen, and *More about ‹Month›* with its first row.
   Built 2026-12-09.
2. **Goals**: the row, the screen, last practised from the claims, Time most days; the echo goes.
   Built 2026-12-09 (`PracticeGoals`, `PracticeLogGoalsView`).
   **Headings** (D10), asked for once slice 2 was on the phone. Built 2026-12-09.
3. **The recap**: the card, the screen, both pictures and sharing. `ImageRenderer` is new to the
   app; a hosted-window snapshot checks the picture. Built 2026-12-09 (`MonthRecap`,
   `MonthRecapView`, `RecapPicture`), with the row for every finished month (D1).
4. **Export as spreadsheet** (D8). Built 2026-12-09 (`PracticeLogSpreadsheet`,
   `PracticeLogActionsMenu`).

The CI UI-tests job timeout (90 → 120 minutes) rides on this branch; it is not part of this
decision. Why is in `ci.yml`.

## Consequences

- **Privacy:** nothing new leaves the phone except a picture or a spreadsheet the player shares
  themselves. The privacy manifest and the App Store label don't change: saving to Photos collects
  nothing. **Info.plist gains `NSPhotoLibraryAddUsageDescription`** (add-only; the app still carries
  no key to read the library), so the microphone and notifications are no longer the only
  permissions. The live privacy policy on the `site` branch says the microphone is the only one, and
  is owed its own PR there; `docs/manual/privacy.md` and the review notes in
  `docs/app-store-listing-copy.md` change with this one.
- **Docs, per slice:** `docs/manual/journal-and-practice-log.md`, `PROJECT.md` (screens),
  `docs/design-brief.md` (screen inventory), `CHANGELOG.md`. Practice log figures in the manual go
  stale; add them to the reshoot notes.
- **Words:** the recap's copy is user-facing and goes through `check-manual.py` like the rest;
  C7's banned words (streaks, *this year*) stay out.
- **Tests:** the pure logic (parts of the day, weekdays, sitting lengths, the headlines and their
  ties, the middle day, last practised from the claims, which new tempos make the picture) is
  unit-tested. A UI test opens each row's screen and comes back.

## Alternatives considered

- **What you played as one row** (the canvas's first drawing). Rejected, D3: tapping a day would
  narrow a list the player can't see.
- **A Goals screen with its own count.** Rejected, D6: two ways of counting one goal on one screen.
- **The Tempos picture alone.** Offered; Tomisin chose both.
- **Leaving 0186 standing.** Offered; Tomisin chose to reopen it for a month at a time.
- **Month by month, How a sitting starts.** Cut on the canvas on 2026-12-08: the month pager already
  goes back, and the second answered nothing a player would change.
- **A notification when a month ends.** No. That is the app noticing, which 0186 still rules out.
- **Week, Month and All-time as tabs** (D10). Rejected: two thirds of the log would be hidden at
  any time, and the scroll from this week down to all-time is the screen.
- **A card around each period** (D10). Rejected: the grid, *What you played* and the More rows
  already sit on surfaces, and cards inside cards get heavy.
