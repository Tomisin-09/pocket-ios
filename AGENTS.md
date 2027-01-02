# Working in this repo

Pocket is a **native iOS** app (Swift / SwiftUI, iOS 17+). This is not a web
project — there is no `npm`. The build is defined as code via XcodeGen
(`project.yml`); regenerate the Xcode project with `xcodegen generate` after
changing files or targets.

## Apple frameworks evolve — verify, don't assume

SwiftUI, SwiftData, MusicKit and AVFoundation change meaningfully between OS
versions, and APIs may differ from training data. **SwiftData especially has a
set of device-only footguns this project has already hit — read
`docs/swiftdata-gotchas.md` before touching a `@Model`, `#Predicate`, or
model-driven sheet.** Audio has its own: read `docs/audio-gotchas.md` before
scheduling, rendering or measuring sound. Before writing against an
Apple framework, check the current API (Xcode docs / developer.apple.com) and
heed deprecations. Pin the deployment target in `project.yml` and write to it.

**Audio source reality:** Apple Music streaming audio is DRM-protected and
cannot be tapped for raw PCM (waveform / time-stretch). The practice engine is
built on DRM-free **local / iCloud files**; Apple Music is browse/metadata only.
See `docs/decisions/0001-audio-source-local-first.md`. Do not reintroduce an
Apple-Music-as-waveform-source assumption without revisiting that ADR.

# Pre-push checklist

Run these before every commit that touches app code. Do not push until all pass.

> **Automated:** `./scripts/install-hooks.sh` installs a `pre-push` hook that
> mirrors CI (lint `--strict` + Swift-6 strict-concurrency build) so failures
> surface locally instead of as a follow-up "Fix CI" commit. Tiers via
> `POCKET_PREPUSH`: `fast` (default) · `full` (runs the `PocketAll` plan) ·
> `skip`. Bypass once with `git push --no-verify`. The steps below are the
> manual equivalent. Note CI runs an **older** toolchain (Xcode 16 / macOS-15)
> that is stricter than local Xcode 26.5 — the hook narrows but can't fully
> close that gap.
>
> **Docs-only changes are nearly free.** If a push touches only `**/*.md`,
> `docs/**` or `LICENSE`, the hook and CI skip lint/build/test (~20s instead of
> ~7min). One rule, `scripts/docs-only.sh`, serves both — change it there or not
> at all. Anything else, including `.github/workflows/**` and `*.xctestplan`,
> runs the full set. **Never add `paths-ignore` to `ci.yml`**: the required check
> would stop reporting and every docs PR would become unmergeable (ADR 0133).
>
> **One check runs regardless: `scripts/check-manual.py`** (ADR 0165), in the
> hook *above* the tier logic and in CI *inside* `lint-build-test` with no `if:`.
> It holds `docs/manual/` to what the app actually says, so the state that turns
> everything else off — a docs-only push — is the state it exists for. It is
> stdlib Python over markdown and takes a fraction of a second. Do not move it
> into `scope`, and do not give it a job of its own; see 0165 D8 for why both
> break the required check.
>
> **`scripts/check-archive.py` runs beside it, always** (ADR 0391). It fails when a
> field added to anything the app decodes would stop an older backup opening: make
> the field Optional, or give the list its own overload (`ArchiveCoding.swift`).
> Never add a key to a shipped type's line in its `FIRST_VERSION`: that turns the
> alarm off. A new type gets a new line.
>
> **The UI tests run in their own job, and it is not required** (ADR 0255). The
> required check, `Lint · Build · Test`, runs the unit tests (`PocketLogic`). On
> a PR a second job, `UI smoke`, runs `PocketSmoke` beside it: 14 UI tests, not
> the suite (ADR 0294). If a PR's smoke has gone red, read why before merging.
> A third job, `iPad smoke`, runs `PocketiPad` on an iPad simulator (ADR 0382),
> and is not required either: read its red the same way. It runs on `main` too
> (ADR 0413).
> The whole suite (`PocketUI`) runs as `UI tests` on the push to `main`, once
> per merge, and the required job does not run there. So a UI break outside the
> smoke shows up after the merge: when a change reworks a screen, run the suite
> on the branch first with `gh workflow run CI --ref <branch>`. **Dispatch on the
> branch's final commit, after merging `main` into it:** a push to `main` whose
> exact tree a dispatched run already passed doesn't run the suite again. It
> names that run and goes green in a minute or two (ADR 0377). The guard is on
> the release: **no release build until main's two UI jobs, `UI tests` and
> `iPad smoke`, are green.** `scripts/main-ui-green.sh` checks both, and
> `/ready-to-ship` runs that script.

1. **Lint** — `swiftlint`. Fix all errors. Suppress only with
   `// swiftlint:disable:next <rule>` on the exact line, never file-wide.
   Nine of the rules are this project's own invariants rather than style
   (`.swiftlint.yml` → `custom_rules`). **User-facing copy says Red Moon, never
   Pocket**, and it exists because the thing it catches already shipped —
   `Pocket` is the target and bundle id, not a name the app goes by. A path or
   bundle-id literal that legitimately contains it takes a line-scoped
   suppression. **A save's error is never thrown away** (ADR 0318): no
   `try? ….save()`; call `context.saveOrLog()`, and where the player has just
   asked for something to be kept, read its result and show `saveFailedAlert`.
   **What owns an audio engine is never a `@State`** (ADR 0388): hold it with
   `@MadeOnce`, and add a new type that makes one to the rule's list.
   **Copy never calls the device a phone** (ADR 0413): the app is on iPads too,
   so say *this device*, or leave the device out.
   **In a sheet, a scroll never presses a button** (ADR 0432, two rules, one for
   each half of the cure): an up-and-down `ScrollView` has
   `.scrollsPastItsButtons()`, and its buttons an in-sheet style
   (`.plainInSheet`, or `.borderlessInSheet` for one with no style). Lint sees
   files named for a sheet; a page pushed inside one from any other file is
   yours to remember.
   **Words take a colour that reads** (ADR 0440, two rules): `active`, `confirm`,
   `danger` and `marker` are for fills, and words and symbols take their `…Text`
   twins. A delete button on a page has `.deleteWords()` on its label. A filled
   button is `.filled`, or `.filledInSheet` where it scrolls in a sheet: iOS's
   `.borderedProminent` writes in white.
   **Words grow with the text size** (ADR 0440): `.futura` or `.pocketMono`, never
   `.system(size: 12)`, which stays 12. Letters in a picture take a line-scoped
   suppression that says which picture.
   (ADR 0239 removed another, that analytics events take no free `String`.)
2. **Build** — `xcodebuild build -scheme Pocket -destination 'generic/platform=iOS Simulator'`.
   Fix all errors and warnings. This catches breakage in files with no test
   coverage — do not skip it.
3. **Tests** — `xcodebuild test -scheme Pocket -destination 'platform=iOS Simulator,name=iPhone 17'`.
   (Use `-testPlan PocketAll` to include `PocketUITests`, or `-testPlan PocketUI`
   for those alone, as CI's `UI tests` job does on `main`. `-testPlan PocketSmoke`
   is the 14 a PR runs. `-testPlan PocketiPad` is the iPad's, for an iPad
   simulator: on an iPhone its tests skip themselves.)
   When adding or changing a feature, update the relevant test. When adding a
   new module with non-trivial logic, add a test under `PocketTests/`. Pure,
   UI-free logic (tempo math, slider mapping, automator stepping, planner
   weighting, identity) MUST be unit-tested — that's the logic that breaks
   silently otherwise.
4. **Docs** — after any significant change, review the table below and update
   every affected file. Do not skip this step.

   | File | Update when… |
   |---|---|
   | `CHANGELOG.md` | Any user-visible change — add an entry to `[Unreleased]` |
   | `PROJECT.md` | New/changed screen, data model, service, entitlement, env/config, or architecture decision |
   | `docs/architecture.md` | New/changed module, audio pipeline stage, persistence/sync change, or third-party service |
   | `docs/decisions/` | Any decision that closes off an alternative (new ADR, numbered) |
   | `docs/decisions/` (the **target**) | An ADR supersedes or amends another — see the backlink rule below |
   | `docs/design-brief.md` | Changes to the design system/tokens, screen inventory, or the design working protocol |
   | `docs/manual/` | A screen gains or loses a control, a control is renamed, a navigation path changes, or what's free vs Pro moves |
   | `README.md` | Changes to project structure, build/CI, or the "How it works" summary |

   **ADRs are a graph — write the back edge in the same commit.** When a new ADR
   supersedes, amends, or changes the status of an older one, **edit the older
   file too, in that same change**: a line in its header saying what was
   superseded, by which ADR and which decision, and what still stands. Saying it
   only in the new ADR's Consequences does not do it — that sentence describes
   an edit, it does not perform one. This already went wrong once: ADR 0187
   recorded that 0092 *"moves from Proposed to Accepted"* and superseded parts of
   0002, 0144 and 0112, and none of the four files mentioned 0187 at all, so
   0144 went on stating a price that had been replaced. A reader lands on the
   old ADR, not the new one, which is exactly when the pointer has to be there.

   **Declare it in a header field**, not only in prose: `- **Supersedes:** … ADR
   NNNN …` or `- **Amends:** … ADR NNNN …` (26 ADRs already do). `check-manual.py`
   **C16** reads those fields and fails if the named ADR does not refer back —
   prose alone is invisible to it, which is the deal: the field is what buys you
   the check. There is no allowlist: the 31 edges missing when C16 landed were
   all repaired in pocket-336, and the list that grandfathered them is gone.
   Two traps: **every** `ADR NNNN` inside those fields is read as a claim, back
   notes (`Amended by`) included, so cite an aside without the `ADR` prefix; and
   a relation that is not an amendment ("leaves X unchanged", "relates to") goes
   in its own field, not under `Amends`.

   **What counts as significant:** new screen, new model/service, schema or
   persistence change, removed behaviour, new entitlement or permission string,
   new build config / env var, infrastructure change. Pure refactors that don't
   change observable behaviour need only `CHANGELOG.md`.

# Conventions

- **Branches:** `pocket-0XX-short-title` (zero-padded, incrementing). Create the
  branch before editing; don't work on `main`.
- **Permissions:** never add an `Info.plist` usage string or entitlement the app
  doesn't actually exercise — over-broad permissions cause rejection.
- **Secrets:** no API keys in the client, ever. The Claude API key lives only in
  the backend proxy (see `infrastructure/`). The app talks to a base URL chosen
  by build configuration (Debug → local/dev proxy, Release → prod).
- **Pure logic stays pure:** keep tempo/identity/planner logic free of SwiftUI
  and AVFoundation imports so it stays unit-testable.
- **The website is on the `site` branch, not here** (ADR 0306). It shares no
  history with `main` and has its own `AGENTS.md`, check and CI. Work on it in a
  checkout of `site` (`git worktree add ~/Documents/pocket-site site`), branch
  from `site`, PR into `site`; merging there publishes. When an app change alters
  what the site claims (privacy, permissions, prices, names), the site PR is owed
  separately.

# Commit / PR

- Don't push or open PRs unless asked. If on `main`, branch first.
- After push/PR, wait for CI to be confirmed green before merging; don't poll in
  a loop.