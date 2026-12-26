# 0053 — Split test plans: fast logic-only local, full CI

- **Status:** Accepted
- **Date:** 2026-07-01
- **Amended by:** ADR 0255 (2026-10-17) — CI no longer runs `PocketAll`. The required job runs
  `PocketLogic`, and a second, non-required job runs a fourth plan, `PocketUI` (the UI tests alone).
  `PocketAll` stays as the local "run everything" plan. The plans, the target boundary and the
  rejection of parallel testing stand.
- **Amended by:** ADR 0294 (2026-11-11) — a fifth plan, `PocketSmoke`: the `PocketUITests` target
  narrowed by `selectedTests`, which a pull request runs in place of `PocketUI`. `PocketUI` runs on
  pushes to `main`.
- **Amended by:** ADR 0377 (2026-12-17) — `PocketUI` skips `PracticeRunUITests`, which stays in
  `PocketSmoke`: the full suite proves its path twice more. Since 2026-12-26 it skips `OracleUITests`
  too, whose screen nobody can open. The other plans and the target boundary stand.
- **Amended by:** ADR 0382 (2026-12-21) — a sixth plan, `PocketiPad`: the iPad's own UI tests, which a
  pull request runs on an iPad simulator. They are in `PocketUITests` and skip themselves on an iPhone.

## Context

The suite is ~498 unit tests (`PocketTests`) plus 2 UI tests (`PocketUITests`),
all hosted in the app and run through the simulator. The pre-push checklist
(AGENTS.md step 3) ran the whole thing — unit + UI + code coverage — on every push,
which is the slow part of the inner loop. Two cheap, config-only levers were agreed
before touching any test code: (1) split into a fast local plan and a full CI plan,
and (2) turn on parallel execution. Both were tried; the second was **measured and
rejected** (see below). Extracting the pure logic into an SPM package (macOS tests,
no simulator) remains the fallback for a real speedup, but it's a refactor and is
deferred.

## Decision

- **Two `.xctestplan`s wired through `project.yml`** (XcodeGen `schemes.Pocket.test.testPlans`,
  so the scheme stays generated, not hand-edited):
  - **`PocketLogic.xctestplan`** — `PocketTests` only, `codeCoverage: false`. Marked
    `defaultPlan`, so a bare `xcodebuild test -scheme Pocket` (the pre-push command)
    runs it. Fast inner loop.
  - **`PocketAll.xctestplan`** — `PocketTests` + `PocketUITests`, `codeCoverage: true`.
    CI selects it explicitly with `-testPlan PocketAll`, so both suites and coverage
    still gate merges. *(Amended by 0255: CI now runs `PocketLogic` in the required job and
    `PocketUI` in a job beside it, and only the first gates a merge.)* It carries **no skip list**: the shoot is a separate target — see
    the amendment below.
  - **`PocketShoot.xctestplan`** *(added 2026-08-16, ADR 0165 Phase 5)* — the four
    `Manual*` classes and nothing else, `codeCoverage: false`. They are not tests: they
    photograph an erased device that `scripts/shoot-manual.sh` has staged with seed
    audio, a dark appearance and a faked 09:41 status bar, so on CI's ordinary
    simulator they are ~7 minutes of flake producing attachments nobody collects.

    **Why a third plan rather than `-skip-testing:` flags or a skip list alone.** Flags
    would have to be repeated in `ci.yml` and `pre-push.sh` and would drift. And a skip
    list alone is not enough to keep the shoot working, because **`-only-testing:` does
    not override a plan's `skippedTests`**: measured on 2026-08-16, `-only-testing:` a
    skipped class runs `Executed 0 tests` and **exits 0**. Selecting the shoot's classes
    out of `PocketAll` would therefore have turned the shoot into a silent green that
    produced no images at all. `shoot-manual.sh` additionally asserts that every class it
    asked for reported at least one test case, because that exit code cannot be trusted
    to notice.

    **Amended 2026-08-28 — the shoot classes moved to their own target,
    `PocketShootUITests`.** The skip list was a *policy*: the same names in two files,
    both of which had to grow. Phase 5 took the shoot from four classes to fifteen and
    grew only `PocketShoot`, so CI ran ten of them on a device nothing had staged. It did
    not report a plan problem — a shoot class on an unstaged device walks a first-run app
    and fails on the *state*, so it surfaced as sixteen assertions about rows that were
    not there, and the seed made it worse: `ScreenshotSeed` inserts Slow Bend but imports
    nothing under `xcodebuild test` (the seed audio is staged over `simctl`), so the
    library was one song rather than none and the figures needing no song went green
    beside the ones that failed.

    A target is a *boundary*. `PocketAll` contains `PocketUITests` and therefore has no
    route to the shoot at all — both plans now name targets and carry no `skippedTests`
    or `selectedTests` between them. `check-manual.py`'s C14 guards the one way back: a
    `Manual*` class written into `PocketUITests` by mistake. It also makes finishing this
    work a one-directory deletion rather than an audit.

    `UITestCase.swift` and `UITestHooks.swift` are compiled into both UI-test targets
    rather than shared through a dependency, because a UI-test bundle cannot import
    another; `UITestHooks` was already duplicated into the app for the same reason.
- **The default/fast plan drops the 2 UI tests and coverage gathering** — UI tests
  each cold-launch the app (~13s + ~12s) and coverage instrumentation adds ~40s;
  neither earns its cost on every local push, and CI still enforces both.
- **No parallel test execution.** It was benchmarked and did not pay off (data below),
  so neither plan marks targets `parallelizable` and CI does not pass
  `-parallel-testing-enabled`.

The logic-vs-integration line is drawn at the **target** boundary (unit vs UI), not
by hand-curating individual `PocketTests` classes: the ~16 unit-test files that touch
SwiftData use in-memory containers and are fast, and curating classes would be a
fragile list every new test file has to be added to.

## Why not parallel execution

Benchmarked test-phase-only (build excluded, warm) on an iPhone 17 Pro simulator:

| Config | Time | Result |
|---|---|---|
| Full suite (unit + UI + coverage), serial — the old default | 123s | ✓ |
| Logic-only, **serial** | **59s** | ✓ |
| Logic-only, parallel (cloned sims) | 66s | ✓ |
| Full suite, parallel (`-parallel-testing-enabled YES`) | 314s | ✗ UI runner failed to launch |

Two findings: (1) the 498 unit tests are individually tiny (mostly <0.01s), so
simulator-clone spawn overhead **exceeds** any parallel gain — serial was actually
faster. (2) Forcing parallelism on the UI target makes the XCUITest runner fail to
launch on a clone (`FBSOpenApplicationServiceErrorDomain`), turning the full run red
*and* slow. The ~2× win is entirely from the split (dropping UI + coverage locally),
not from parallelism — so parallelism was dropped.

## Consequences

- Local pre-push: ~123s → ~59s, no test code changed.
- CI is unchanged in what it enforces (full suite + coverage), just selected via a
  named plan.
- New unit tests are picked up automatically (target-level membership). A new *UI*
  test only runs in CI unless a developer selects `PocketAll` locally.
- If the local ~59s still isn't fast enough, the next step is the deferred SPM logic
  package (macOS `swift test`, no simulator) — the only lever left, since parallelism
  is exhausted.
