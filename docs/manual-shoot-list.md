# The manual shoot list

What is left to photograph for `docs/manual/`, and how the rest is taken.

**This file used to be a hand-shooting sheet — nine sessions, 68 figures, a table per screen. It is
not that any more.** The shoot is driven: `scripts/shoot-manual.sh` erases a simulator, drives the
app through each documented state with XCUITest, and files each capture under its slug. What remains
by hand is the tuner, which needs a real phone.

The `<!-- shot: -->` markers in the pages stay the source of truth, `docs/manual/shots.md` stays the
generated index, and **`./scripts/shoot-progress.py` is the live count** — it reads the images on
disk, so it is the one number that cannot go stale. Prefer it to any figure written here.

---

## Shooting it

```sh
./scripts/shoot-manual.sh                                  # every pass, ~1 hour on a quiet machine
POCKET_SHOOT_PASS=player ./scripts/shoot-manual.sh         # one area, while writing it
POCKET_SHOOT_PASS="routines sessions" ./scripts/shoot-manual.sh
```

**One simulator, nothing else running.** On the 8-core, 8 GB Mac this began on, a second simulator beside the shoot
drove the load average past 100: taps were lost, accessibility queries timed out, and five passes
took two hours. Alone, all eleven took 57 minutes (2026-10-03).

**Two on the M1 Air with 16 GB** that replaced it (2026-12-30): run the set in two halves, each on a simulator and in a
folder of its own, with `POCKET_SHOOT_BUILT=1` so neither builds under the other (the script's header has the two
commands). **Not three.** On 2026-12-31 a third took the load past 900, and one simulator never finished starting.

**Quicker still: shoot on copies of a simulator that has settled.** An erased one spends its first four to six minutes
on migrations and downloads of Apple's (nine on a 13-inch iPad), and every pass erases. Settle one once with
`POCKET_SHOOT_SETTLE=1`, then pass `POCKET_SHOOT_COPY=1`: each pass starts from a copy of it, ready in about twenty
seconds, and deletes the copy after.

### At large text

```sh
POCKET_SHOOT_TEXT_SIZES="accessibility-extra-large accessibility-extra-extra-extra-large" ./scripts/shoot-manual.sh
```

Every picture in the set, and with it the same screen at each size named, from the top of the page to the bottom, into
`large-text/` in the run's folder. `journal-timeline@235-2.png` is the second page at 235%, and the `.json` beside it says what's
on it and where: that's what shows a button under a bar, or a line wider than the screen. The sizes are `simctl`'s names. With
`POCKET_SHOOT_APPLES_AUDIT=1` the first size has Apple's own audit as well (`.apple.json`).

**The text only grows once a screen is open**, and shrinks again before the test goes on, so a tap is never looking for a row six
screens down. The sweep in September was walked at the largest size and filed nothing. The pages are filed even when a pass
fails, because a screen that can't be reached is no reason to lose the rest. A run like this is partial, whatever it
drove: nothing in it is for the manual.

**A pass is one erased device**, staged, driven, and filed. The shoot is several of them in order
rather than one long run, because most of the manual's second half *writes to the store*: a finished
run logs practice history, a saved goal changes the planner, a seventh drill changes a library every
other figure shows with six. Both seeds refuse to run twice, so within a single device those writes
are **retroactive** — they land in the store the read-only figures were photographed from, in an
order XCTest chooses and nothing here controls.

| Pass | Classes | What it owns |
|---|---|---|
| `base` | `ManualShotsUITests` · `ManualSettingsShots` · `ManualToolkitShots` · `ManualMetronomeShots` · `ManualReferenceShots` · `ManualPracticeShots` | the read-only set |
| `library` | `ManualLibraryShots` | library, sort, filter, song details/edit |
| `player` | `ManualPlayerShots` · `ManualLoopSheetShots` | the song player, upright and on its side, its sheets and its Snags panel, all on Binta (its real waveform, markers, two loops, three snags) |
| `exercises` | `ManualExerciseShots` | drills, runs, the freeform block |
| `routines` | `ManualRoutineShots` | the editor and a play-through |
| `sessions` | `ManualSessionShots` | the planner and goal authoring |
| `broken` | `ManualMissingAudioShots` | a song whose file is gone |
| `bare` | `ManualBareShots` | an unseeded device |
| `map` | `ManualSongMapShots` | Slow Bend laid out for the song map (`-seedSongMap`): the map and its tab, the saved piece, Name the notes, Watch it on the neck, the Journal's Pieces |
| `tabs` | `ManualTabShots` | a tab written in My tabs, then read |
| `send` | `ManualSendShots` | a song and a routine sent and received (the routine is added, so its song can go) |
| `extras` | `ManualPuzzleShots` · `ManualExtraShots` | the puzzles, the References library and a source, *Then and now*, and the Metronome with its chords playing |

Passes settle cross-area ordering by construction — the exercises library is shot on a device where
the `sessions` pass has never saved a goal. What a pass still owes is ordering *inside* itself: a figure whose
state has to be built belongs in **one test** that shoots the before and the after in sequence, never
across two tests whose relative order is XCTest's to pick.

### Two operational rules, both learned the hard way

**Run every pass in one invocation, not one pass per invocation.** `POCKET_SHOOT_PASS` takes a list.
A shell loop calling the script once per pass used to have each successful pass clear `filed-partial/`
before filing its own images — seven passes ran and two images survived. A partial run now starts in
keep mode and never clears, so both shapes are safe, but one invocation is still faster and files in
one coherent set.

**Read the script's exit code, not a later command's.** `./scripts/shoot-manual.sh > log; echo $?;
tail log` reports *tail's* status. A failing shoot has twice been read as a green one that way.

A failing pass no longer aborts the rest — the names are collected and reported together at the end,
and the shoot still exits non-zero.

**After a reshoot, the site holds the only copy of the current figures that's sure to last.** `shots/`
is gitignored, so its masters and `shots/figures/` exist only in the checkout that shot them. The
2026-10-03 reshoot ran in a worktree; when that worktree was removed, the 106 published figures
survived only as the `site` branch's `public/redmoon/manual/*.png`, and the main checkout's `shots/figures/`
was a September set. `export-manual.py --figures` publishes whatever `shots/figures/` holds, so a partial
republish from there would have put September images back over current ones. Before a partial
republish, restore the live set first:

```sh
mv shots/figures shots/figures-old && mkdir shots/figures
cd SITE && for f in $(git ls-tree --name-only origin/site public/redmoon/manual/ | grep '\.png$'); do
  git show "origin/site:$f" > "POCKET/shots/figures/${f:t}"; done
```

They're already 640px wide, so the export copies them byte for byte. Then build the re-shot figures into
a scratch folder (`build-figures.py --out`), because building into `shots/figures/` rebuilds every
figure from whatever `filed/` holds, and copy across only the slugs that were shot.

**Keep a copy of the originals before the checkout goes.** 1.7's are in `~/Documents/Red Moon Screenshots 2/manual-2026-12-31/`,
beside the App Store's sets: `masters/` as they were taken, `figures/` as they were built.

---

## What still needs a hand

### `songs/import-progress` — cut, not outstanding

The "Importing N of M…" overlay over the library **is no longer a figure**; its marker was removed
from `docs/manual/songs.md`. The prose it sat under already says a progress indicator appears, which
is the whole of what the picture would have added. It is written up here because the three walls it
ran into are properties of the app, not of that one shot, and the next overlay figure will meet them
again:

- **The picker cannot see the staged audio.** `Pocket/Resources/Info.plist` carries neither
  `UIFileSharingEnabled` nor `LSSupportsOpeningDocumentsInPlace`, so the app's `Documents/SeedAudio/`
  is invisible to the document picker.
- **An erased simulator has nothing else to pick.** There is no `File Provider Storage` app-group
  container until the Files app has run, so *On My iPhone* is empty.
- **The overlay barely exists.** `SongImportModel.progress` is non-nil only for the duration of the
  decode loop, which on seed-sized files is well under a second.

Getting past the first two means either adding a file-sharing key the app does not otherwise
exercise — which `AGENTS.md` rules out — or writing into an Apple-owned container whose layout is not
ours. Past that, the shot is still a race. **A launch argument that faked the overlay would fabricate
the very state the figure exists to evidence**, so that is not on the table either.

Were it ever wanted back: put two or three audio files somewhere the Files picker can reach on a
device or a simulator that has used Files, open **Song library ▸ Import a song**, select more than
one, and catch the overlay. Larger files hold it on screen longer.

### On a real phone — 1 photograph, 2 markers, marked DEVICE

| Photograph | Serves | Why hardware |
|---|---|---|
| The tuner, listening | `toolkit/tuner` + `reference/tuner` | Needs a microphone hearing a real string |

The player in landscape was the other one until 2026-12-31, on the belief that the simulator couldn't
draw it. It can: `app.screenshot()` of a turned phone cuts off most of the screen, and a picture of the
whole display doesn't. The `player` pass takes it now.

There were three more — the paywall, the trial countdown row and Settings ▸ Red Moon Pro, each an
entitlement no launch argument could fake. They went with the paywall (ADR 0237), and so did the
three-stage order this section used to need, because stage 1 had to run before stage 2 gave the
install Pro.

#### The phone has to be an iPhone 16 Pro

Its screen is **1206×2622**, which is the master geometry every `crop:` rect in the manual is
measured against, and it is why that geometry was chosen: it is also the iPhone 17 simulator's. A
15 Pro or a Plus produces a frame that passes every check except the geometry one, and invalidates
every crop taken against it. `shoot-progress.py --verify` is what catches it — run it before you put
the phone down, not after.

#### Taking it

Toolkit ▸ Tuner, in the dark appearance, with the phone's text at its default size. Allow the
microphone, play a string and let it ring. The frame wants the disc naming the note, the cents needle,
the flat/sharp end labels, the string circles and the reference-pitch caption. Taking a screenshot while
holding a guitar is the actual difficulty: turn on **Settings ▸ Accessibility ▸ Touch ▸ Back Tap ▸
Double Tap ▸ Screenshot** and knock the back of the phone instead of reaching for two buttons.

It shows nothing of your own library, so any install will do.

#### Then normalise, or the seam shows

A phone's status bar carries the time it happened to be, a battery level, a silent-mode bell and —
on the tuner — the orange microphone dot. Every driven figure carries a faked 09:41 with clean
indicators. Side by side in one manual they do not read as one set, and a reader notices the seam
long before they could say what it was.

```sh
./scripts/normalise-shot.swift shots/filed-partial/reference-metronome.png \
    ~/Downloads/IMG_1234.PNG ~/Desktop/manual-shots/toolkit-tuner.png
```

The donor is any driven capture; only its top band is used. Both images are 1206×2622, which is what
makes the band line up — it is the same band. The default height covers the Dynamic Island, where a
live-microphone pill sits.

This is retouching, and it is worth being clear about what it removes: the mic dot on a tuner shot
is *truthful*, the tuner really is listening. What erasing it asserts is that these figures show the
app, not the phone it happened to run on.

#### Filing, and the check that closes it

AirDrop each screenshot to the Mac, normalise it, and save it as `~/Desktop/manual-shots/<slug>.png`
with `/` written as `-` — `toolkit/tuner` becomes `toolkit-tuner.png`. The tuner photograph is filed
**twice**, once as `toolkit-tuner.png` and once as `reference-tuner.png`; the declaration above is
what stops `--verify` reading the second copy as a missed tap.

```sh
./scripts/shoot-progress.py --verify      # geometry, duplicates, truncation, and the count
./scripts/check-manual.py                 # the markers still agree with the app and the harness
```

`--verify` going quiet on all five is the end of Phase 5.

---

## Nothing is parked on a decision

Neither figure that once was is still parked. `songs/missing-audio` is the `broken` pass — it was
parked on the belief that a broken song shows up in every library figure, which the source does not
bear out; the pass deletes one staged file after seeding, and its own device means nothing else sees
it. `exercises/freeform-run` went the other way: its marker was cut, so the `exercises` pass no
longer authors a freeform drill inside the run, and the six-drill library every other figure shows
stays six for a simpler reason than it used to.

## One photograph, two markers

Eight markers are served by a frame taken for another marker. Four are crops of it; four are the
same screen wanted twice, once by the spine and once by the reference wing. Each is listed here
because `shoot-progress.py --verify` reads this list: two figures with identical bytes is the
signature of a missed tap, and the only way to keep that check honest is to name the pairs that are
meant to be identical rather than loosen the check.

- `exercises/staircase` — a band *same frame as `exercises/run-setup`*, `crop: 0,1355,1206,410`
- `journal/quick-note-button` — a glyph *same frame as `exercises/run-live`* since ADR 0221 D7 (the pencil left the stopped screen); `crop: 856,188,120,120`, measured on `run-setup`, still frames it there (checked 2026-09-25)
- `journal/record-arm` — a glyph *same frame as `exercises/run-setup`*, `crop: 967,2306,160,160`
- `songs/library-row` — the "Feels" row, *same frame as `reference/library`*, `crop: 0,1140,1206,330`
- `reference/quick-note` — *same frame as `journal/quick-note`*; one sheet, wanted by both halves
- `journal/take-moments` — *same frame as `journal/take-detail`*; the strip, its pins, the note and
  the Moments list all fit above the fold, so scrolling to Moments photographs the screen already taken
- `reference/tuner` — *same frame as `toolkit/tuner`*; one tuner listening to one string. The
  reference marker asks for less than the spine's does — *microphone allowed* against *microphone
  allowed, a string sounding* — and a frame with a string sounding satisfies both

The four crops were measured against the master and **cut and checked by eye before the `crop:` field
was written**. A rect asserted from a coordinate guess is the one kind of error the geometry check
cannot catch — every frame is 1206×2622 whether the numbers point at the right part of it or not.

## Do not re-shoot what is already filed

A filed image came off a specific device in a specific state. Re-taking one by hand puts a different
library in it, and the difference will not be visible in the frame.

**`./scripts/shoot-progress.py` counts files** — run it rather than trusting a number written here.
`--verify` additionally checks geometry, duplicates and truncated files.

Two things worth knowing when a count looks wrong:

- **A `capture(…, alsoServing:)` frame owes one file per marker, not one per frame.** Ten figures
  went unfiled for months because the image was attached once under the primary slug with the shared
  names recorded only in an *"also serves:"* line inside the `.context`. C13 counts the `capture()`
  call, which covered all of them, and nothing counted files. `file-shots.py` now copies them.
- **A green pass over a class that has since grown files nothing new.** A log reading
  `Executed 3 tests, with 0 failures` against a five-test class is not a failure and not a skip — the
  run simply predates the tests. Re-run the pass.
