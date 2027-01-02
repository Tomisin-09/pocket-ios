# ADR 0382 — The iPad: laid out by the window's size, built behind Debug

- **Status:** **Accepted 2026-12-25**, when Tomisin put the iPad in 1.7 (ADR 0413). Proposed 2026-12-20. Tomisin raised the iPad on 12-20. After the mockup canvas (eight iPad
  boards, landscape first) the verdict was *"okay, I'm convinced."* Three calls followed the same day.
  Sync waits, and the backup is the way to a second device (D6): *"I think a restore is good enough at
  this point. i'm okay with restore bringing no song audio"*. The scope proposed in chat stands: *"That's
  fine"*. The song's tab beside the player is *"a cool feature, but not a priority"* (D4). Drafted on
  `pocket-561-ipad-adr`. Slice 1 (foundations) is built on `pocket-562-ipad-foundations`. Slice 2 (the
  sidebar) is built on `pocket-566-ipad-sidebar`, which rewrote D3 on 2026-12-21: the sidebar stands
  beside Home's stack and no root is swapped. Tomisin settled two of its questions the same day (D3).
  Slice 3 (the song player) is built on `pocket-568-ipad-player`, from slice 2's branch, on 2026-12-22.
  It set the numbers D4 left to it. The same day, on the iPad, Tomisin moved the player's transport up,
  with markers and snags under it (built on `pocket-569-ipad-transport-up`), and decided how the song's tab
  sits beside the player, for a slice of its own (both D4). Slice 4 (a running exercise and the routine
  player) is built on `pocket-571-ipad-run-screens`, from main, the same day. It set the step chart's
  numbers (D4). That evening Tomisin accepted three boards for a run on its side in two panes, built on
  `pocket-572-run-two-panes` (D4), and tried it on the iPad the same night: *"Awesome, I'm happy with
  this!"* Tomisin then handed over the slices that were left, for the night: *"I give you full permissions to
  test, open pr's and merge where necessary"*. The song's tab beside the player is built on
  `pocket-573-song-tab-beside-player`, on 2026-12-23, with an ADR of its own (0386). Slice 5's Metronome is
  built on `pocket-574-ipad-metronome`, the same day. Three things in it are my calls, for Tomisin to confirm or
  overturn: leaving the Metronome ends its session (D3), a *Click* tile stands where the canvas drew a *Ramp*
  one, and *Start ramp* is at the top of the ramp's settings (both D4). Its Journal is built on
  `pocket-575-ipad-journal`, and slice 6 (the lists and forms) on `pocket-576-ipad-readable-pages`, the same day.
  Slice 7 (sheets) is built on `pocket-577-ipad-sheets`, the same day. Which sheets take a page is my call, for
  Tomisin to confirm or overturn (D4).
- **Date:** 2026-12-20
- **Amended by:** ADR 0386 (2026-12-23) — **D4**: the song's tab beside the player is built, and the column it
  shares with the loops has its rule.
- **Amended by:** ADR 0438 (2027-01-01) — **D4**: short of height the song player's waveform gives way to 96 pt, and not
  140, and markers and snags are under the transport from 670 pt of the player's height, and not 640. A player
  under 595 pt tall has the rail, whatever its window. Every full-screen iPad is as it was.
- **Amended by:** ADR 0413 (2026-12-25) — **D9**: Tomisin's go. The iPad is on in every configuration, for the app and both
  extensions, so what **D7** says about Release no longer holds. **D8**: `iPad smoke` runs on `main` too, and the release rule
  reads it. **D4**: a round of puzzles takes the readable column too. The calls marked *my call* below are listed there with a
  recommendation. The rest stands.
- **Amends:** ADR 0105 — **§2**: the flip can no longer opt out of multitasking. For an app built with
  the iOS 27 SDK, `UIRequiresFullScreen` no longer stops the window being resized. So the iPad build
  takes any window size and all four orientations (D1, D5). The root sidebar that **§4** listed as a
  candidate becomes the plan (D3). **§5** deferred sheet sizing and the root split, and both are now
  slices (D7). §1, §3 and the readable-width cap stand.
- **Amends:** ADR 0042 — on the iPad only. The window turns with the device there, so the orientation
  gate allows all four orientations on an iPad. The practice screen chooses its landscape layout from
  the window's size, not from `verticalSizeClass` (D2, D5). On the iPhone the policy stands, and so
  does 0226's lease.
- **Amends:** ADR 0053 — a sixth plan, `PocketiPad`: the iPad's own UI tests, from the `PocketUITests`
  target (D8). The other plans and the target boundary stand.
- **Amends:** ADR 0371 — in two panes only (D4). Paused, the staircase stands beside the drill, not under the
  tempo (D1, D5), and the step marks stay under it (D7). The tempo is larger than the metronome's 76 pt there
  (D5). In one column, and on the iPhone, all of it stands.
- **Amends:** ADR 0071 — in two panes only (D4). A list of the routine's blocks stands beside the one playing,
  in place of the progress strip, and a tap on a block goes there.
- **Amends:** ADR 0142 and ADR 0221 — in two panes only (D4). A run of its own always shows a field to write a
  note, so its bar has no pencil while it runs either (0142's J1, 0221's D7).
- **Amends:** ADR 0363 — from D2's Wide column only (D4). The metronome has one screen, stopped and playing
  alike, with the chord card up whenever Chords is on (0363's D1 and D3) and the band's tiles in place of its
  row of switches (0363's D5).
- **Amends:** ADR 0353 — from D2's Wide column only (D4). The ramp's settings stand open on the screen, so it has
  no tile and no sheet, and the click has a tile (0353's D3 and D4).
- **Amends:** ADR 0176 — at D2's Sidebar width only (D4). The Practice log also stands beside the Journal's
  timeline there. Its screen, and its door on Home (0208), stand.
- **Relates to:** ADR 0090, the root `.sheet(item:)`, which the sidebar keeps (D3). ADR 0181 and
  ADR 0188, the backup and its restore (D6). ADR 0255 and ADR 0294, the UI jobs that run beside the
  required check (D8). `docs/directions-2026-09.md` §2 and §3, option B and the iPad.
  `docs/backlog.md`, *iPhone Duo, iPad and sync*.

## Context

ADR 0105 (2026-07-22) kept Red Moon on the iPhone only, with `TARGETED_DEVICE_FAMILY: "1"`. It added
a readable-width cap ahead of time. It planned the flip to iPad as three steps: change the flag, set
`UIRequiresFullScreen = YES`, add iPad screenshots. `docs/directions-2026-09.md` chose a root sidebar
for the iPad (option B) and ranked the iPad in Tier 4, *not now*. Three things have changed since.

1. **The full-screen opt-out is gone.** Apple's TN3192 says `UIRequiresFullScreen` has been deprecated
   since iPadOS 26. From iPadOS 27 it no longer stops the window being resized, for an app built with
   the iOS 27 SDK. Every upload must be built with that SDK from April 2027. So an iPad Red Moon runs
   in a window the person can resize: beside another app, in Slide Over, or in a window of its own.
   Validation 90474, which 0105 avoided, requires all four orientations for that. Apple also says an
   orientation lock *"is not guaranteed"* to be honoured on iPad.
2. **The iPhone Duo's inner display needs the same work.** It is regular in both size classes and
   ignores the orientations an app supports (backlog, *iPhone Duo, iPad and sync*). Built with the
   iOS 27 SDK, the iPhone app fills most of it. So layouts that follow the window's size serve both
   devices, and the Duo needs no change to the device family.
3. **The mockup.** A [canvas](https://claude.ai/artifact/BPZkTyN5HysDbsTwZJhZkx) of eight boards at
   the 11-inch iPad's 1194 × 834 pt: Home, the Library, the song player in landscape and in portrait,
   Practice, a running exercise, the Journal and the Metronome. It is the reference for D3 and D4.
   A second [canvas](https://claude.ai/artifact/BaiWuCfY8RhHRPjYNU3anD), drawn from the code on
   `main` rather than from screenshots, has 29 boards: every sidebar destination, the main sheets,
   and Home at four window sizes. Its boards are marked as taken from the code or as proposals.

What the code uses today (checked 2026-12-20):

- **Size class:** one read outside previews. `WaveformPracticeView.isLandscape` tests
  `verticalSizeClass == .compact`, which an iPad never reports.
- **Orientation:** the orientation gate (0042, with 0226's lease). Its one caller is the practice
  screen.
- **Navigation:** no `NavigationSplitView`.
- **Width:** 29 `readableWidth()` call sites.
- **Sheets:** 157 `.sheet` and `.fullScreenCover` call sites, 41 `presentationDetents` and no
  `presentationSizing`.

One fact makes the order matter. Developers report that once an app ships with iPad support, App Store
Connect refuses an update that supports fewer devices. Turning the iPad on can't be undone.

## Decision

### D1 — The iPad build takes any window size, one window at a time

There is no `UIRequiresFullScreen`. On iPad the app supports all four orientations, through
`UISupportedInterfaceOrientations~ipad`, which the iPhone never reads. It supports every window size
iPadOS offers.

Only one Red Moon window can be open at a time. The app has one audio engine, one owner of Now Playing
(ADR 0303), one root sheet and one router for deep links. Two windows would mean two players sharing
all of them. The slice that turns the iPad on (slice 1) checks on the device that a second window
can't be opened. It sets `UIApplicationSupportsMultipleScenes` to NO in the Info.plist rather than
relying on a default. Allowing more than one window is not decided here.

**The window's own buttons** (found in slice 2, 2026-12-21). In a window, iPadOS 26 draws its close,
minimise and full-screen buttons in the window's leading corner. A navigation bar moves its items out of
their way by itself; a bar the app draws itself doesn't. Two of ours are drawn: the sidebar's header,
and the song player's, which hides the navigation bar. In a real window on the iOS 26.5 simulator the
song's Back sat under those buttons, and a tap on it opened them instead.
Both bars now keep clear of them (`clearOfWindowControls()`, iOS 26's `containerCornerOffset`). Checked in
a window resized to 1099, 375, 587 and 1087 pt with a song playing: it played on, and Back closed it. In
a maximized window, in full screen and on the phone, the bars sit where they did before. A screen that
draws its own bar later needs the same. No test in the repo holds this: CI's iPadOS 18.5 doesn't draw
these buttons, which came with iPadOS 26, and a test would have to switch the simulator's Settings to
*Windowed Apps* to see them.

### D2 — Layout follows the window's size, never the device or orientation

One pure function, Foundation-only and unit-tested, sits beside `PocketLayout`. It turns the window's
size into one of four layouts, and it is the only place the numbers live:

| Layout | When | What it means |
|---|---|---|
| **Short** | under about 500 pt tall | The phone's landscape layout where a screen has one (the practice screen), the phone layout elsewhere |
| **Phone** | under 700 pt wide | The iPhone app as it is today |
| **Wide column** | 700 to 999 pt wide | One column at the readable width, with the sidebar behind its button |
| **Sidebar** | 1000 pt wide or more | The sidebar beside the screen (D3) |

Height is checked first. 700 pt is 0105's readable-width cap. The numbers are starting values, to be
tuned on the device.

The tests pin them at widths of 375, 744, 756, 834, 1024, 1133, 1194 and 1376 pt. They also cover the
iPhone's own sizes in both orientations: 375 × 667, 402 × 874 and 440 × 956. **On an iPhone the
function gives today's answers:** portrait is Phone and landscape is Short, the same split
`verticalSizeClass` makes there. That is tested, not assumed.

Each screen picks its own columns from its own width, not the window's. For example, the player takes
two columns at 900 pt of its own width (D4), so it changes when the sidebar shows or hides.

Nothing reads `userInterfaceIdiom`, `verticalSizeClass` or the device's orientation to choose a layout.
The orientation gate (D5) is a policy about devices, not a layout, so it may read the idiom. The readable
column reads `verticalSizeClass` for one thing: to leave a phone on its side alone (D4, slice 6).

### D3 — A sidebar stands beside Home's own stack (option B, rewritten 2026-12-21)

At **Sidebar** a sidebar stands beside the screen. It lists Home first, then the sections of the Home
map, then Settings:

- *Practice*: Practice and Metronome
- *Your stuff*: Song library and Journal
- *Learn*: Toolkit and Puzzles

At **Wide column** it opens over the screen from its button, as iPad apps do in portrait, and closes
when a row is picked or the screen outside it is tapped. At **Phone** and **Short** there is no sidebar
and no button for one: the app is today's Home.

The song player and a running exercise hide the sidebar when they open, to give them room. The sidebar
button brings it back.

**There is one root, at every size.** Home's `NavigationStack` is always there, and its path is a list of
`HomePlace`s. A sidebar row and a Home tile write the same path. `RootShell` draws the sidebar beside
that stack, over it, or not at all, and never touches the stack. So resizing the window can't close or
rebuild what is open. This matters most to someone playing along with a video: Red Moon beside YouTube
takes an 11-inch window from 1194 pt to about 590, and the song has to keep playing.

This ADR first said the root would *be* a `NavigationSplitView` at the wide sizes, and that the swap at
700 pt *"must keep the open screen"*. A throwaway app tried three containers, with a counting player open
and the window resized 1194 → 590 → 1194:

| Container | iOS 26.5 | iOS 18.5 |
|---|---|---|
| Swap the root at 700 pt (as first written) | A second player was built and typed text was lost; back at 1194 it was on Home | The same |
| One `NavigationSplitView` at every size | Kept the player | Kept it, but Home's `onAppear` fired with the player open, and UIKit logged unbalanced appearance transitions |
| One stack, the sidebar drawn beside it | Kept the player | Kept the player |

`RootShellTests` holds the third one to it: it hosts the real `RootShell`, resizes its window through all
four layouts and fails if the open screen is made twice.

How the rows behave:

- **A row replaces what is open.** One place at a time, never one on top of another.
- **The marked row goes back to its own screen.** With a song open from the Song library, *Song library*
  returns to the list as it was left.
- **The sidebar's own screens have no Back**, because Home is a row beside them. Screens opened from them
  keep theirs.
- **A row asks before it loses work.** It is a second way out of every screen, so it asks what that
  screen's own Back asks (ADR 0343).
- **+** in the sidebar asks the same question before the files open, but nothing is left until a song has
  come in. Closing the files without picking one goes back to the editor, work and all.
- **The Metronome is a place like the others** (slice 5, 2026-12-23). Its row closes what's open, and asks
  first if that holds unsaved work. Leaving it ends its session, as Back does on a phone: the click stops and
  the minutes are logged. *My call, for Tomisin.* The other answer is a click that plays on while you look
  something up, and then every screen it plays over needs a way to stop it. Without a sidebar it opens from
  Home, full screen, as it always has.
- **The keyboard doesn't change the layout.** With it up, an 11-inch window on its side has 464 pt left,
  which would read as **Short**. The shell measures the whole window.

**Home keeps its tiles** beside a sidebar that lists the same places, with the three sections in one row
(Tomisin, 2026-12-21). At **Wide column** Home's bar has the sidebar button and **+**; Settings and the
wordmark are in the sidebar (Tomisin, same day). Six tiles in a row leave each about 100 pt, so their
names go one text step down, and above the default text size the sections stack again. At the
accessibility sizes the sidebar is wider (340 pt, from 270) and its rows drop their icons.

Three things must keep working beside the sidebar, and slice 2 tests them:

- the root `.sheet(item:)` (ADR 0090);
- deep links and taps on notifications;
- *Jump back in*.

### D4 — What each screen does with the room

As the mockup shows them:

- **The song player** takes two columns when its own width is 900 pt or more. Speed, the waveform, the
  overview and the transport are on the left; loops, markers and snags are on the right. Below that it
  stacks, as on the phone. The waveform is what widens. An 11-inch iPad in portrait (834 pt) stacks,
  as the mockup draws it: two columns there would leave the waveform about 410 pt beside a 360 pt list.
  In landscape, with the sidebar hidden, it has two. The number is tuned on the device.
  - *Set in slice 3:* the list column takes 34% of the player's width, between 360 and 420 pt (the
    mockup gave it 404 of 1194). The header runs across both columns. The spare height in the left
    column sat above the transport, which stayed at the bottom, as the mockup draws it, until the change
    below. The pure
    `SongPlayerLayout` holds all of it, and on an iPhone gives the player it had: upright, a 140 pt
    waveform; on its side, the rail.
  - *Changed on the iPad, 2026-12-22* (`pocket-569-ipad-transport-up`). Tomisin, of the 11-inch on its
    side: the waveform's proportions leave *"a lot of space between it and the transport bar"*, about
    150 pt, more with the overview off. *"I'm thinking maybe we could move the transport bar up, then put
    the markers and snag panels side by side below it."* So at columns the transport sits straight under
    the overview, and markers and snags stand side by side under it, with the rest of the column, at least
    104 pt: a panel's name and one row. The waveform gives way to that, as to anything else in a short
    column; an iPad mini on its side gives about 9 pt. They are side by side where each gets 280 pt, and
    one over the other below that, as beside the sidebar on an 11-inch. Each is open while it holds
    something, since there an open panel pushes nothing down, and says *None* while it doesn't, so a first
    marker opens it; it folds apart from the list's panel. A player under 640 pt tall keeps them under the
    loops. That is decided from its height and not from what the cockpit leaves, which swung by about
    100 pt while the window settled, on launch and on turning, and would have moved the panels between the
    columns (measured on the simulators). The loops have the right-hand column to themselves, and the
    corner under them is the tab's (below). What was traded: the transport no longer sits in one place at
    the bottom; it moves with the overview and the window.
- **The waveform keeps its proportions** (Tomisin, 2026-12-20: *"It looks more proportional in the
  earlier mock up than the latest one, could we ensure that it's proportional when built"*).
  - It is drawn as the phone draws it (`WaveformCanvas`): the calmer bar heights of ADR 0049, and bars
    grouped to the same spacing, so a wider waveform has more bars rather than wider gaps. The softer
    reflection, 60% of the bar, sits under the line.
  - Its height follows its width at about the first canvas's ratio, 262 pt for a 722 pt column, so about
    2.8 : 1. It stays between the phone's 140 pt and a cap the player's slice sets. It doesn't stretch to
    fill the column's spare height, as the phone's landscape waveform does; the spare height is markers'
    and snags', under the transport (since 2026-12-22, above).
  - The second canvas draws it taller (340 pt at 754 pt) with mirrored bars, so it is not the reference
    for the waveform. The player's slice puts the rule in a pure, tested function, and renders the
    waveform at each width beside the first canvas.
  - *Set in slice 3:* the ratio is the first canvas's exactly, 722 : 262 (about 2.76 : 1), and the cap
    is **300 pt**, under the second canvas's 340. A 13-inch iPad on its side reaches it. Upright, the
    stacked waveform takes at most 30% of the player's height, so the list keeps room in a short window;
    an 11-inch upright still gets its full 291 pt. In a column short of height the waveform gives way,
    down to 140 pt, before anything else is squeezed. On an 11-inch iPad on its side the built waveform
    is 278 pt in a 766 pt column (the M5 simulator's 1210 pt window), the canvas's 262 in 722.
- **The song's tab beside the player** was wanted, but not a priority (Tomisin, 2026-12-20). Decided on
  2026-12-22, for a slice of its own, which writes its own ADR for how it's built. Tomisin, with markers
  and snags under the transport: *"if we leave the loops panel where it is, the tabs panel could fit into
  the bottom right quadrant"*. The song's tab (`SongTabView`, ADR 0232 D10) draws rows of 4 bars at a
  phone's width, so the 360–420 pt column fits it unchanged. Five calls, Tomisin's answers *"Yes, I'm happy with
  this"*, *"Yes this makes sense"*, *"I agree"*, *"I agree"*, and *"yes"* to the recommendation for the
  third:
  1. **It follows the playhead:** it scrolls to the row being played and marks it.
  2. **It shares the column with the loops:** the loops take what they need up to half the column, then
     scroll; the tab gets the rest, at least one row.
  3. **A song with no notes worked out has no panel:** one folded row under the loops, *Tab · None*, as
     Snags says it. Open, it is one line, that notes worked out in Active listening show here as tab, and
     **Active listening** for the loop being played (the line alone with no loop). Once any loop has notes
     the row becomes the panel; stretches not worked out are thin empty rows, as on the map. Nothing is
     filled in for the player: a tab is never typed, imported or detected (0225, as 0235 amends it).
  4. **It is read-only there:** a tap on a row jumps the song to it, and writing stays in the map.
  5. **Only with two columns:** stacked, there is no corner for it.

  *Built 2026-12-23:* ADR 0386 has how, and what these five left open: when it moves, what a tap does while a
  loop goes round, and a line too full for the column.
- **A running exercise and the routine player:** the sidebar hides (D3). Upright a run has one column; on its
  side it has two panes, the drill and what goes with it.
  - *Set in slice 4,* in one column: the chart keeps the iPhone 17's proportions, 354 pt wide to 96 pt of
    bars (about 3.7 : 1). Its bars take at most 30% of the screen's height and never more than 300 pt, nor less
    than the phone's 96. On an 11-inch upright that is about 213 pt. The screen is the run's own, under its
    navigation bar and with its transport. It is read, not laid out (`onGeometryChange`), and the pure
    `RunScreenLayout` holds the rule, with D2's lines: on a screen narrower than 700 pt or shorter than 500,
    the chart is the phone's. A loop's run draws the same chart, and so does a block in the routine player.
    The bars grow only into room the screen has spare above its transport: what stands over them can hold them
    down to the phone's 96, where the screen scrolls as it always did.
  - *Changed on the iPad, 2026-12-22* (`pocket-572-run-two-panes`). Slice 4 first kept one column on its side
    too, and Tomisin's check of it on an 11-inch found that the fretboard and the ramp *"take up a lot of wide
    space"*: a four-fret board drew each fret about 11 times as wide as its strings are apart, where a phone's
    is about 3. *"I feel like they would look a lot better and proportional with half to 2/3 of the space but the
    question is what could we do with the free space? With a routine we could use it to display the other
    blocks of the routine?"* And: *"at the end of the day we'd want whatever's on screen to be proportional, not
    just to simply free up space"*. Three boards followed, a run set up, a run playing and a routine, and two
    questions on them: what the right pane holds on a run of its own, and whether a block in the list can be
    tapped. Tomisin: *"keep the notes and takes, and tapping a block jumps there. I'm happy with this"*.
    1. **Two panes from 900 pt of the run's own width, on a screen wider than it is tall** (the pure
       `RunPanes`). Every iPad on its side has them, and an 11-inch keeps them beside its sidebar (924 pt). A
       mini beside its sidebar (863 pt) and any iPad upright have one column. The keyboard doesn't change it.
       The accessibility text sizes keep one column on every iPad: the right pane is about 400 pt wide, a word
       or two a line at the largest, and the blocks' names in a routine's list came out as an ellipsis.
    2. **The drill takes about 60%.** The right pane is the song player's loops column, 34% of the width from
       360 to 420 pt, so an 11-inch gives the drill 716 of 1194. The transport stands under the drill alone,
       and the right pane is as tall as the window.
    3. **What's in it is drawn larger, not wider.** The shape stands in a card at one scale, about 1.4 on an
       11-inch, and the tempo is about 116 pt, the first canvas's. A fretboard shows at least six frets where
       the shape needs only four, so no fret is wider than about 3.3 string gaps: a box on 5 to 8 shows 4 to 9
       (seven, 4 to 10, on a mini when the band's chord card makes its board smaller). A strumming lane, chord
       diagrams and the step chart keep a phone's proportions the same way. In a short window the shape gives
       way first, then the tempo, neither under a phone's size.
    4. **On its own:** *Journal*, with a field to write a note and the latest notes, takes the spare height;
       *Takes* plays the last one where it stands; then Practice Settings and Backing. These replace the
       *Journal* and *Takes* bar, the two rows under the drill and the bar's pencil.
    5. **In a routine:** its blocks, with what each plays and how long it runs, the current one marked, and
       *Previous* and *Skip* under them. They replace the progress strip. A tap on a block goes there and leaves
       the one playing as *Skip* does. A block that ran to its end is ticked, and one that was skipped isn't.
       While a block is stopped its Practice Settings stand under the list. A loop on its way to playing has
       none there: its *3, 2, 1* covers the left pane alone, and it would start behind their sheet.
    6. **Start and Pause move nothing on the left but what they're for.** The card stays where it is, and the
       chart gives its place to the tempo. On a run of its own the takes and the settings dim until it's over,
       and the notes stay open. Paused, the tempo and the step marks stay, and the chart, with the step it's on,
       stands on the right: in the dimmed cards' place on a run of its own, under the list in a routine. That
       departs from ADR 0371 there, where a paused chart takes the marks' place under the tempo: under a tempo
       this size it had no room.
    7. The band's chord card (ADR 0369 D5) stays over the board while a run plays. It takes the card's title and
       line with it, and on a mini the board is a little smaller, set up as well as playing.
  - The routine player's tune-up offer, a block's Done screen and the session's end stand in 0105's centred
    700 pt column, with no list. While a run plays there is no chart (ADR 0371 D1); the first canvas, drawn
    before that, shows one.
- **The Metronome:** the tempo on the left; the band, the chord card and the automator on the right.
  - *Set in slice 5,* 2026-12-23: **one screen, stopped and playing alike.** A phone has room for the band's
    tiles or for the chord card, so it swaps one for the other when the click starts (0363 D1). An iPad has room
    for both, so Start, Pause, Resume and Stop move nothing.
    1. **On its side,** from 820 pt of its own width: the beats, the tempo (120 pt) and its tape on the left, over
       TAP, Start and ●. On the right, as wide as the song player's loops column, the chord card, the band's
       tiles and the ramp's settings. The song player and a run take two columns from 900. The metronome's fit
       in less, and a mini beside its sidebar has 853.
    2. **Upright, and at the accessibility text sizes,** those stand in one column at the readable width, in that
       order, with the buttons pinned under it. The band is four tiles across there, and two at the largest text.
    3. The pure `MetronomeLayout` holds the rule and reads the screen's own size. The keyboard doesn't change it.
    4. **The band has a *Click* tile and no *Ramp* one.** The canvas drew *Ramp* over the ramp's own open
       settings, where it says the same thing twice. *Click* says its level, opens Mix and switches the click,
       which on a phone is done from the playing screen. *My call, for Tomisin.*
    5. **The ramp's staircase and *Start ramp* are at the top of its settings.** The canvas drew them at the foot,
       with no chord card over them. Under the card the foot is below the fold on an 11-inch, and those two are
       what you press and watch. *My call, for Tomisin.*
    6. **What changes as it plays keeps its height,** since it stands over something: the ramp counts in over its
       own staircase, and a chord name too long for the card shrinks inside it without shortening it. The phone
       has both.
- **The Journal:** the timeline, with the practice log beside it at **Sidebar**.
  - *Set in slice 5,* 2026-12-23: the log is a column of 380 pt, about a phone's width, which is what its bars and
    its month are drawn for. The timeline keeps its readable width in the rest. The column has its name and its ⋯
    at the top, since the bar over it is the Journal's.
    1. **The window decides, not the Journal's own width** (`WindowLayout.sidebar`), so hiding the sidebar doesn't
       bring the log in or take it away. An 11-inch upright has the timeline alone, and a 13-inch has both.
    2. **A thread has the screen to itself,** since it is one unit's rows, and so does the timeline at the
       accessibility text sizes, whose words a column is too narrow for.
    3. Home's *This week* strip still opens the whole log (0208). It's the only way to it upright.
- **The Library, Practice, Toolkit, Puzzles and Settings:** 0105's readable-width cap, with more
  columns in their grids.
  - *Set in slice 6,* 2026-12-23: those five had the cap already. What they open didn't, and stretched its rows
    across the whole window: the exercise, routine and loop lists, a routine's page, My tabs, My progressions,
    References, the glossary, Help, and the forms and run screens around them. They all take 0105's 700 pt now. A round of
    puzzles was missed, and has it since 2026-12-26 (0413's D9).
    1. **The column is the rows', and the page is the window's.** A list keeps the whole window and holds its rows in
       with margins (`readableRows`), so its ground has no edges and a drag that starts beside the rows scrolls them.
       An iPad is held by its edges, and there are 107 pt beside the column on an 11-inch on its side, 198 on a
       13-inch. A scroll view does the same with the cap inside it. The Library, Settings, the Journal and the
       practice log had the cap outside what scrolls, so they changed with the rest.
    2. **A bar pinned to a list stands in the column with it,** as *Start* does under a routine's blocks, on a ground
       as wide as the window.
    3. **My chords is the one grid among them:** two columns on a phone, four in the readable width.
    4. **A phone on its side keeps its own width.** The song player is the one screen a phone turns on (0042), and what
       it opens turns with it: *Active listening*, *Improvise*, a take, its settings. There a phone is 750 pt wide
       between its safe areas, or 832, and those pages line up with the player's panels. So the column stands aside
       where `verticalSizeClass` is compact, which is a phone on its side and never an iPad. The player's settings had
       0105's cap there, and now line up with the rest: 25 pt wider at each side on an iPhone 17.
- **Sheets:** the content-heavy ones take `.presentationSizing(.page)`. 0105 gave the chord picker, the
  automator and the routine picker as examples. The modifier needs iOS 18, and the app supports iOS 17,
  so it sits behind `#available`. The other sheets stay form sheets.
  - *Set in slice 7,* 2026-12-23, from pictures of 17 sheets at both sizes, upright and on the side (`pageSheet`): **a
    page** for the ones a player chooses, builds or practises in. Those are the chord picker, the progression picker,
    adding to a routine, *New exercise*, *Edit shape*, a song's details, *Active listening*, *Improvise* and *Name the
    notes*. Each of them scrolls in a form. (None of them sets a height of its own: over *Edit loop* that made three of
    them small until 2026-12-26, 0413's D10.)
    1. **A page is 936 pt wide at most,** and 740 tall on an 11-inch on its side, where a form is 580 by 650. So the
       lists and forms in one, and the screens they push, stand in slice 6's column. The chord picker and *Name the
       notes* have the whole width: one for its grid, the other for its neck, all 22 frets of it.
    2. **The chord picker shows six shapes to a row in a page,** and three in anything narrower, or on a phone on its
       side. A family of movable shapes is six of them, so each family is one row, at about the size a shape is on a
       phone.
    3. **A sheet that sets something stays a form,** so what it changes stays in view: *Time & feel*, the band's, an
       exercise's details, *Edit loop*, *Edit song*, the Journal's, and the automator, against 0105's example. The
       whole automator fits a form, and a page would be half empty. *My call, for Tomisin.*
    4. **Watch stays a form, and it's the close one.** A form cuts its neck at the 15th fret, as a phone does. A page
       shows all of it, but upright more than half of that page is empty. *My call, for Tomisin.*
    5. A window with no room for a page gets the sheet it had, and so does iPadOS 17. *New exercise* opened from the
       song player's tempo (0170) stays a form as well: it takes over the small sheet it was chosen in, which grows
       taller and no wider.

The person doesn't arrange the panels: no dragging the player's panels, no choosing what sits where.
Each size has a fixed layout. If arranging is asked for later, the cheapest version is a panel the
person can show or hide, which the app remembers. That would be its own decision.

### D5 — Orientation on the iPad

On iPad the window turns with the device, in all four orientations. The orientation gate (0042) and
its lease apply to the iPhone only, and on an iPad they allow all four. The practice screen takes its
landscape layout at D2's **Short**, not from `verticalSizeClass`. On the iPhone that gives the same
answer as today.

### D6 — A second device gets its library from the backup, not from sync

Tomisin's call: sync waits, and the backup is the way to a second device. A restore (0188) merges, and
it skips any record the device already has (0188 D6). It brings no song audio, so each song needs
relinking (0188 S3). So each device is a separate workstation:

- Each has its own journal, minutes, streaks and week.
- A record changed on both devices is not reconciled. A restore adds what the device doesn't have and
  leaves alone what it does.
- Pro is bought per Apple ID, so it should carry over to the iPad. The switch-on (D9) checks that with
  a sandbox account.

CloudKit sync is not decided here. The case weighed on 2026-11-28 in `docs/backlog.md` still holds.
*Alternatives considered* explains why sync is not much cheaper done first. The manual describes the
two-workstation setup at the switch-on.

### D7 — Built behind Debug, one slice at a time

Debug sets `TARGETED_DEVICE_FAMILY: "1,2"` for the app and the share extension, and for the test
targets (D8). Release keeps `"1"` until D9. The iPad build runs on the simulator and on Tomisin's iPad
Pro 11-inch (2nd generation, A12Z, which iPadOS 27 supports). TestFlight and the App Store keep
getting the iPhone app.

The layouts themselves are in every build. The one iPhone that reaches them is the Duo's inner display,
once the app is built with the iOS 27 SDK. That is the Duo's share of the work, so every slice has to
stand on its own. A screen not yet done keeps 0105's width cap, as it does now.

Each slice gets its own `pocket-5xx` branch and pull request:

0. **The iOS 27 SDK move.** It is owed by April 2027 whatever happens here. It goes on its own branch
   and never inside a release cut. It goes first if possible, so the iPad is judged on the SDK it will
   ship with: TN3192 describes how that SDK behaves.
1. **Foundations.** D2's function and its tests, the Debug device family and the iPad's four
   orientations. Also the gate on the iPhone only (D5), and the practice screen reading the function.
   The iPhone sees no change.
2. **The sidebar root** (D3). This is the riskiest slice, and it brings the iPad smoke tests (D8).
3. **The song player.**
4. **A running exercise and the routine player.**
5. **The Metronome**, then **the Journal**.
6. **The Library, Practice, Toolkit, Puzzles and Settings.**
7. **Sheets** (`presentationSizing`).

Every slice brings wide previews (0105 §3) and renders at D2's test widths. Each is also checked on the
iPad, in portrait and in a resized window. A green build doesn't prove a layout.

### D8 — CI: the required check is unchanged, and the iPad gets its own smoke tests

- **The required check**, `Lint · Build · Test`, stays on the iPhone simulator and runs `PocketLogic`.
  D2's function is pure, so its tests run there.
- **A new job, `iPad smoke`**, runs on pull requests. It is not required, like `UI smoke` (ADR 0255,
  ADR 0294). It boots an iPad Pro 11-inch simulator through `scripts/ci-simulator.sh` and runs a new
  test plan, `PocketiPad`. The job arrives with slice 2, and its tests (`IPadSidebarUITests`) check that:
  - each sidebar destination opens;
  - upright, the sidebar opens over the screen and closes on a pick;
  - a song hides the sidebar, and turning the iPad keeps the song;
  - an exercise runs, a sheet saves over it, and the marked row goes back to the list;
  - *Jump back in* and a tapped reminder land beside the sidebar;
  - a row asks before it loses work, with the keyboard up.

  That the player shows two columns in landscape and stacks in portrait joined them with slice 3
  (`IPadSongPlayerUITests`), which also measures the waveform against D4's ratio both ways up. Slice 4's
  `IPadRunUITests` measures a run's step chart the same way and the tune-up offer's column. On its side it
  checks that Start and Pause move nothing, that a loop's paused chart stays in its pane, and that a tap on a
  routine's block goes there. `IPadSongTabUITests` (ADR 0386) checks the song's tab beside the player, and
  `IPadMetronomeUITests` that the metronome's buttons move nothing, on its side and upright.
  `IPadJournalUITests` checks that the log stands beside the timeline and pages there, `IPadPagesUITests` that a drag
  beside a list's rows scrolls them, and `IPadSheetUITests` that *New exercise* and the chord picker are pages. No UI
  test can put the app in Split View, so windows narrower than the iPad are `RootShellTests`' job, and the
  player's and a run's at every size are `SongPlayerLayoutTests`' and `RunPanesTests`'.
- **The phone's UI suite stays on the iPhone.** It walks back to Home with Back, which the sidebar's own
  screens don't have, and turns the phone for its landscape layout, which an iPad's window doesn't use.
  The iPad's tests grow in their own plan.
- **The toolchain:** the SDK move needs a runner whose Xcode has the iOS 27 SDK. That image may not
  still carry the iOS 18 runtime CI deliberately tests on; the SDK move settles that.
- Docs-only pushes still skip the build (`scripts/docs-only.sh`), and `ci.yml` still has no
  `paths-ignore` (ADR 0133).
- The cost is one more macOS job per pull request, from slice 2.

### D9 — Switching it on needs its own go

Release takes `"1,2"` for the app and the share extension only on Tomisin's word, recorded as an
amendment to this ADR. The step can't be undone. The change that switches it on also carries:

- iPad screenshots at 13 inches. The shoot harness (`scripts/shoot-manual.sh`) and
  `scripts/appstore-frames.swift` both need to handle the iPad.
- The manual: its paths, such as *Home ▸ Practice*, gain the sidebar's paths, and it explains that two
  devices are two separate workstations (D6).
- `/ready-to-ship` and `scripts/main-ui-green.sh` read the iPad job, which then runs on `main` too. An
  iPhone pass never counts as an iPad pass.
- A pull request on the `site` branch, if the site says *iPhone*.
- The App Review submission, with the iPad screenshots.

## Alternatives considered

- **Sync first, then the iPad.** Tomisin asked whether CloudKit would be cheaper first. It would not,
  by much:
  - The two touch different layers: the iPad's work is views, sync's is the store.
  - The order changes little. If people build a library on two devices before sync arrives, their own
    records will need merging. But each install already seeds its own built-in exercises and routines,
    so removing duplicates when merging is owed whenever sync comes.
  - The models have no unique attributes (checked 2026-12-20), which is CloudKit's hardest rule. Its
    other rules, that every attribute is defaulted or optional and every relationship optional, have
    not been checked.
  - Sync's costs are permanent. A production CloudKit schema can only grow, and songs, takes and
    references live outside SwiftData (ADR 0148).

  Not decided here.
- **Keep `UIRequiresFullScreen` (0105 §2).** It stops working with the iOS 27 SDK.
- **Lay out by size class.** Regular covers every full-screen iPad width from 744 to 1376 pt in both
  orientations. It can't tell a mini in portrait from a 13-inch in landscape. The bands make the
  distinctions size class can't.
- **Lay out by device (`userInterfaceIdiom`).** That gives the wrong layout in Slide Over, Split View, a
  resized window, and on the Duo's inner display.
- **A split view at every width.** At phone width it collapses to its sidebar list, which would replace
  the phone's Home. The phone keeps its Home. Keeping Home as the collapsed column was tried on
  2026-12-21 (D3): on iOS 18.5 it told Home it had appeared while a song was open, and Home's launch
  moments and shared songs hang on that signal.
- **A split view at the wide widths only**, which D3 first chose. The swap at 700 pt loses what is open
  (D3).
- **More than one window.** Not now (D1).
- **Panels the person arranges.** Not now (D4).
- **Turn the iPad on in Release straight away.** Rejected: an update can't take iPad support away
  again, and half the screens would ship stretched.
- **The Duo first, the iPad later.** It is the same work: the layouts serve both, and the Duo needs
  only the SDK move. Building the iPad behind Debug lets the work be seen and tested on the device at
  hand, an iPad Pro.

## Consequences

- Nothing changes for iPhone users through slices 1 to 7. D2 gives today's answers at iPhone sizes, and
  its tests pin that. The Duo's inner display gets each finished screen once the SDK move has shipped. One
  repair did reach the phone: the song map's tab at text sizes above the default (ADR 0386 D5). So did a
  small change to the song player's settings with the phone on its side (D4, slice 6).
- The iPad build exists from slice 1, in Debug, on the simulator and Tomisin's iPad. It never reaches
  TestFlight or the App Store before D9.
- From slice 2, CI runs one more macOS job on each pull request, and it is not required. The required
  check doesn't change.
- Two devices are two separate workstations. The manual explains this at D9.
- This change writes the back edges in 0105 (§2 no longer holds; §4 and §5 are scheduled) and in 0042
  (the iPad). `docs/directions-2026-09.md` §3, whose item 4 still says *`UIRequiresFullScreen`*, and
  `docs/backlog.md` (*iPhone Duo, iPad and sync*) now point here.
- Still open, and not decided here: sync, more than one window, and panels the person arranges.
- Questions the second canvas raised, for the slice that builds each screen:
  - **The Metronome as a sidebar destination** (slice 5). On the phone it is a full-screen cover, and
    closing it ends the session. As a sidebar row it has no Back, and picking another row would remove
    it and stop the click. Built that way on 2026-12-23 (D3), and kept by Tomisin on 2026-12-29.
  - **The toolbar at Wide column** (slice 2). Settled 2026-12-21: the sidebar button and **+** (D3).
  - **The band's Ramp tile at Sidebar width** (slice 5). With the automator on the right (D4), the tile
    that opens it as a sheet repeats it. Built without it on 2026-12-23 (D4), and kept by Tomisin on 2026-12-29.
  - **A 13-inch iPad upright** (raised by slice 3, 2026-12-22; **settled 2026-12-29: it keeps its columns**). At 1032 pt it is past D4's
    900 pt, so the player has columns, and the left column leaves about 640 pt empty above the transport:
    a 560 pt waveform in a column 1300 pt tall. Stacked, it would get a 300 pt waveform across the width
    and the list below. Columns only when the player is also wider than it is tall would do that; every
    other full-screen iPad gets the same answer either way. Built as D4 says, and Tomisin kept it.
    Since 2026-12-22 that height holds markers and snags, under the transport (D4), so it is no longer
    empty.
  - **A run on its side, in two columns** (raised by Tomisin's check of slice 4 on the iPad). Settled the same
    day, 2026-12-22: two panes (D4).
