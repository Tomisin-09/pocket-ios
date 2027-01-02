# The Red Moon Practice manual

This is the canonical copy of the public user manual. It is written here, reviewed alongside the
code it describes, and rendered by the website (this repo's `site` branch, ADR 0306) at
`/manual/<slug>` — **one markdown file, one route, no exceptions.** The site is a rendering target,
not an author.

**Publishing is an export, not a port** ([ADR 0217](../decisions/0217-the-manual-is-rendered-not-ported.md)).
The site keeps a copy of these pages in its `content/manual/` and renders every one of them from a
single route at build time; nothing in the site is written by hand per page, and nothing there may
be edited, because the next export replaces it. To publish a change:

```sh
./scripts/export-manual.py ~/Documents/pocket-site                  # the text
./scripts/export-manual.py ~/Documents/pocket-site --figures FILE   # and figures
```

where `~/Documents/pocket-site` is a checkout of `site` on a `pocket-0XX` branch cut from it; then
commit there and open a PR into `site`, which deploys on merge, so merging is publishing. The export
runs `check-manual.py` first, and the site build fails on a link or `#anchor` that names nothing.
**A figure is published by being on the `--figures` list**, which holds only figures somebody has
compared against the current app; a marker with no image renders as nothing, so a page ships text
first. The `references/section` row in the shoot table below is why.

The decision behind all of it is [ADR 0165 — the manual quotes the app](../decisions/0165-the-manual-quotes-the-app.md).
Read it before writing a page. The short version:

> **The manual owns procedure. The app owns nomenclature and definition. StoreKit owns the numbers.
> The privacy policy owns the commitments.**

`scripts/check-manual.py` enforces the half of that a script can enforce, and it runs on every push
— including docs-only pushes, where the test suite does not.

## The pages

Ordering lives here and nowhere else: filenames carry no numeric prefix, because a prefix *and* an
index is two orderings that drift apart.

### The spine — how to do a thing

Grouped, since 2026-08-17, under the two halves the product is the **intersection** of
(`docs/positioning.md` §1). The grouping is the argument: an unbroken list of fifteen pages that
happens to open with looping reads as *this is a looping app with extras*, which is the claim
`docs/positioning.md` establishes we cannot defend. Naming the halves says what the flat list was
only ever able to imply. **No page moved and no prose moved** — the headings are new, the order
inside them is the order that was already there.

**Start here**

| Page | The goal it serves | Status |
|---|---|---|
| `getting-started` | What this is, what you need, and a first session in three moves | Slice A |

**The audio half — your own music, slowed right down**

| Page | The goal it serves | Status |
|---|---|---|
| `songs` | Get your own music in, and find it again | Slice A |
| `looping` | The loop workflow, end to end — the largest page | Slice A |

**The session half — what you practise, and in what order**

| Page | The goal it serves | Status |
|---|---|---|
| `exercises` | Run what shipped, then build your own | Slice B |
| `routines` | Put exercises in an order and play them | Slice B |
| `sessions` | Let the app plan a session around a goal | Slice B |

**Around both halves**

| Page | The goal it serves | Status |
|---|---|---|
| `references` | Keep the thread back to whoever taught you the thing | Slice D |
| `journal-and-practice-log` | Write down what happened, and look back at it | Slice C |
| `metronome` | The click on its own | Slice C |
| `toolkit` | Tuner, saved chords, glossary, help | Slice C |
| `puzzles` | Check what you know about the neck, intervals, scales and progressions | ADR 0378 |

**The rest**

| Page | The goal it serves | Status |
|---|---|---|
| `privacy` | Where your data lives and what leaves the device | Slice C |
| `gestures` | Every hold, drag, pinch and swipe in one place | Slice A |
| `accessibility` | Larger words, VoiceOver, your voice, and less movement | ADR 0440 |
| `terms` | The app's own words for the things it measures | Slice A |
| `shots` | Screenshot manifest — **generated** from the page markers, never hand-kept | Generated |

### The reference wing — what a screen is

| Page | Covers | Status |
|---|---|---|
| `reference/README` | How to read the wing, and its own conventions | Phase 4 |
| `reference/home-and-library` | Home, first-run, Song library and its sheets | Phase 4 |
| `reference/song-player` | The waveform screen band by band, its sheets, landscape | Phase 4 |
| `reference/practice` | Practice hub, Planner, Routines, Exercises, Loops | Phase 4 |
| `reference/tools-and-journal` | Metronome, Journal, Practice log, Toolkit | Phase 4 |
| `reference/settings` | Reaching Settings, and each of its eight destinations | Phase 4 |

Written in slices: Slice A is `getting-started` · `songs` · `looping` · `gestures` · `terms` — the
first hour, and the way most players come in. Slice B is `exercises` · `routines` · `sessions` — the
session half, where the loops from Slice A become blocks in something you press play on. Slice C is
`journal-and-practice-log` · `metronome` · `toolkit` · `subscription` · `privacy` — the rest of the app.
(`subscription` was deleted when Red Moon became free, ADR 0237.)
The reference wing came last on purpose, so the how-tos already knew what they were linking into.
Slice D is `references`, written with ADR 0167 rather than after it — the first page whose feature
and whose prose landed in the same change.

**`references` is one page, not four paragraphs.** The section it describes sits on exercises,
songs, loops *and* routines, so the four owner pages point at it and none of them restates it.
Four copies of the same explanation is four things to forget to update, which is the failure this
manual's whole discipline is written against.

**On the order: A before B is a teaching order, not a ranking.** Neither half is the thing the other
is built around — earlier drafts of this file and of `getting-started` said the whole product was
built around looping, which is a claim the market does not support. Looping still comes first
because it is what a new player does on day one and it needs no vocabulary. If you rewrite a page's
framing, keep that distinction: **first** is about sequence, never about which half matters.

The headings above are the second attempt at holding that line. The first was this paragraph on its
own, and a paragraph asking readers not to draw the obvious inference from a list is weaker than a
list that does not invite it. **`references` sits in neither half deliberately** — it hangs off
exercises, songs, loops and routines alike, and putting it in one half would misfile the feature
that exists to say the app is not the source for either.

**The prose is complete.** What remains is Phase 5: shooting the images the markers describe.

### Phase 5 runs in three stages, and they are not interchangeable

Learned by interleaving them and paying for it. **Seed everything first, drive area by area, review
the whole set once.**

1. **Seed.** Audit every marker's `state:` against what the store actually holds, and make all the
   seed additions in one pass. A seed change is retroactive: it invalidates every figure already
   shot, because the set is only a set if all of it came from one device state — which is why
   `shoot-manual.sh` files narrowed runs into `filed-partial/` and reserves `filed/` for a full one.
   Verify seed work against the **model**, not by shooting it.
2. **Drive.** One class per area of the manual, each run narrowed with `POCKET_SHOOT_ONLY`. This
   stage cannot be batched: selectors are only discoverable by running, a failed shoot exits before
   the filing step, and sixty tests written blind against guessed labels means one bad label files
   nothing after a nine-minute run. Images from these runs are throwaway — they prove the drive
   works, not the set.
3. **Review.** One full run, one erased device per pass, then open every one. `md5` the filed directory first:
   two identical images is the signature of a missed tap.

### What the audit found, and what is still open

The `state:` fields resolve against the seed except for these. None of them is a prose problem; each
is a device the shoot cannot currently produce.

| Markers | Needs | Status |
|---|---|---|
| `songs/empty-library` · `reference/loops-library` · `getting-started/first-run` | a launch with **no seed flags** — the seeded device has six songs with loops attached and skips the first-run questions | **solved — the `bare` pass.** `shoot-manual.sh` now drives an unseeded device as a pass of its own (`ManualBareShots`); `reference/loops-library` turned out not to need it and is shot in `base` |
| `songs/missing-audio` | a song whose file cannot be found | **solved — break the link mid-session, do not seed it.** `ScreenshotSeed.importReal` builds every seeded song with a bookmark into `Documents/SeedAudio/` and **no** `audioFileName`, so a seeded song is pre-0148-shaped and resolves through that bookmark alone until it is first opened. Delete one staged file (and the song's owned copy, if it has since adopted) and `SongAudioResolver.resolve` returns `nil` for that song and nothing else. Reversible — copy the master back. Recipe in `docs/manual-shoot-list.md` |
| `references/section` | a reference with a **file** attached, not just links | **solved — seeded (pocket-360).** `PracticeHistorySeed+References.swift` adds a picture to Alternate Picking through `ReferenceLinkStore.addAttachment`, drawn in code (ruled lines and fret numbers, nobody's handout), and the capture now scrolls to `Add a file` and requires the picture's row. The lesson stays: the old frame was a clean photograph of the section before ADR 0167 phase 2, under a marker already rewritten for it, and nothing caught it — `shoot-progress.py` asks whether a file exists and `check-manual.py` never opens one. **A prose change that renames or adds a control invalidates every figure showing that control**, and only a person comparing the two can say which |
| `toolkit/tuner` · `reference/tuner` | a microphone hearing a real string | already `device:`, noted in `ManualToolkitShots` |
| `songs/import-progress` | a multi-file import **caught in flight** | **cut in Phase 5**, with eleven other markers that photographed words the page already lists. If an import figure is wanted again, the shape is known: seed the batch past the picker and hold `SongImportModel.progress` under the test flag |

Everything else the markers name resolves: `Binta`'s `Chords` (the player's figures, on its real
waveform since 2026-10-03), `Slow Bend`'s `Verse riff` (the map pass), the `Feels` import, the four collections behind the filter menu, and — since this pass — two ranked long-term
goals and two extra routines.

## Standing rules for whoever writes here

1. **Quote, don't restate.** A definition that exists in `PracticeFieldInfo` or `SettingsInfo` is
   reproduced byte-for-byte. Editing the copy in Swift is fine and propagates; paraphrasing it here
   is what fails the check.
2. **Cite an FAQ question; never reproduce its answer.** Write *See Help & FAQs: "…"* and stop.
   An answer is version-locked to the build that shipped it; a page here outlives that build.
3. **Define no theory term.** Name it and point at Toolkit ▸ Glossary, which owns all 53 of them.
4. **Name no price and no period.** Not once, not "about a fortnight", not in an aside. StoreKit
   owns those, and this copy is read long after the build that prompted it.
5. **Nothing coaches, nothing grades** (ADR 0070). Describe what the app does and how to drive it.
6. **Second person, British spelling, product voice.** No first-person "I" — that voice belongs to
   the beta guide, which is a different document for a different audience.
7. **Never refer to an image by position.** No "shown above", no "to the right": floats collapse to
   full-width blocks on a narrow viewport, so position is not a stable fact.
8. **Write the `<!-- shot: -->` marker as you write the sentence**, not at shoot time. The marker
   carries role, crop rect and the state to seed; recording it while the page is fresh is what
   turns the shoot into a batch instead of archaeology.
9. **Vocabulary matches [docs/app-store-listing-copy.md](../app-store-listing-copy.md)**, so a
   reader arriving from the store listing meets the same words for the same things.

## Do not document — the parked list

No script can tell "there is no sync" from "sync" without pretending to be a parser, and a check
that false-fails gets disabled within a month. So this list is a **review** item, checked by a
human, and it is the first thing to reread when a page starts to feel thin.

- **Apple Music / Spotify as a practice source.** DRM audio cannot be tapped for waveform or
  time-stretch (ADR 0001). Apple Music is browse and metadata only.
- **CloudKit sync.** Practice data is local to the device.
- **The AI planner.** Charter only (ADR 0092); nothing ships.
- **Streaks, "this year", weekly goals on the Practice log.** These do not exist and are checked for by
  name, because there is no legitimate use of those words here.
- **Ear training and theory as *creatable* templates.** Ear training shipped as a loop mode, now called Active listening.
- **Any price, any trial length, or what is free and what is the plan.** StoreKit owns the numbers and the app's own plan screens own the line (ADR 0256); a manual page that names either is stale the day it changes. Say *the plan* and stop. A page may still say which of its own screen's things are free where the screen shows it with a lock, as `toolkit` (My progressions), `reference/settings` (themes and icons) and `puzzles` (Name the note, which ADR 0378 D9 asks it to name) do; the general line stays the app's.
- **Instruments beyond guitar and 4-string bass.** Ukulele and the rest are parked (ADR 0116).
- **Take sharing.** Parked pending legal advice (ADR 0150).
- ~~**The bundled demo song.**~~ **Resolved 2026-08-13, and it is not parked.** Walked in the
  build: `LibraryView`'s empty state still offers **Try the demo** beside **Import a song**. Since
  ADR 0383 (2026-12-20) it adds *Binta*, the starter track, and opens it; until then it inserted
  `Song.sample()`, Slow Bend, with loops and markers already on it. ADR 0148 §7 does not describe
  what shipped. `songs.md` documents it.

## The shot markers

Every figure is an HTML comment written beside the sentence it belongs to. It renders as nothing on
GitHub, so the repo copy still reads as prose, and the port turns it into an image.

```
<!-- shot: looping/speed-bar | role: band
     | alt: The speed bar showing the speed control, the metronome and the BPM readout
     | state: seeded library, Binta, speed reduced below 100% -->
```

- **`slug`** is `group/name` and names the *shot*, not the page. The same crop legitimately appears
  on two pages, so C10 deliberately does **not** require the group to match the filename — requiring
  that would force one of the two pages to invent a second name for one image.
- **`role`** is one of `glyph` · `detail` · `panel` · `band` · `screen` · `strip`.
- **`alt`** is required, and is empty *only* for `glyph`, where the control's name sits in bold text
  beside it and the image is reinforcement.
- **`state`** is what to seed and what must be on screen. Written now, while the page is fresh, so
  the shoot is a batch rather than archaeology.
- **`crop`** is `x,y,w,h` in device pixels against the **1206×2622 master**, and is filled at shoot
  time. That geometry is both the iPhone 17 simulator the walk ran on and the iPhone 16 Pro the
  `device:` shots come from, so driven and hand-shot figures are interchangeable pixel for pixel and
  one set of rects measures both. The App Store material sits at 1320×2868 and is **not** a source
  for this manual (see below); where a frame has to come across, downscale it — resampling 1320 down
  to 1206 lands within two pixels of the master, and going the other way softens the type. C10
  validates the format when a marker carries one.
- **`device:`** marks a shot the simulator cannot produce. The tuner hearing a real string is the only one.

## Capturing the states — what the simulator can and cannot do

Slice A's pages were written with the build running, driven through their flows on an **iPhone 17
simulator (1206×2622)**. What that walk settled, so Phase 5 does not rediscover it:

- **Seed audio must be WAV.** `ScreenshotSeed` reads `Documents/SeedAudio/`, and the simulator's
  decoder silently fails on the `.m4a` masters — the seed then imports nothing, `importReal` returns
  early, and the library shows one song (Slow Bend, the built-in) instead of six. `afconvert -f
  WAVE -d LEI16@44100` over the masters fixes it. A one-song library looks like a working seed, so
  check the count before shooting.
- **The import picker is a separate process.** `app.screenshot()` returns a clean picture of Home
  with no picker in it. Capture that state with `XCUIScreen.main.screenshot()`.
- **A phone on its side is photographed the same way,** with `XCUIScreen.main.screenshot()`.
  `app.screenshot()` comes back the right size with most of the screen cut off, which is why this file
  used to say the simulator couldn't render landscape and a real phone had to.
- **Rows below the fold do not exist.** SwiftUI has not built them, so they cannot be found or
  scrolled to by element — scroll first, then query. Under the default **↑ Title** grouping only
  the first four songs are on screen.
- **Anything the app only writes at runtime has to be seeded too.** `ScreenshotSeed` builds a
  library; it writes no `PracticeRun`, `JournalEntry`, `Recording` or `SavedChord`, because those are
  only ever written as somebody uses the app. The Practice log and the Journal therefore open empty on a
  freshly seeded install, and the Toolkit reads *My chords, none saved* — nine figures are of those
  screens. `-seedHistory` (`PracticeHistorySeed`) writes six weeks of runs, four notes, one take,
  four saved voicings, two ranked long-term goals and two routines beside the preset one,
  deterministically. It is a **separate flag** from `-seedScreenshots` so the App Store shoot keeps
  its ahistorical library, and both refuse to run twice — so the shoot needs `xcrun simctl erase` in
  front of it, or it photographs the last run.
- **A screen that ships without a seed documents its own empty state.** The long-term goals and the
  extra routines above were added for exactly that reason: ADR 0171 shipped the goal list and its
  marker, nothing wrote a `LongTermGoal`, and `reference/long-term-goals` would have come back as a
  clean photograph of *Nothing here yet* filed under a page describing a ranked list — green run,
  right screen, wrong figure. Check the seed when a marker names a populated state, and add to
  `PracticeHistorySeed+Authored` rather than working around it in a test.
- **Seed fixtures resolve by frozen id, never by display name — and a silent miss is the danger.**
  The routine seed asked for an exercise called `Scale Runs`, which is in `PracticePresets.allSpecs`
  and **not** in the six of `firstRunSlugs`, so the lookup returned nil, a `guard … else { continue }`
  dropped the block, and the shoot filed a routine reading `1 block` where three were intended. The
  run was green, the screen was right, and the store was wrong. Resolve on `presetSlug`, assert that
  what you name is what a fresh install actually holds, and note that the unit tests covering that
  seed **passed** throughout: they created the exercises themselves, by the names the seed asked
  for. A fixture that supplies its own preconditions cannot test a claim about the world.
- **Some figures need the opposite — a device with nothing on it.** `songs/empty-library` and
  `getting-started/first-run` specify a fresh install, and the shoot's whole premise is a seeded
  one: `ScreenshotSeed` writes six songs with loops attached, so the library is never empty on that
  device and the first-run questions never appear. This is what the **`bare` pass** is: an erased
  device launched with no seed flags, driven by `ManualBareShots`. It costs nothing extra, because a
  pass is already one erased device — the bare pass simply declines to seed the one it gets.
  `reference/loops-library` was listed here too and did not belong: a seeded device's *loops* library
  is a different screen from its song library, and it is shot in `base`.
- **The first-run questions are skipped under `-uiTesting`, not under `-seedScreenshots`.**
  `HomeView+ProfileMoment` returns early on `UITestRuntime.isActive`; its own comment says it
  *matches* the `-seedScreenshots` convention, which is easy to read as *reads that flag*. It does
  not. A launch carrying only the seed flags shows the intake over Home — verified, not inferred.
  That is useful rather than a problem: `getting-started/first-run` is shootable on the seeded
  device by launching without `-uiTesting`, and does not need a bare install.
- **`-uiTesting` changes what the app does, so every frame is shot under it.** It skips the first-run
  questions, disables animations (no capture landing mid-transition) and holds the undo toast open
  for 120s instead of 4, which is what makes `gestures/undo-toast` shootable by hand at all. Every
  driven figure was shot under it, so any hand-shot frame must be too. (It also used to unlock Red
  Moon Pro; there is nothing left to unlock, ADR 0237.)
- **Every figure is in Blood Moon.** A `-uiTesting` launch resets the moon theme (ADR 0311), so a test
  that picked one can't leave the next frame drawn in it, and Blood Moon is the default and the brand.
  That is also why a page never names a space's colour on its own: a player on another theme sees
  another one. Say *Practice's colour*, and give Blood Moon's in brackets if it helps.
- **Debug-only UI has to be hidden, not cropped.** The Settings hub carries one destination more than it ships,
  `Developer`, under `#if DEBUG` — present in every build a shoot can drive, and shipped to nobody.
  The first shoot photographed it into `reference/settings-hub`, whose own alt text lists only the
  ones that ship. `ScreenshotSeed.isShooting` now hides it, and `ManualSettingsShots` asserts it is gone;
  a figure is a claim about the shipping app, so the shoot has to be able to say *not this*.
- **Home's cards need slow swipes.** They sit in titled sections below the fold, and the shared
  `scrollIntoView` moves more than a card's height per swipe — a card can be carried past the
  viewport (and then reported missing), or pass `isHittable` and move before the tap is synthesised,
  which taps whatever slid into its place and photographs the wrong screen. `ManualShotCase.tapHomeCard`
  swipes slowly and re-reads hittability on each pass. Both failures were intermittent.

## Filing what comes back

`xcrun xcresulttool export attachments` writes every attachment under a **UUID** and puts the real
name in `manifest.json`, so a raw export cannot be audited — and auditing is the point, because a
missed tap produces a clean screenshot of the previous screen and the run still passes.

```sh
./scripts/file-shots.py shots/export shots/filed     # run for you by shoot-manual.sh
```

It renames each capture to its slug, reports how many of the manual's figures are still unshot, and warns when a
slug was shot twice (a retried test is not a clean run) or when a capture's slug is not a marker in
any page. **What counts as a figure comes from `shots.md`, not from the filename** — XCTest files
some of its own diagnostics under the same `name_retry_uuid` convention, and filtering on the shape
alone put a screen recording in with the figures.

## The check

```sh
./scripts/check-manual.py          # what CI and pre-push run
./scripts/check-manual.py --list   # each check and its current state
```

A check whose page does not exist yet reports **pending**, not failure — that is what let the
machinery land before the prose. What it cannot check is whether a page is *true*: only somebody
with the build open can say that, which is why every slice ends with a walk through the app.

**C13 is not a measure of how much of the shoot is done, and never was.** It counts `capture()`
calls in `PocketShootUITests/`, which is what the harness *intends* to shoot. A run that
fails part-way leaves the call in the source with no image on disk, and a hand shoot adds no calls
at all — so C13 read 33 while 21 images existed. Ask the images:

```sh
./scripts/shoot-progress.py            # shot / left, grouped by page
./scripts/shoot-progress.py --verify   # geometry, unexpected duplicates, truncated files
./scripts/shoot-progress.py --remaining
```

It shares this script's marker parse rather than re-reading the generated `shots.md`, for the
reason the rest of this file gives: a second parser for a fact that already has an owner gets it
wrong, and its first version did — 98 figures of 101, and 1 device figure of 4.

## Cutting the figures

A master is a whole device frame. A **figure** is what a page shows — often the same frame, but for
some of them a `crop:` rect out of one.

```sh
./scripts/build-figures.py             # → shots/figures/ + MANIFEST.json
./scripts/build-figures.py --out DIR
```

Output lands under `shots/`, which is **gitignored, and that is the point**: binaries get one home
and it is the rendering site's `public/redmoon/`, so this is a drop rather than a checked-in asset.
The manifest carries each figure's slug, role, alt, crop and page for the port to consume, and marks
every one `theme: dark` — the shoot forces dark appearance, so the light half of the `<picture>`
pairing D7 describes does not exist yet.

Three things it deliberately does not do. It never invents a master: a marker with no image on disk
is reported and skipped, because a placeholder is indistinguishable from a figure until somebody
looks. It never burns `call:` callouts into the raster — they are carried into the manifest for the
site to draw as SVG, so rewording one never costs a re-shoot. And it never resizes, because the role
carries the display width and the site owns that.

**It also reports a gap the shoot cannot see.** A role is a promise about size — a `glyph` is one
control inline in a sentence — and without a `crop:` the figure falls back to the whole master,
which is not a smaller version of the right picture but a different one. The driven harness files
masters and never measures rects, so a purely driven shoot leaves every `glyph`, `detail` and `band`
un-cropped. Thirteen were, when this script was first run; `terms/info-button` was a whole phone
screen where the sentence wanted an 84×94 ⓘ.

**Measure a rect by cutting it and looking at it.** `sips` given a rect that runs off the frame does
not fail and does not clamp — it returns an image of exactly the size asked for and pads the
overhang, so "is the output w×h" passes on a figure that is half padding, and passes loudest on the
rect that is most wrong. The script compares the rect to the master for that reason; your eyes are
still what confirm it is the right part of it.

## The coverage audit — run 2026-08-14, at the end of the reference wing

ADR 0165 calls this the manual's definition of done: every surface ticked against a heading, and
anything unticked either written or added to the parked list above with a reason.

| Surface | Where |
|---|---|
| Home, and the first run | `reference/home-and-library` · `getting-started` |
| Song library, its sort, filter, row menu, details and edit sheets | `reference/home-and-library` · `songs` |
| The waveform screen, band by band | `reference/song-player` · `looping` |
| Its sheets — loop edit, marker edit, bulk edit, automator, tempo, player settings, journal, takes | `reference/song-player` |
| Landscape | `reference/song-player` · `looping` |
| Practice hub | `reference/practice` |
| Today's session, goals, the review screen | `reference/practice` · `sessions` |
| Routines — building, playing, between blocks, the end | `reference/practice` · `routines` |
| Exercises, the ten creatable templates, the shape editors | `reference/practice` · `exercises` |
| Loops library, and the three ways to run a loop | `reference/practice` · `looping` |
| Metronome, its settings sheet, the band and the ramp | `reference/tools-and-journal` · `metronome` |
| Journal, Quick note, takes | `reference/tools-and-journal` · `journal-and-practice-log` |
| Practice log | `reference/tools-and-journal` · `journal-and-practice-log` |
| Toolkit ×4 | `reference/tools-and-journal` · `toolkit` |
| Settings ×9 | `reference/settings` |
| Every hold, swipe and pinch | `gestures` |
| Where you learned it — the section, the editor, what it refuses | `references` |
| The app's own practice vocabulary | `terms` |
| What leaves the device | `privacy` |

**Three things the audit found, all now written:**

1. **The library groups by every template the app has ever had, not the ten you can create.** A drill
   made under a withdrawn template still lists, opens and runs under its own heading. Noted in
   `reference/practice`.
2. **The player's settings sheet has no button.** It is reachable only by holding `Loop controls`,
   which is one of the nine hintless holds. Named in `reference/song-player`, `reference/settings`
   and `gestures`.
3. **Song details is reached by holding the title** in the player, and by the row menu in the
   library — two doors, one sheet. Both are now stated.

**Nothing is unticked.** The parked list above is unchanged by the audit: everything on it is still
absent from the build, and no page describes any of it.

What the audit cannot do is prove a page is *true* — only somebody with the build open can, which is
why every slice ended with a walk through the app. The last one drove 71 screens.
