# ADR 0377 — `main` doesn't run the UI suite again on a tree a dispatched run already passed

- **Status:** Accepted — decided with Tomisin, 2026-12-17. Built on `pocket-553-count-the-new-part`.
- **Date:** 2026-12-17. D5 was added on 2026-12-26.
- **Amends:** ADR 0294 — D3's "`main` runs `UI tests`, the whole suite, once per merge" now holds
  only when no dispatched run (its D4) passed the suite on the same tree. When one did, the push
  names that run and reports green (D1–D3 here). The smoke, the required job, the check names and
  the release rule stand. · ADR 0053 — `PocketUI` gains a skip list: `PracticeRunUITests` (D4 here)
  and, since 2026-12-26, `OracleUITests` (D5). The other plans, `PocketUI`'s other contents and the
  target boundary stand.
- **Amends:** ADR 0211 — **D4**: the Oracle's UI test is kept, and the full run leaves it out (D5 here).
  **D6**: reopening the door puts it back. Its other decisions stand.
- **Relates to:** 0133 (`scope` is a `needs:` of the required check, so nothing added to it may fail)
  · 0146 (the retry allowance, unchanged) · 0255 (the release rule this keeps)
- **Schema:** none.

## Context

The whole UI suite has reached two hours. Main's run on 2026-12-16 (`07f4c286`, run 49915754369)
took 110 minutes: 2 to boot the simulator, about 12 to build and 93 for 131 tests. The suite was
64 tests when 0294 moved it to `main`. It is 131 now.

AGENTS.md asks for the suite on the branch before a change that reworks a screen merges
(`gh workflow run CI --ref <branch>`), and in practice most branches run it. Branch
protection makes a pull request catch up with `main` before it merges, so the squash merge puts on
`main` the tree the dispatched run just tested. The push then runs the same suite on the same tree
again. That is 0294's argument for the required job, and it holds for the suite too.

On 2026-12-16, `pocket-552-flake-fixes` was dispatched at 20:04. The run took 114 minutes. The
merge's push to `main` started the same suite on the same tree at 22:01, and the gate went green at
23:51. That was nearly four hours from a branch ready to merge to a release allowed, half of it spent
proving the same thing twice.

The lookup this ADR adds, run over main's 14 merges from 2026-12-13 to 2026-12-16, finds a green
dispatched run on the merge's exact tree for 10 of them. The other 4 were never dispatched and would
run the suite on `main` as before.

## Decision

**D1 — A push to `main` runs the whole suite only if no dispatched run passed it on the same
tree.** `scope` asks `scripts/ui-suite-passed-on-tree.sh` about the pushed commit's tree. When it
names a run, `UI tests` runs on Ubuntu, not macOS, writes that run's URL to its log and job summary,
and reports success. Otherwise every step runs as before. The job keeps its name and still reports
on every push, so `scripts/main-ui-green.sh` and the release rule are unchanged. Green on `main` now
means "this tree passed the whole suite", here or in the run the job names.

**D2 — What counts as proof.** A CI run that:
- was a manual dispatch,
- concluded `success`,
- has a job named `UI tests` whose `Build & UI test` step succeeded,
- and ran on a commit with this exact tree.

A push run never counts: it could itself be a skip, and a skip proven by a skip has no suite at its
root. A pull request's run never counts: its job is the smoke, named `UI smoke`. The step check rules
out a job that went green without running the suite. The tree, not the commit, is compared, because
the merge commit is new and its tree is not.

**D3 — Any doubt runs the suite.** The lookup runs only on a push. It cannot fail `scope`: the step
has `continue-on-error`, the script's failure empties its answer, and only an answer shaped like a
run's URL is passed on. A wrong "not tested" costs one run of the suite. A wrong "tested" would be a
gate that lies, so every uncertain case falls on the first side.

**D4 — `PocketUI` skips `PracticeRunUITests`.** It stays in `PocketSmoke`, so it still runs on every
pull request. In the full suite its path and its check run twice more:
- `PracticeSettingsSheetUITests` opens Alternate Picking's run screen from the Exercises library and
  asserts it appears (`openRunScreen`).
- `writeAJournalNote` (`UITestCase+JournalNotes.swift`), which `JournalThreadUITests` and
  `RowUndoUITests` call, does the same and waits for *Start training routine*.

It never starts a run, so it leaves nothing for a later class to lean on. It took 24 seconds on
2026-12-16.

**D5 — `PocketUI` skips `OracleUITests` too (Tomisin, 2026-12-26).** Nobody has been able to open the
Oracle since 0211 shut its door, so the full run was walking a screen no player can reach. That day it
turned `main` red: #574 had made *your phone* say *this device* in the Oracle's words as well, and the
test still looked for the old ones. Tomisin thought the test had gone already, with reason. On
2026-12-17 it and `PracticeRunUITests` were the two offered for skipping, the skipping was agreed, and
only the other one was taken out (D4).

- **The file stays.** `PocketAll` has no skip list, so `-testPlan PocketAll
  -only-testing:PocketUITests/OracleUITests` runs it by hand. With `PocketUI` that runs nothing and
  reports success.
- **What still runs on every pull request:** `PocketLaunchUITests.testTheOracleIsNotReachableWithoutItsDoor`,
  which is what keeps the door shut (0211 D5), and the Oracle's 100 unit tests, a fifth of a second
  together.
- **When the door reopens, the class comes off the skip list in the same change.**

Its reading log is cleared at every launch, so it leaves nothing for a later class to lean on either.

## Alternatives

- **Drop main's run and gate the release on branch runs.** A merge that was never dispatched (4 of
  the last 14) would reach a release with no whole-suite run anywhere. The release rule would have to
  follow each commit back to a branch.
- **Stop dispatching on branches and rely on main's run.** This saves the same run, but a reworked
  screen's break would again be found after the merge, which is what the dispatch exists to prevent.
- **Also accept a dispatch whose tree differs only in documentation.** That would cover a CHANGELOG
  touch-up after the dispatch. But `scope` would need the branch's commit, which a branch deleted on
  merge may no longer serve. Left until it is seen to matter. Today such a merge runs the suite.
- **Make the suite itself faster.** Those changes are separate and are not decided here: the
  one-second floor on every XCUITest wait, shortcuts past repeated navigation, and merging tests that
  share a setup. This ADR is about not running the suite twice.

## Consequences

- A merge whose branch was dispatched on its final, up-to-date commit gets a green gate a minute or
  two after the push instead of about two hours after it. On 2026-12-16 that would have been about
  22:03 instead of 23:51.
- **The order matters: merge `main` into the branch, then dispatch.** If `main` moves after the
  dispatch, the branch must catch up to merge, its tree changes, and `main` runs the suite as it does
  today.
- One run of the suite is what the gate means. A flake that would have shown only on the second run
  is no longer seen. The retry allowance is the same in both runs, and the dispatched run's own
  report step names its retries.
- Where a dispatch ran, each merge spends macOS minutes on the suite once instead of twice. The
  Ubuntu job takes seconds. That matters once the repository is private and minutes are paid for.
- The job name `UI tests` and the step name `Build & UI test` are now part of the proof. Renaming
  either makes every push run the suite. That fails safe, and `ci.yml` says so beside the step.
- The full suite is 130 tests. The smoke is unchanged at 13.
