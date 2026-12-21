# ADR 0384 — Built with the iOS 27 SDK

- **Status:** Proposed 2026-12-21. Slice 0 of ADR 0382, started on Tomisin's *"yes, start the SDK
  move"*, the day 0382's slice 1 merged. Built on `pocket-563-ios27-sdk`. The branch first moved CI to
  Xcode 27 as well. The first full run there took an hour longer, on *"a ci I already think is too
  long"*, so CI stays where it was: *"yes, put CI back on the old runner"* (D2). The branch merges only
  after 1.7 is cut (D6).
- **Date:** 2026-12-21
- **Relates to:** ADR 0382 (this is slice 0 of its D7), ADR 0105 (the iPad groundwork the iOS 27 SDK
  changes), ADR 0255 (CI's pinned simulator, its D4, which stands), ADR 0377 (a dispatched run on the
  branch's final tree spares `main` the suite)

## Context

**Apple's deadline.** The upload of 1.5 (12) on 2026-11-22 came back with a warning: *"Starting April
2027, iOS and iPadOS apps must be built with the iOS 27 SDK or later, included in Xcode 27 or later, in
order to be uploaded to App Store Connect or submitted for distribution."* Every upload since has had
it. After April a build made with Xcode 26 can't be uploaded at all.

**A new SDK changes the app without a line changing.** Rebuilding on the iOS 26 SDK is how the app got
Liquid Glass. Two such changes are already known for iOS 27:

- On iPadOS 27, an app built with the iOS 27 SDK can no longer opt out of resizable windows with
  `UIRequiresFullScreen` (TN3192). That is why ADR 0382 lays the app out by the window's size.
- On the iPhone Duo's inner display, an app built with the iOS 26 SDK draws iPhone-shaped. One built with
  the iOS 27 SDK fills most of it, in both size classes regular, and the display ignores supported
  orientations ([Preparing your app for iPhone Duo](https://developer.apple.com/documentation/technologyoverviews/preparing-your-app-for-iphone-duo);
  `docs/backlog.md`, *iPhone Duo, iPad and sync*). Red Moon is iPhone-only, so this reaches Duo owners
  with the first release built on the new SDK.

**ADR 0382 put this first.** Its slice 0 is the SDK move, *"so the iPad is judged on the SDK it will ship
with"*: on its own branch, and never inside a release cut. Slice 1 went first anyway and merged on
2026-12-21 (`efefbeb1`). Slices built after this one merges are built on the new SDK.

**The toolchain today.**

- **The Mac** builds and archives with Xcode 26.5. Xcode 27.3 (27C47) has sat beside it since
  2026-12-20, with the iOS 18.5, 26.5 and 27.3 simulator runtimes, all usable from Xcode 27.
- **CI** runs GitHub's `macos-15` image, which uses Xcode 16.4, and tests on an iPhone 16 Pro on
  iOS 18.5 (ADR 0255 D4). The gap between CI's Xcode 16 and the Mac's 26.5 produced a whole class of
  failures that passed locally and failed on CI: strict concurrency, type-checker time-outs, and
  `range(of:)` answering an empty needle differently. About twenty comments in the code record one.
- **iOS 18 on CI is deliberate.** It is older than anything run locally, and two bugs that passed on
  iOS 26 showed up only there: a `.sheet` on a List row lost its write, and a toolbar Menu was never
  hittable (`scripts/ci-simulator.sh`).

**GitHub's images, as read on 2026-12-21** (`actions/runner-images`):

- **`xcode-27`** (macOS 27.0.1, image 20261216):
  - Xcode 27.0, 27.1 (the default), 27.2, and 27.3, the Mac's build 27C47, listed there as a release
    candidate.
  - Simulator runtimes for iOS 27.0, 27.1 (the iPhone Duo only) and 27.2.
  - **None for 27.3, and none for iOS 18 or 26.**
- **`macos-26`** carries Xcode 26 only.
- **`macos-15`**: GitHub begins deprecating the macOS 15 images on 2 August 2027.

**The SDK doesn't force the deployment target up.** Xcode 27.3's iOS SDK deploys back to iOS 15.0, so the
app's iOS 17.0 can stay (D4).

## Decision

**D1. The Mac moves to Xcode 27.** Its builds, the pre-push hook and the release archives use Xcode 27 and
the iOS 27 SDK from the merge on. That is all Apple's deadline asks for: it applies to the build that is
uploaded, and releases are archived by hand on the Mac. The deployment target stays iOS 17.0, and the
Swift language mode stays 6.

**D2. CI stays where it was:** `macos-15`, Xcode 16.4, and the iPhone 16 Pro on iOS 18.5. `ci.yml` is
unchanged, and ADR 0255 D4 stands. This branch first moved both of its macOS jobs to GitHub's `xcode-27`
runner. Everything passed there, more slowly:

| | `macos-15`, iOS 18.5 | `xcode-27`, iOS 27.2 |
|---|---|---|
| The whole UI suite's job | 104–109 min (3 runs) | 165 min (1 run) |
| A pull request's checks | 14–21 min (4 runs) | 31 min (1 run) |
| One app launch in a UI test, median | 5.0–5.4 s | 12.9 s |

- **Where the hour goes.** The suite launches the app 150 times, so the launches alone add about 20
  minutes. The rest of each test took 1.2 to 1.5 times as long. macOS, Xcode and iOS changed together, so
  which of them is responsible isn't known.
- **What staying keeps.** The iOS 18.5 run, which is there on purpose (D4).
- **What staying costs.**
  - CI never builds with the SDK a release uses. The pre-push hook does, on every push that touches code.
  - The app has to keep compiling on Xcode 16.4. A call that needs a newer SDK goes behind
    `#if compiler(…)`, as three do today.
- **It isn't for good.** GitHub begins deprecating the macOS 15 images on 2 August 2027.

**D3. iOS 27 gets the UI suite before each release.** `.github/workflows/ui-ios27.yml` runs `PocketUI` on
the `xcode-27` runner, on the iPhone 17 on iOS 27.2. It only runs by hand:
`gh workflow run ui-ios27.yml --ref main`. `/ready-to-ship` asks for a passing run on the code being
released.

- **Xcode is pinned to 27.2** through `DEVELOPER_DIR`. The image's default (27.1 today) moves when the
  image is updated, and the SDK moves with it. 27.2 is the newest Xcode on the image whose simulator
  runtime is there too; one without fails with *"iOS NN.0 is not installed"*. A missing Xcode fails
  loudly at its first `xcrun`.
- **A workflow of its own, not a switch in `ci.yml`.** A pass here can't be taken for `main`'s suite,
  because `scripts/ui-suite-passed-on-tree.sh` reads only `ci.yml`'s runs and `scripts/main-ui-green.sh`
  looks for the job named `UI tests`. Starting one can't cancel a CI run either.
- **When CI has to leave `macos-15`,** these pins are the starting point, already proven.

**D4. iOS 17 and 18 stay supported, and stay tested as they were.** CI's iOS 18.5 run stands in for both
versions; nothing has ever tested on iOS 17. Moving CI would have lost that run, because the `xcode-27`
image has no iOS 18 runtime. It has earned its place: two UI bugs that passed on iOS 26 showed up only
there.

**Raising the minimum to iOS 26 is still an option, and isn't decided here.** Tomisin asked for it to be
weighed, after asking why iOS 18.5 mattered:

- **What it removes.** No release from before the redesign is left to test. The `#available` branches and
  workarounds kept for iOS 17 and 18 can go, and so can the Mac's 18.5 runtime (about 8 GB).
- **Who it costs.** People on iOS 17 and 18 keep the version they have but get no more updates, and new
  people on those phones can't get the app. The iPhone XS and XR can't go past iOS 18.
- **It moves CI too.** An app that needs iOS 26 can't run on an iOS 18.5 simulator. CI would have to go to
  `xcode-27`, at the cost above, or to `macos-26`, whose speed isn't measured.
- **Undoing it.** The target can be lowered again later, but code written for iOS 26 alone would need its
  guards back.
- **What decides it** is how many people are on iOS 17 and 18. App Store Connect's App Analytics, split by
  iOS version, should show that for the people who share analytics.

**D5. What the new compiler asked for.** Xcode 27.3 refused two things that Xcode 26.5 let through:

- **A file imports the frameworks it uses.** Ten views read `@Environment(\.modelContext)` with only
  `import SwiftUI`, relying on another file's import of SwiftData. The ramp's chrome held a Combine
  timer (`Timer.publish(…).autoconnect()`) without importing Combine. Xcode 27 warns on each.
- **A `@Query` argument no longer shares the property's name.** `HomeView` declared
  `@Query(HomeView.recentLoopRuns) var recentLoopRuns`. Xcode 27 resolves that argument in a circle
  (*"circular reference resolving attached macro 'Query'"*). The static descriptor is now
  `recentLoopRunsDescriptor`, as `anyRunDescriptor` already was.

**D6. When it merges.** It goes on its own pull request, after 1.7 is cut and archived on Xcode 26.5,
never inside a cut. Before it merges:

- the whole UI suite passes on the branch's final commit (`gh workflow run CI --ref`, ADR 0377);
- every screen has been looked at on iOS 27 (the shoot harness on the iOS 27.3 simulator, beside the
  26.5 shots), the iPhone Duo simulator's inner display included;
- the build has had a device pass on the iPhone and the iPad, both on iOS 27.2.1.

A green build doesn't prove a look.

**D7. Xcode 26.5 leaves the Mac** once the last release built with it is out and this has merged. It is
about 4.8 GB. The simulator runtimes are separate and stay.

## Verification so far

On the Mac, with Xcode 27.3, on 2026-12-21:

- **The strict build** (`SWIFT_STRICT_CONCURRENCY=complete`, as the hook runs it) succeeded with no
  errors, and with no warnings from our code. The one warning left is the App Intents step skipping:
  the app has no App Intents.
- **`PocketLogic`** ran 6,214 tests on the iPhone 17 on iOS 27.3, with no failures and no retries.
  CI's `assert-tests-ran.sh` and `report-test-retries.sh` both read Xcode 27's output correctly.
- **`PocketSmoke`** passed all 14 UI tests on the same simulator, each on its first attempt.
- **On iOS 18.5** (the iPhone 16 Pro), the *Start here* class passed. The first test of a fresh boot
  lost its tap once, then passed three times out of three.
- **`swiftlint --strict`** found nothing, and `check-manual.py` passed.

On GitHub's `xcode-27` runner, with Xcode 27.2 and iOS 27.2, on the same day. Every test passed on its
first attempt:

- **`PocketLogic`:** 6,214 tests, in two separate runs.
- **`PocketSmoke`:** 14 tests.
- **`PocketUI`, the whole suite:** 148 tests
  ([run 50769688031](https://github.com/Tomisin-09/pocket-ios/actions/runs/50769688031)).

Not yet verified:

- the branch on CI's own setup, Xcode 16.4, which its pull request's checks will show;
- `ui-ios27.yml` as a file of its own: GitHub only starts a workflow by hand once its file is on `main`.
  Its steps and pins are the ones that passed in the run above;
- every screen looked at on iOS 27 (D6);
- the devices.

## Consequences

- **The toolchain gap widens.** CI is on Xcode 16.4 and the Mac on 27.3. The hook narrows it, as before,
  and the `#if compiler` gates stay.
- **Uploads stop warning.** The first release after the merge is built with the iOS 27 SDK.
- **The iPhone Duo changes.** On its inner display, that release fills most of the screen instead of
  drawing iPhone-shaped. Screens keep ADR 0105's width cap until their own slice (ADR 0382 D7).
- **`testflight.yml` still selects Xcode 16.** It has been unusable since App Store Connect stopped
  taking Xcode 16 builds, and releases are archived by hand, so it is left alone here.
- **The docs follow.** AGENTS.md, the README, PROJECT.md and the comments in the hook and
  `report-test-retries.sh` name Xcode 27 as the Mac's. CI's description is what it was, plus the iOS 27
  run before a release.

## Alternatives

- **Stay on Xcode 26.5 until March.** The iPad would be built and judged on an SDK it won't ship with,
  and the move would meet the deadline with little room for review rounds.
- **Move CI too.** Built on this branch, measured, and taken back out (D2).
- **Test iOS 27 on the Mac before a release.** It needs no second workflow. But the 14 smoke tests took
  6 minutes there, so the whole suite would tie the Mac up for more than two hours, by estimate. While
  the repo is public, the runner costs nothing.
- **Raise the deployment target because the SDK needs it.** It doesn't, since 27.3 deploys back to
  iOS 15.0. Raising it for its own sake is weighed in D4.
