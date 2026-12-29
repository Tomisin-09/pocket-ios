# ADR 0413 — The iPad is in 1.7

- **Status:** Accepted 2026-12-25. Tomisin: *"i'd want ipad in the 1.7 release, i don't think the work needed to get it ready should
  hold us back, especially since we're still waiting for the grooves"*. That is the go 0382's D9 asks for. Built on
  `pocket-615-ipad-in-1-7`. **D8 lists what's owed before the release build.** D7 and the calls under *Still Tomisin's* were
  recommendations until they answered, on 2026-12-29: D7 is done, and they kept the calls.
- **Date:** 2026-12-25. D10 was added on 2026-12-26, the day it merged (#574).
- **Amends:** ADR 0382 — **D7** and **D9**: the iPad is on in every configuration, for the app and for both extensions, and D9's list
  is taken up here. **D8**: `iPad smoke` runs on `main` too. Its status goes from *Proposed* to *Accepted*. D1 to D6 stand.
- **Amends:** ADR 0105 — the universal flip it deferred is made. The app is no longer iPhone-only.
- **Amends:** ADR 0255 — **D3**: the release rule reads two jobs, `UI tests` and `iPad smoke`.
- **Amends:** ADR 0294 — **D3**: a push to `main` runs `iPad smoke` as well as the suite.
- **Amends:** ADR 0396 — **D6**: the smallest widget isn't an iPhone SE's (D5 here).
- **Relates to:** 0386 (the song's tab beside the player), 0390 (the grooves 1.7 waits for), 0405 to 0407 (the widgets since),
  0188 (the restore a second device starts from), 0384 (the iOS 27 SDK, after 1.7's cut)
- **Schema:** none.

## Context

ADR 0382 laid the app out for the iPad and kept it to Debug builds, because the switch can't be undone: once a version is on sale
for the iPad, Apple refuses an update that drops it. All its slices merged by 2026-12-23. What was left was the switch and what
has to be true when it's thrown.

Three things have changed since D9's list was written. The app has a second extension, the widgets. It says things to the player
that name the device a phone. And practice links, widgets and the puzzles have screens the slices never saw.

## Decision

**D1. The App Store's build is for iPhone and iPad.** `TARGETED_DEVICE_FAMILY` is `"1,2"` in every configuration, for the app, the
share extension and the widgets. An extension left at the iPhone's isn't there on an iPad at all, so `IPadSupportTests` reads the
built app and both extensions, and `/ready-to-ship` reads the archive. Until 1.7 is on sale this can still be taken back.

**D2. The release rule reads the iPad's tests.** `iPad smoke` runs on each push to `main` as well as on pull requests, and
`scripts/main-ui-green.sh` passes only when it and `UI tests` are both green there. An iPhone pass never counts for the iPad. A
dispatched run leaves it out, because the branch's pull request runs it. It gains `IPadWidgetUITests`: the Metronome's widget opens
its place beside the sidebar, where a phone has a cover over Home, and leaving by another row stops the click.

**D3. What the app says is true on both.** Seven sentences called the device a phone: two alerts, a help answer, two footers in
Settings and two lines in the band's settings. They say *this device*, or leave the device out. A lint rule,
`phone_in_user_copy`, fails on the next one. The help answer about having both is the one string that names them.

**D4. Two devices are two studios, and the app says so.** What 0382's D6 decided is now in Help & FAQs (*Can I use Red Moon on my
iPhone and my iPad?*) and in the manual: nothing syncs, a copy carries everything over but the songs' audio, and the plan covers
both. Sync is still not decided.

**D5. The widgets hold at the smallest sizes there are.** 0396 D6 took an iPhone SE's for the smallest, 148 points high. Two are 141: an
iPad mini's, 305.5 across for the medium, and a small iPhone's with Display Zoom on, 292 across
([Apple's sizes](https://developer.apple.com/design/human-interface-guidelines/widgets)). `WidgetFacesTests` draws every face at the
tighter of the two, at the standard text size and the largest, and fails if a word is cut. It found four that were. On a small iPhone
with larger text, the Metronome read *2…* for 288 and the tuner's strings in *Half step down* were dots. On the smallest, a puzzle's
*It's a major 2nd* and a long routine's name lost their ends. All four may shrink further now, and nothing moves on a phone at the
standard text size. The two sizes offered stay small and medium. Extra large, which only the iPad has, isn't offered.

**D6. The App Store's iPad pictures are 13-inch, on their side.** One set at 2752 × 2064 is all App Store Connect asks for: it
scales it down for every other iPad. On its side is how the app shows what it does with the room. They're shot at the cut, with
the iPhone's.

**D7. Not on Macs or Vision Pro.** Apple offers an iPhone or iPad app on both
[unless](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/manage-availability-of-iphone-and-ipad-apps-on-apple-vision-pro)
its availability in App Store Connect says otherwise. That was so for the iPhone app as well. Red Moon has been tried on neither,
and 1.7 is the first version on sale, so an app that misbehaves there would be reviewed for it. *My recommendation, for Tomisin:
nobody else can set it.* **They turned both off on 2026-12-29.** Either can be switched on later without an update.

**D8. Before the release build, in this order:**

1. **On an iPad, by hand** (Tomisin's 11-inch): sound out of its speakers and with headphones, a take, the click from a widget and
   from Control Center, a practice link, and the keyboard over a note. **Done by Tomisin, 2026-12-29, all working**, and with them:
   the band, turning it as a loop plays, another app beside it, the widgets in each size, and saving a lesson from Safari.
2. **The plan on both**: bought on one device with a sandbox account, and there on the other, first by itself and then by
   *Restore purchases*.
3. **Main's two UI jobs green** (D2).
4. **The pictures** (D6). App Store Connect was set for D7 on 2026-12-29.
5. **The website says iPad on the day 1.7 is on sale**, not before: it describes only the app in the App Store.

**D9. A round of puzzles stands in the readable column.** 0382's D4 gave Puzzles 0105's cap, and slice 6 put it on the list and the
pages around it. The round itself was missed, and took the whole window. On an 11-inch on its side, the five frets of *Name the note*
were each nearly six times as wide as the strings are apart, where 0382 keeps an exercise's to about 3.3. Now the question, its
answer, the bar over them and the round's end are 700 pt wide at most, and those frets are just over three. All thirteen frets are
about 52 pt each there, which a finger has room for. A phone is as it was, and one on its side in *Full screen* keeps all its width.

**D10. A sheet that takes a page sets no height of its own.** Seven of the nine sheets that 0382's D4 makes pages also asked for the
full height (`.presentationDetents([.large])`), which is what a sheet has anyway. Opened over a small sheet with a choice of heights,
as *Edit loop* is, a sheet that asks comes up as small as the one under it: 580 × 640 on an 11-inch held upright, where a page is
834 × 1,133. So *Active listening*, *Improvise* and *Name the notes* were pages from an exercise or from the song's tab, and small from
a loop, which is the usual way in. The line is gone from all seven. On an iPhone 17 a sheet measures the same with it and without it,
upright and on its side. `IPadSheetUITests` goes in through *Edit loop* now.

## Still Tomisin's

0382 left five calls marked as mine. None of them holds the build, and each is built one way already. **Tomisin kept all five, and D9's
column, on 2026-12-29.**

| Call | As built | Recommendation |
|---|---|---|
| Leaving the Metronome by the sidebar (D3) | The click stops and the minutes are logged | Keep it. A click that played on would need a way to stop it on every other screen |
| The band's tiles (D4) | *Click*, where the canvas drew *Ramp* | Keep it. The ramp's settings are open beside it |
| *Start ramp* (D4) | At the top of the ramp's settings | Keep it. At the foot it's below the fold on an 11-inch |
| Which sheets take a page (D4) | The ones you choose, build or practise in | Keep it |
| A 13-inch iPad upright | Two columns | Keep it: the loops stay in sight beside the song |

## Alternatives considered

- **The iPhone first, the iPad in the update after.** It was my suggestion, to give that update a headline of its own. 1.7 waits for
  the grooves anyway, so holding the iPad back would gain nothing, and the first version on sale would run in a phone-shaped box on
  every iPad.
- **Ask the device what it is, and say *iPhone* or *iPad*.** Every sentence would have two forms, and the manual quotes the app word
  for word. *This device* is what the app already says.
- **Make `iPad smoke` a required check.** It would hold every pull request to a second runner's flakes, which 0255 moved the UI
  tests out of the required job to avoid. The release rule holds the one thing that matters.

## Consequences

- The build that goes to TestFlight from `main` is an iPad app from the merge on.
- App Store Connect won't take 1.7 without at least one 13-inch iPad picture, and App Review will open it on an iPad.
- Each merge runs one more macOS job.
- A person with both devices will ask for sync. The answer in the app is D4's.

**Not decided here:** sync, more than one window, and extra large widgets. Whether a 13-inch iPad upright should have one column
(0382's open question) was, on 2026-12-29: it keeps two.
