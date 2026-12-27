# ADR 0396 — Widgets and Control Center buttons

- **Status:** Accepted 2026-12-24. Tomisin approved the mock-up these were drawn on (*"I like these ideas"*, 2026-12-23):
  the last song, the Metronome and the Tuner first, free, with the next reminder to follow on the plan. The Metronome's
  starting its click is theirs too (*"Yes, as last played"*). The other rules are the builder's, and they marked the ones put to
  them *Fine*. Built on `pocket-593-widgets`.
- **Date:** 2026-12-24
- **Amends:** ADR 0186 — **D8**: a widget ships, and the first three aren't the reminder's. **D9** is built as written: the store
  doesn't move, and the app writes a small file. **D10** has nothing to lock yet: all three open things that are free.
  **D11** stands.
- **Amended by:** ADR 0407 (2026-12-25) — **D1**: a fifth widget, *Puzzle*, free with Name the note, and with two more to pick
  from on the plan. **D2**: its questions are a file of their own, and the widget writes one saying which is up and what was
  tapped. **D4**: a tap leads to a round that starts with the question it had up.
- **Amended by:** ADR 0406 (2026-12-25) — **D1**: a fourth widget, *Next reminder*, on the plan. **D2**: the file also carries
  the routines with a reminder, whether the plan is on and whether notifications are off. **D4**: its taps lead to a routine's
  page, to the routine playing, or to Practice.
- **Amended by:** ADR 0405 (2026-12-25) — **D5**: the Metronome's Control Center button is a switch that starts and stops the
  click and opens nothing. **D4**: so is the widget's ▶; the rest of the widget opens the Metronome as D4 says. **D2**: whether
  the click is going is written as it changes. The Tuner's button, the song's widget and everything else here stand.
- **Amended by:** ADR 0413 (2026-12-25) — **D6**: two widgets are smaller than an iPhone SE's, an iPad mini's and a small
  iPhone's with Display Zoom on. The test draws every face at those too, and no word may be cut there.
- **Amended by:** ADR 0415 (2026-12-26) — **D4**: Home's tile opens the Metronome as it was last played too, not at 90.
- **Relates to:** 0193 (Home's *Jump back in*, whose words these use), 0256 (what's free), 0264 (the App Group, and the
  first extension), 0311 (the moon theme), 0346 (what a preset keeps), 0353 (the Metronome opens clicking), 0359 (a song's
  speed), 0387 (what a tapped reminder does when something is open), 0388 (an engine is made when it's needed)
- **Schema:** none. What the Metronome last played is one value in `UserDefaults`.

## Context

People pick up a guitar for ten minutes. Between the phone's Home Screen and the click there are three taps, and between it
and the bar they were stuck on there are three more. ADR 0186 settled how a widget should work and left it unbuilt on cost.
The share extension (0264) has since paid most of that: the App Group exists, the colours are a catalog two targets share,
and there's a pattern for a second target.

## Decision

**D1. Three widgets and two buttons.** **Last song** (small and medium), **Metronome** (small) and **Tuner** (small) for the
Home Screen, and **Metronome** and **Tuner** for Control Center, the Lock Screen and the Action button on iOS 18 and later.
All free, because what they open is.

**D2. The app writes what they draw as it's left, and they decide nothing.** One JSON file in the App Group: the song
practised last, what the Metronome last played, how the tuner is set, and the theme. Everything in it is already in the app's
words, so a widget can't say something Home doesn't. It holds no notes, no history and no other song, and is out of backups.
A widget can only be looked at with the app away, so that's when it's written. A click stopped from the Lock Screen writes it
too.

**D3. They say facts.** The song has its title, its artist, its waveform with its loops, and at medium the day it was last
practised and its speed line, *slowest 75%*. The day is *Today*, *Yesterday*, then *3 days ago*, and it's drawn again at each
midnight. Nothing counts days missed. Before a song has been practised it says *Your last song shows up here*, and makes
nothing up. They wear the app's moon theme and the phone's light or dark, not the app's own Appearance setting: a widget sits
among everyone else's.

**D4. A tap opens the thing, over whatever was there.** It asks first when that would lose something, in the words 0387
gave a tapped reminder.

| Tapped | What opens |
|---|---|
| **Last song** | The song, stopped. If its player is already on screen, nothing changes: a song that's playing plays on, and so does a loop of it being practised. A metronome opened from its tempo makes way for it. |
| **Metronome** | The Metronome with the click going, at the tempo, bar and feel it last played, over the band as it was left. If Home's own is already open it starts there, as it stands; one opened from a song closes with the song. Whatever was open is closed first, or a song would play on under the click. |
| **Tuner** | The tuner, over Home. If it's already open, nothing changes. |

The Metronome and the tuner open once what was there has gone, sound and all: two screens hand the audio over badly while
they overlap, and the tuner would hear nothing. A sheet of Red Moon's own, such as *Add this routine?*, stays until it's
answered, and nothing opens behind it. So nothing under it is closed or asked about either: the tap is spent, and the widget
can be tapped again. Passing through Home on the way isn't coming back to it, so neither *you've earned a name* nor the
question about the App Store comes up there.

The band isn't kept with what last played. Its pages save every change, whether or not the click is going (0353 D7), so chords
written since would be lost under older ones, with nothing asked (0364 D5 asks). And the click's own switch stays on, as
whenever the Metronome opens (0364 D2): a widget that says it starts the click can't start one that's off.

The Metronome still opens at 90 from Home's tile: only the widget's ▶, which says a tempo, brings that tempo back.

The address a widget carries isn't registered with iOS. iOS hands it straight to the app the widget came with, so no page
and no message can open one of these doors.

**D5. A Control Center button does what its widget does.** It's an `OpenIntent` built into both the app and the extension,
which is what lets iOS open the app with it. It isn't offered to Shortcuts or Siri, where its name would be a promise nobody
has decided on.

**D6. The words fit.** A widget can't grow, so text stops growing at the largest standard size, and a test holds every widget
to the smallest one iOS makes, an iPhone SE's.

**D7. A third target, `PocketWidgets`.** Its sources sit in `Pocket/Widgets/`, so the lint rule on the app's name and the
manual's check read them, and it's embedded in the app, so CI builds it. **It needs its own App Store profile**
(`click.decooperations.pocket.widgets`, with the same App Group) before a build with it in can be signed.

## Alternatives considered

- **Start the click without opening the app.** iOS allows it, and the mock-up drew the button lit while the click runs. It
  needs the click to be startable with no screen, and the button to learn when it stops. Left for later.
- **Say what's playing.** A widget is redrawn when iOS decides, so it would often be wrong.
- **Open the song playing.** A widget tapped in a pocket would start music.
- **Carry the day as words.** They'd be wrong by the next morning. The date goes across, and the widget says it.
- **Follow the app's Appearance setting.** A dark widget on a light Home Screen reads as a mistake.

## Not decided here

- **The next reminder**, on the plan, which the mock-up has second. It needs 0186 D10's lock. *(Decided in 0406.)*
- **The click started and stopped from Control Center** with the app left closed. *(Decided in 0405.)*
- **Lock Screen widgets** around the clock, and a song picked by hand in place of the last one.
- **Whether the Metronome itself should open where it was left.** Now that it's kept, it could.

## Consequences

- A third thing to sign. Until its id and profile exist, `fastlane beta` and an archive both fail, so this waits for a
  release that has them.
- The app's first App Intent. The build reads it out for the system, which adds a step.
- `LastPlayedClick` keeps a tempo, a bar and a feel the way a preset does, so a change to how a preset keeps them is a change
  to both.
