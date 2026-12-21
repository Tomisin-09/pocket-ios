# ADR 0384 — Built with the iOS 27 SDK

- **Status:** Proposed 2026-12-21. Slice 0 of ADR 0382, started on Tomisin's *"yes, start the SDK
  move"*, the day 0382's slice 1 merged. Built on `pocket-563-ios27-sdk`. D4 is Tomisin's call and still
  open. It has included raising the minimum to iOS 26 since Tomisin asked why iOS 18.5 mattered and then
  said *"yes, add the iOS 26 option"*. The branch merges only after 1.7 is cut (D6).
- **Date:** 2026-12-21
- **Amends:** ADR 0255 — **D4**: CI's pinned simulator moves from the iPhone 16 Pro on iOS 18.5 to the
  iPhone 17 on iOS 27.2, and the Xcode that builds for it is pinned too (D2, D3). The pin by name and
  version, the loud failure when the image drops it, and the settle before the run all stand.
- **Relates to:** ADR 0382 (this is slice 0 of its D7), ADR 0105 (the iPad groundwork the iOS 27 SDK
  changes), ADR 0377 (a dispatched run on the branch's final tree spares `main` the suite)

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
2026-12-21 (`efefbeb1`); every slice after it is now built on the new SDK.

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
app's iOS 17.0 can stay. Whether it should is D4.

## Decision

**D1. Xcode 27 everywhere.** The Mac's builds, the pre-push hook, CI and the release archives all use
Xcode 27 and the iOS 27 SDK from the merge on. The deployment target stays iOS 17.0 unless D4 settles
on (d), and the Swift language mode stays 6.

**D2. CI runs on GitHub's `xcode-27` runner, with Xcode pinned to 27.2.** `ci.yml` pins Xcode by setting
`DEVELOPER_DIR` to its path:

- **27.2** is the newest Xcode on the image whose simulator runtime is there too. An Xcode without its
  runtime fails with *"iOS NN.0 is not installed"*, which is why `ci.yml` used to take the default.
- **A pin, not the default**, because the image's default (27.1 today) moves when the image is updated,
  and the SDK moves with it. ADR 0255 pinned the simulator against exactly that kind of drift.
- **The Mac stays on 27.3**, one point ahead. When the image carries a 27.3 runtime, the pin moves to
  match.
- **A missing Xcode fails loudly** at its first `xcrun`.

**D3. CI's simulator is the iPhone 17 on iOS 27.2** (amends ADR 0255 D4). The iPhone 17 is the model the
Mac tests on, and 27.2 is the newest runtime the image has.

**D4. iOS 17 and 18: where they're tested, or whether they're still supported. Open, Tomisin's call.**

- **The versions.** The app supports iOS 17 and up. iOS 18 is the last release before iOS 26's
  redesign, and the iPhone XS and XR can't go past it.
- **What CI covered.** CI's iOS 18.5 run stood in for both versions; nothing has ever tested on
  iOS 17.
- **What changes.** The `xcode-27` image has no iOS 18 runtime, so CI loses that run unless something
  replaces it.

The options:

- **(a) Let it go.** It's the cheapest option, but a bug that shows only on iOS 17 or 18 reaches the
  people on those versions.
- **(b) Download iOS 18.5 on the runner, for the UI job only.** This keeps today's split: the UI tests run
  on the old OS on CI and on the new one locally, while the required job stays on 27.2. Each UI run pays
  for the download, and how long that takes is unmeasured until a run on the branch.
- **(c) Keep it on the Mac.** Before each release, run the smoke tests on the Mac's iOS 18.5 simulator
  with Xcode 27, as a step of `/ready-to-ship`. That needs the 18.5 runtime kept on the Mac (about 8 GB)
  and the time at each release.
- **(d) Stop supporting iOS 17 and 18: raise the deployment target to iOS 26.**
  - **What it removes.** No release from before the redesign is left to test. The `#available`
    branches and workarounds kept for iOS 17 and 18 can go, and so can the Mac's 18.5 runtime (about
    8 GB).
  - **What it leaves.** iOS 26 isn't on the `xcode-27` image either, but it shares iOS 27's design.
    Both caught bugs came from the old design.
  - **Who it costs.** People on iOS 17 and 18 keep the version they have but get no more updates, and
    new people on those phones can't get the app.
  - **Undoing it.** The target can be lowered again later, but code written for iOS 26 alone would need
    its guards back.

Both (b) and (c) still work. On 2026-12-21, Xcode 27.3 built the app and ran its UI tests on the
Mac's iOS 18.5 simulator.

The answer turns on how many people are on iOS 17 and 18. App Store Connect's App Analytics, split by
iOS version, should show that for the people who share analytics.

- **If it's a sliver,** the recommendation is (d), in this move.
- **If it's a real share,** it's (b) if a run shows the download costs a few minutes, and otherwise (c).
  Both caught bugs were UI bugs.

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

- the whole UI suite passes on the branch (`gh workflow run CI --ref`, ADR 0377);
- every screen has been looked at on iOS 27 (the shoot harness on the iOS 27.3 simulator, beside the
  26.5 shots), the iPhone Duo simulator's inner display included;
- the build has had a device pass on the iPhone and the iPad, both on iOS 27.2.1.

A green build doesn't prove a look.

**D7. Xcode 26.5 leaves the Mac** once the last release built with it is out and this has merged. It is
about 4.8 GB. The simulator runtimes are separate and stay until D4 says otherwise.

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
- **`swiftlint --strict`** found nothing, and `check-manual.py` passed. Removing the back edge from 0255
  made C16 fail, so the check really reads it.

Not yet verified:

- CI on the `xcode-27` runner, which needs a push;
- the whole UI suite;
- every screen looked at on iOS 27 (D6);
- the devices.

## Consequences

- **The toolchain gap closes.** CI and the Mac run the same major Xcode, one point release apart, so the
  hook's build is nearly CI's. The comments that cite CI's Xcode 16 stay as history. The `#if compiler`
  gates written for it can go in a follow-up.
- **Uploads stop warning.** The first release after the merge is built with the iOS 27 SDK.
- **The iPhone Duo changes.** On its inner display, that release fills most of the screen instead of
  drawing iPhone-shaped. Screens keep ADR 0105's width cap until their own slice (ADR 0382 D7).
- **`testflight.yml` still selects Xcode 16.** It has been unusable since App Store Connect stopped
  taking Xcode 16 builds, and releases are archived by hand, so it is left alone here.
- **The docs follow.** AGENTS.md, the README, PROJECT.md and the comments in the hook and CI's scripts now
  name Xcode 27.

## Alternatives

- **Stay on Xcode 26.5 until March.** The iPad would be built and judged on an SDK it won't ship with,
  and the move would meet the deadline with little room for review rounds.
- **CI on the image's default Xcode.** It moves without a line changing here.
- **CI on Xcode 27.3 now, to match the Mac.** The image has no 27.3 runtime to test on.
- **Raise the deployment target because the SDK needs it.** It doesn't, since 27.3 deploys back to
  iOS 15.0. Raising it for its own sake is D4 (d).
