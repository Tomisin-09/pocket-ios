# Pocket

A native iOS guitar-practice app. Pocket attaches practice data — loops, markers,
notes, routines — to the songs in your music library, keeping everything you've
worked on in one place.

> **Status:** Phase 1. The **waveform practice screen** is built — real audio engine,
> seamless click-free looping, pinch-to-zoom — loops/markers now **persist** (SwiftData),
> and you can **import audio files** into a **song library** to practice with their real
> waveform. The app opens on a **home hub** (greeting · resume card · metronome · your songs).
> The practice planner, AI, and backend come next. See `PROJECT.md` for the current
> state.

## How it works

- Practice data attaches to a stable `SongRef` identity, so it survives across
  launches and (later) syncs across devices via CloudKit.
- The waveform / speed / loop engine runs on **DRM-free local and iCloud files**.
  Apple Music streaming audio is DRM-protected and can't be tapped for waveform or
  time-stretch, so it is never a practice source. See
  `docs/decisions/0001-audio-source-local-first.md`.
- **v1 ships no Apple Music access at all** — no MusicKit, no `MPMediaLibrary`, and
  therefore no `NSAppleMusicUsageDescription`. Browse/metadata is the *most* that
  ADR 0001 would ever permit, not something that exists today; `SongRef.appleMusic`
  is a dormant model seam constructed only in tests. Build the browse path and the
  usage string goes back in the same commit.
- AI session suggestions (later) run through a backend proxy that holds the API
  key; the app never does. See `docs/decisions/0002-ai-proxy-backend.md`.
- **The Red Moon Oracle** — the weekly reading — is built through stage S1 of
  `docs/decisions/0187-red-moon-oracle.md`, and **S0 and S1 contain no network at all**.
  ⚠ **It is shipped but not reachable**: `docs/decisions/0211-a-door-that-waits-for-the-voice.md`
  closed its door on Home while the reading's register is unsettled. The code, the guards and
  the tests all stay; only the tile is hidden. The reading is written on the device by `LocalOracle`, which
  ADR 0092 §A2 requires as a deterministic fallback regardless; building it first means
  every safety mechanism (the tone guard, the pain and distress matchers, the whole
  request DTO and its seven privacy rules) is exercised by real material before a token
  is ever spent. A **Release build cannot make an Oracle call**: `POCKET_API_BASE_URL`
  is deliberately empty until S4, so there is no address to call.

## Getting set up

Requires Xcode 16+ and these tools (install via Homebrew / Mint):

```sh
brew install xcodegen swiftlint
# Fastlane (for signing + TestFlight):
brew install fastlane   # or: gem install fastlane
```

Generate the Xcode project and open it:

```sh
xcodegen generate
open Pocket.xcodeproj
```

### Run on a physical iPhone

Audio can't be heard in the Xcode `#Preview` canvas (it skips the engine), so
test sound on-device. With the iPhone plugged in, unlocked, and Developer Mode
on:

```sh
scripts/run-device.sh        # incremental build → install → launch
scripts/run-device.sh -n     # skip build; just install + launch the existing .app
scripts/run-device.sh -s     # build without the plan unlock; the app asks the real sandbox
```

A build from the script has Red Moon's plan unlocked, so Practice opens on your
phone without an App Store purchase. The unlock is Debug only and never reaches
TestFlight or the App Store (ADR 0256 D9). Use `-s` to see the wall and buy
from the sandbox instead.

First launch needs a one-time Trust: Settings → General → VPN & Device
Management → Developer App → Trust.

### Hearing recordings before they're built in

A Debug build has **Settings ▸ Developer ▸ Audition recordings** (ADR 0327): AirDrop
recordings to the phone, add them from Files, and hear them in time against the
metronome's click, with each file's start, level, length and pitch measured. To
rehearse it, or to check the measurements, make stand-ins whose right answers are
known:

```sh
scripts/make-audition-standins.py              # twelve files in build/audition-standins, and what each should read
scripts/cut-sounds.py                          # the band's 191 files from the CC0 libraries (ADR 0357); needs numpy
python3 -I scripts/encode-keys.py <cut folder>  # the 17 keys the app ships, as AAC in Pocket/Resources/Keys (ADR 0358)
python3 -I scripts/encode-drums.py <cut folder> # the grooves' 66 drum hits, lossless in Pocket/Resources/Drums (ADRs 0361, 0425)
python3 -I scripts/encode-guitar.py <cut folder> # the guitar's 29 notes, as AAC in Pocket/Resources/Guitar (ADRs 0362, 0381)
python3 -I scripts/grooves-from-midi.py ~/Documents/redmoon-sound-sources/grooves  # the producer's grooves, from MIDI to tables in Swift (ADR 0390)
python3 -I scripts/test_grooves_from_midi.py   # its tests; the pre-push hook and CI run them
```

The band's sounds are cut from CC0 sample libraries kept outside the repo (ADR 0357), and so are the
files the script writes; it refuses a folder inside the repo. Beside them it writes `provenance.json`,
the library and file each one was made from. The keys were the first of them to ship: `encode-keys.py`
encodes the cut's medium keys into the repo, checks each against the cut's provenance, and writes its
own `Pocket/Resources/Keys/keys-provenance.json` tracing every shipped file back to the library's.
The drums followed: `encode-drums.py` does the same for the hits the grooves play, as Apple Lossless,
checks that each decodes back to its cut file exactly, and writes
`Pocket/Resources/Drums/drums-provenance.json`. Then the guitar: `encode-guitar.py` encodes 13 of the
cut's guitar notes, medium and hard, and G5, B♭5 and C6 with the medium pick alone for a note played
above E5 (ADR 0381), as the keys are encoded, and writes `Pocket/Resources/Guitar/guitar-provenance.json`.
A note already shipped is kept when the cut file it came from is unchanged: `afconvert` stamps what it
writes, so encoding it again would change a binary and nothing it decodes to.

The producer's grooves come as MIDI files, which stay out of the repo too. `grooves-from-midi.py` reads them from
the folder it's given, with what each one is in `scripts/grooves.json`, which is the app's list of grooves in its order, with
the family, the feel and the tempo the Groove page shows (ADR 0430), and
writes `Pocket/Core/Audio/DrumGroove+Written.swift`. It writes nothing unless every file passes, and says what is wrong with one
by bar and beat. Don't edit what it writes: `--check`, which the pre-push hook and CI run, fails if it isn't what the
script would make.

### Working on sound

The drone was first heard on a Debug screen (ADR 0352) and now plays in the metronome
(ADR 0353), with the keys rendered the same way beside it (ADR 0358). What that taught about scheduling, rendering and measuring sound on a phone
is in [`docs/audio-gotchas.md`](docs/audio-gotchas.md): read it before touching audio.

### Refreshing the brand artwork

The designer ships one SVG lockup per appearance; the app needs three different
crops of it (full lockup, crescent-only mark, wordmark-only). Those are
generated, not hand-cropped — after a new logo revision:

```sh
scripts/derive-brand-svgs.py                     # the blood moon art → the asset catalog
scripts/derive-brand-svgs.py --app-icon          # …and re-render the 1024² App Icon + Now Playing art
scripts/derive-brand-svgs.py --out /tmp/preview  # preview crops, catalog untouched
```

Point `--source` at the revision's folder if it moves. The App Icon is the same
mark composited on an opaque near-black square and rasterised via QuickLook — it
has to stay PNG, because App Store icons must be opaque 1024² with no alpha
channel, which the script asserts before writing.

The App Store's iOS 27 header and search-result art is drawn from the *Red
Moon / PRACTICE STUDIO* lockup by `scripts/appstore-headers.swift`, at
Apple's sizes and inside Apple's safe areas. `docs/app-store-listing-copy.md`
has the command and the specs.

## Pre-push checks

See `AGENTS.md`. In short: `swiftlint` → `xcodebuild build` → `xcodebuild test`
→ update docs. CI enforces the same on every PR.

`xcodebuild test -scheme Pocket` runs the default **`PocketLogic`** test plan —
the ~498 unit tests, no coverage — for a fast local loop (~59s vs ~123s for the
full suite). **`PocketAll`** is both suites, for running everything locally. CI runs
`PocketLogic` in its required job and **`PocketUI`**, the UI tests alone, in a second
job beside it (`docs/decisions/0255`), on `main`; a pull request runs **`PocketSmoke`**, 14 of
those UI tests, in its place (`docs/decisions/0294`). **`PocketiPad`** is the iPad's UI tests, which a
pull request and each merge run on an iPad simulator (`docs/decisions/0382`, `0413`). A sixth plan, **`PocketShoot`**, holds the user
manual's screenshot classes; it is driven only by `scripts/shoot-manual.sh` and no
other plan reaches it. See `docs/decisions/0053`.

The split is a **boundary, not a list**: the shoot classes live in their own target,
`PocketShootUITests`, so `PocketAll` — which contains `PocketUITests` — has no route
to them and no plan needs a skip list for them. It was a skip list until 2026-08-28,
and that is a policy two files have to keep in step: Phase 5 grew one of them and CI
ran ten shoot classes on a device nothing had staged, surfacing as sixteen assertions
about missing rows rather than as anything pointing at a plan. `check-manual.py`'s
C14 guards the one way back — a `Manual*` class written into `PocketUITests`.

## Project layout

```
Pocket/
  App/         App entry, root scene
  Features/    Home · Library · Waveform · Metronome · Practice · Repertoire · Oracle (ADR 0187) · Quizzes, the app's Puzzles (ADR 0378)
  Core/        Audio (engine + pure tempo math) · Models · Services · Export and restore (ADRs 0181, 0188) · Storage · Diagnostics (MetricKit, ADR 0183) · Oracle (ADR 0187) · Theme (moon themes, ADR 0311/0312) · Quiz (the quizzes' engine, ADRs 0378, 0379)
  UI/          Shared components, design tokens
  Resources/   Info.plist, PrivacyInfo.xcprivacy, Assets.xcassets, Colors.xcassets (shared with the extension), the band's recordings (Keys/, Drums/)
  Widgets/         The Home Screen widgets and Control Center buttons: their own target, PocketWidgets (ADR 0396)
  ShareExtension/  Save to Red Moon, the share extension: its own target, PocketShare (ADR 0264 D8–D10)
Configuration/    Per-config .xcconfig (the backend base URL)
PocketTests/      Unit tests (pure logic)
PocketUITests/    XCUITest flows
PocketShootUITests/  The user manual's screenshot run — not tests (ADR 0165)
infrastructure/  The support form's server on AWS (ADR 0350), and notes for the parked Claude proxy
(branch `site`)  Red Moon's website, a Next.js app with no history in common with main (ADR 0306)
docs/          architecture.md, positioning.md (who we're up against and the line we take), messaging.md (how it is said, to whom), decisions/ (ADRs), manual/ (user manual), practice-techniques.md, research/ (3rd-party refs, git-ignored raw)
```

## CI/CD

- **On a PR:** three jobs side by side (`.github/workflows/ci.yml`, `docs/decisions/0255`,
  `docs/decisions/0294`, `docs/decisions/0382`). **`Lint · Build · Test`**, the one required check, runs the manual check,
  SwiftLint, the build and the unit tests (`PocketLogic`). **`UI smoke`** runs `PocketSmoke`, 13 UI
  tests, on a second runner and is *not* required. **`iPad smoke`** runs `PocketiPad`, the iPad's own
  UI tests, on an iPad Pro 11-inch and is not required either.
- **On `main`:** **`UI tests`** runs `PocketUI`, the whole UI suite, once per merge, and **`iPad smoke`** runs
  the iPad's (`docs/decisions/0413`). The required
  job does not run again, because a PR must be up to date to merge and its run already tested that
  tree. A UI break outside the smoke is therefore found after the merge, and the guard is on the
  release: **no release build until both of main's UI jobs are green** (`scripts/main-ui-green.sh`, run by
  `/ready-to-ship`). To run the whole suite on a branch first: `gh workflow run CI --ref <branch>`.
  When that run passed on the exact tree the merge puts on `main` (merge `main` into the branch
  first, then dispatch), `UI tests` on `main` names it and reports green instead of running the
  suite again (`scripts/ui-suite-passed-on-tree.sh`, `docs/decisions/0377`). `PocketUI` skips
  `PracticeRunUITests`, which the smoke runs and the suite proves twice more, and `OracleUITests`,
  whose screen nobody can open.
- **Everywhere:** both jobs test on a pinned simulator, iPhone 16 Pro on iOS 18.5
  (`scripts/ci-simulator.sh`), and each fails if its plan ran no tests (`scripts/assert-tests-ran.sh`).
  A documentation-only change (`**/*.md`, `docs/**`, `LICENSE`) skips lint, build and tests and finishes in
  ~20s on a Linux runner — the required check still reports, it just has nothing to do, and the
  UI job is skipped. The rule lives in `scripts/docs-only.sh` and is shared with the pre-push hook. See `docs/decisions/0133`;
  note in particular why the workflow must *not* grow a `paths-ignore` filter.
- **The manual check** (`docs/decisions/0165`): `scripts/check-manual.py` holds `docs/manual/` to
  what the app's compiled catalogs actually say. It is the one step with no `if:` on it — a
  docs-only change is exactly what it guards, and exactly what switches everything else off. Stdlib
  Python, no dependencies, so it runs on either runner; it sits inside `lint-build-test` rather than
  in `scope` or a job of its own, for the reason 0133 gives. Publishing the manual is
  `scripts/export-manual.py` into a checkout of the `site` branch (`docs/decisions/0217`, `0306`),
  which runs this check first and pushes nothing.
- **The archive check** (`docs/decisions/0391`): `scripts/check-archive.py` fails when a field added to
  anything the app decodes would stop an older backup, or a file someone sent, from opening. Stdlib Python,
  about a second, beside the manual's check and, like it, with no `if:`.
- **The website** has its own check on its own branch: `site`'s `.github/workflows/site.yml` runs
  on PRs into `site`, and nothing above runs there (`docs/decisions/0306`).
- **Flake control** (`docs/decisions/0146`): the UI tests wait on a readiness signal the app raises
  when first-launch seeding completes, not on a guess about how slow the runner is — every test
  launches through `UITestCase.launchApp()`, which carries the one generous wait. CI also boots and
  settles the simulator before the timed run and retries only failed tests
  (`-retry-tests-on-failure -test-iterations 2`). Because retrying hides flakes by design,
  `scripts/report-test-retries.sh` annotates the PR with every test that needed one — **a green run
  with retries in it is not a clean run.** The pre-push hook pre-boots too but deliberately does not
  retry.
- **Debugging a CI-only failure:** every run uploads a **`TestResults`** artifact (unit) and a
  **`UITestResults`** artifact (UI), each the `.xcresult` bundle plus the raw `xcodebuild` log, and
  they upload on red runs too, which are the ones worth downloading. Grab one from the run's summary page and open the bundle in Xcode for the
  failure's screenshots and attachments. Without it the only way to chase a test that passes locally
  and fails on the runner is a guess per ~11-minute round, which is how one UI test came to be
  deleted rather than fixed.
- **TestFlight:** Fastlane (`.github/workflows/testflight.yml`), run by hand (`workflow_dispatch`),
  never on merge, because it distributes to the external beta group. Release builds are archived by
  hand in Xcode's Organizer.
- **The support server** (`infrastructure/support/`, `docs/decisions/0350`) is the one backend that
  exists: a Lambda behind API Gateway, in London. `.github/workflows/support-server.yml` runs its tests
  and validates its Terraform when a PR touches it, and isn't a required check. Nothing on GitHub can
  reach AWS: changes go live by hand, from a signed-in Mac.