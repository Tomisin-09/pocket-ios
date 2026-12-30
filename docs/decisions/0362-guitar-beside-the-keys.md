# ADR 0362 — Guitar beside the keys: the chords strummed

- **Status:** Proposed 2026-12-12. Tomisin made three calls on 2026-12-12: the guitar is a sound beside
  the keys (D1), the strum patterns come with it (D2), and it plays the app's own chord grips (D3).
  Tomisin chose the muted strum the same day, by ear: `guitar-mutes/05`, Meta's own pick choked, with the
  chord stopping over 60 ms (D4). Then, from `comparisons/guitar-banks/`, three more the same day: the
  cut's notes ship (D6: *"03 sounds as good as 02, ship 03"*); the muted strums wait (D7: *"we might
  have to ship without mutes for now, we can't let it hold us back"*); and 4 s of ring *"does end
  slightly too soon"* at 60 BPM, though Tomisin wasn't sure of noticing it unprompted, so a note rings
  longer (D6). On 2026-12-13, from `guitar-banks/11` to `16`, Tomisin chose strums with no harder first
  stroke (D4: *"12 sounds right, go with that. 16 sounds right as well"*). On the next phone pass,
  Tomisin found the sound good but heard a strum come in late the moment the phone was unlocked; a Debug
  probe of the scheduler traced it to fills that wait while the phone sleeps and as it wakes, and the
  look-ahead now covers the wait (D8). The fills wait in Low Power Mode; on a pass with it on and the
  fix in, they waited up to 326 ms as the phone woke and no strum came in late. Built on
  `pocket-538-guitar-chords`, which carries ADRs 0360 and 0361 with it (they were PR #519).
- **Date:** 2026-12-12
- **Amends:** ADR 0357 — D7: the guitar's notes ring 8 s, their last 2 s dying away evenly in decibels,
  where they ended at 2.5 s with a 0.3 s fade, so a chord rings through a slow bar (D6 here). The rest
  of its D7 stands: the 14 notes, the three strengths and the tuning. · ADR 0358 — D7: asleep, the
  look-ahead also covers half a second of a fill waiting, and keeps that for 3 s after the phone wakes
  (D8 here). Its three slices, the margin and the rest of its D7 stand.
- **Amended by:** ADR 0381 (2026-12-20) — **D6**: G5, B♭5 and C6 ship too, with the medium pick, for a note
  played alone above E5: 29 files, 2.8 MB, about 35 MB in memory. The band's 13, with both picks, are
  unchanged.
  ADR 0431 (2026-12-30) — **D2**: the guitar has fifteen rhythms, picked patterns and the player's own among them, some in
  other meters, and their *ands* land with the drums. **D5**: the rhythm picked is drawn on a card, and the strums aren't
  written out in letters. **D7**: Boom-chick is a bass note and then the chord; only Syncopated waits for the muted strum. How
  it strums (D4) and Reggae's 9 dB stand.
- **Relates to:** 0358 (the chords this plays: its bars, key, comp rhythms, renderer and Sound credits)
  · 0360 (the count-in the chords wait out, and the take they turn down for) · 0357 (the CC0 libraries
  and the cut) · 0218 (`ProgressionResolver`, whose shapes the guitar plays) · 0071 (the strum patterns)
  · 0353 (the band) · 0070 (nothing here grades playing)
- **Schema:** none. The sound and the guitar's rhythm are app settings, kept with the chords' loop.
- **Price:** free, as the chords are (ADR 0358; backlog, 1.7 rule 8). Not reopened here.

## Context

ADR 0358 put chords in the metronome's band, played on keys. 1.7's plan has a guitar beside the keys
(`docs/backlog.md`, *1.7: the metronome becomes a band*), and Tomisin approved its sound by ear on
2026-12-11 and 2026-12-12: Meta Steel Guitar (CC0), strummed string by string (`comparisons/guitar/05`),
with muted strums made from its own pick (`comparisons/guitar-mutes/05`).

## Decisions

### D1 — A sound beside the keys

Chords are played by the keys or the guitar, one at a time: a **Sound** choice on the Chords page. The
bars, the key, *Start from*, the level, the count-in and the take's turn-down (ADR 0360) are the same
whichever plays. A change of sound is heard from the next downbeat, the loop keeping its place, like
any other change to the chords.

### D2 — The guitar's rhythms: the comp rhythms and three strums

The guitar plays the keys' five comp rhythms (On 1, Two-feel, Charleston, Push, Mix), each strike a
down-strum, and three of the app's strum patterns (ADR 0071): Folk, Down-up eighths and Reggae
offbeat. The other two, Boom-chick and Syncopated mute, are built on the muted strum and wait for it
(D7). The keys keep their five. Each sound keeps its own rhythm, so switching back finds it as it was
left. The guitar starts on Folk.

Like the comp rhythms, the strums are 4/4 patterns: in any other meter the guitar plays On 1. Their
*ands* land where the click's do, swung when the click swings.

**Each rhythm plays about as loud as the others**, as the grooves do (ADR 0361 D7). Reggae's strokes are
all ups across the top three strings, each 6 dB under a down-strum's, so it came out about 9 dB under
the rest: it plays 9 dB up. With that, every rhythm the guitar offers sits within 1.3 dB of the others,
measured from the shipped notes over eight bars at 90 BPM.

### D3 — The app's own chord shapes

The guitar plays the shape the progression sheet would place (ADR 0218 D4): an open shape from the
library when one fits, otherwise the lowest-sitting curated grip. Not the player's saved chords. Every
chord type has a grip at every root, so every bar sounds. They use frets 0 to 13.

### D4 — How it strums

From the strumming Tomisin approved:

- **A down-strum** crosses every string the shape sounds, low to high, 11 ms apart.
- **An up-strum** crosses the top three, high to low, 9 ms apart, 6 dB quieter.
- **A comp's first strike of each chord, and an accented strum,** use Meta's harder pick; the rest its
  medium pick. A strum's first stroke is not picked harder. In Down-up it came out about 4 dB over the
  other down-strums, and the up-strum an eighth later cut it short (`guitar-banks/11`). Tomisin chose
  every stroke on the medium pick (`12`), and Folk with it (`16`; `17` is Folk as it ships), on
  2026-12-13.
- **Each string is one voice.** A string struck again stops its last note over 25 ms. A down-strum
  stops the strings the shape doesn't use, as does the first stroke of a new chord, up or down.
- **A muted strum** (`guitar-mutes/05`) stops the chord over 60 ms, then gives each string it crosses
  Meta's medium pick, choked: all the shape's strings low to high, 8 ms apart, for a muted down; the top
  four high to low, 7 ms apart, for a muted up. Two takes alternate, one a millisecond slower across the
  strings and choked a millisecond later. Every muted strum is 6 dB under a medium down-strum.
- **A muted strum goes the way the hand is going:** down on a beat, up on an *and*. (Built that way;
  heard in `guitar-banks/04`.)
- **An empty bar** stops the chord at its downbeat over 60 ms, as a hand would.

The muted strum is built as described, but no rhythm the page offers plays it (D7).

### D5 — Where it lives

- **The Chords page** gains **Sound** (Keys, Guitar) under Bars, *Start from* and Key, above Rhythm.
  Under the guitar, Rhythm lists *Comp*, the keys' five, and *Strum*: Folk, Down-up, Reggae. The
  strum picked is written out under them, `D – D U – U D U`, followed by what the symbols it uses
  mean: D down, U up, – a rest.
- **While the guitar's notes load** the page says *Getting the guitar ready…*, as it does for the keys.
- **The Chords tile** shows the keys or a guitar, and the rhythm playing.
- **Sound credits** name Meta Steel Guitar beside Meta Piano, in the same words: credited, CC0, nothing
  suggesting Meta stands behind the app.

### D6 — How the guitar ships: the cut's notes, ringing 8 s

Heard against the reference, every fret Meta recorded, in `comparisons/guitar-banks/`: the cut's notes
(`03`) sound as good as each string recorded at frets 0, 3, 6, 9 and 12 (`02`), at half the size, so
they ship.

- **13 notes, E2 to E5, three semitones apart,** each recorded on one string (ADR 0357 D7), with the
  medium and the hard pick: 26 files. The cut's G5 is left out: no shape reaches past F5, a semitone
  from E5. A note on any string plays from the nearest recording, a semitone or less away, whichever
  string it was recorded on: the open B string from the G string's B♭3.
- **Each note rings 8 s,** its last 2 s dying away evenly in decibels. Kept to 4 s, a chord struck On 1
  at 60 BPM faded before the next arrived (`guitar-banks/06`). At 8 s it rings untouched to the next
  at 40 BPM and faster. Meta's low strings are still sounding at 8 s, about 30 dB down, so the end is a
  fade rather than the recording's own.
- **2.6 MB in the app, about 33 MB in memory while the guitar plays** (the keys: 1.4 MB and 18 MB): AAC
  at 128 kbps, made by `scripts/encode-guitar.py`, with `guitar-provenance.json` tracing every file to
  the cut and the library. Each note is tuned to its name, as the cut tunes its guitar.

The per-string set would have been 60 files: 2.5 MB and 42 MB at 4 s, and about twice that at 8 s.

### D7 — The muted strums wait

Tomisin heard the muted strums in `guitar-banks/04`, and they don't sound right yet. So the page offers
no rhythm with a muted strum: Boom-chick and Syncopated mute are left off the Strum list until Tomisin
approves a muted strum by ear, recorded (the brief's four, still to record: ADR 0357 D7) or made
another way. What plays one stays built and tested (D4): the stroke going the way the hand goes, the
chord stopped over 60 ms, the two takes. A better mute changes where its sound comes from, not when it
plays or which way.

### D8 — Far enough ahead as the phone wakes

On the phone pass of 2026-12-13, playing Down-up, Tomisin heard a strum come in late the moment the
phone was unlocked. The Debug readout counted it (one late of 220), and a probe of the scheduler's fills
(`FillProbe`, Debug only) read why. The fills, which come every 10 ms awake, waited 300 to 370 ms at
times with the phone asleep and as it woke. One waited 323 ms just as the slice fell from 85 ms to 21 ms,
and the strum it placed, on the look-ahead of 100 ms the phone takes awake, came in 90 ms late. The
audio kept time: the click's clock never drifted against the engine's, and the render head moved as far
as the wait. Once, waking after a long sleep into the screenshot editor, a fill waited 1.5 s.

So the look-ahead covers a fill that waits. Asleep, it is three slices and a little more, as ADR 0358
D7 has it, and half a second on top: 768 ms at 44.1 kHz, where it was 268 ms
(`MetronomeScheduler.asleepWait`). It keeps that for 3 s of the click's time after the phone wakes, and
then falls to 100 ms (`LookAheadSlice`). Nobody can touch a sleeping phone, so the longer look-ahead
costs nothing there. A change made in the first 3 s after unlocking may take up to half a second
longer to be heard, and it still lands on a downbeat. The drums, the drone and the click ride the same
fills, so they gain the same. A wait longer than half a second, like the 1.5 s one, can still leave a
strike late, and so, at most once, can the moment the phone falls asleep (0358 D7).

The look-ahead is sized for the wait rather than the wait removed. The waits come with Low Power
Mode: on two passes with it on, one on the charger and one off it, the fills waited 236 to 370 ms as
the phone slept and woke, and once 556 ms; on one with it off, 34 ms at most within 3 s of waking
(Verification). The time is the timer lying idle, not the lock or the fill's own work (the probe splits
each wait into the three). A timer iOS may not defer (`DispatchSource`'s strict flag) would wake the
phone every 10 ms with the screen off, against the power it saves by rendering 85 ms at a time and
against what Low Power Mode is for. Filling from the audio thread's own cadence would change ADR 0325's
design. Neither is chosen here.

## Not decided here

- **Two chords in a bar**, and chord lengths other than a bar (ADR 0358 D4).
- **The guitar in other meters** beyond On 1, with the backlog's 3/4, 6/8 and 12/8 grooves.
- **The player's own strum patterns** from their exercises.
- **A muted strum that sounds right** (D7).
- **Fills that don't wait** in Low Power Mode, rather than a look-ahead that covers the wait (D8).
- **Another app in front.** With Photos in front, in Low Power Mode, the scheduler's fills were held up
  (this play's longest: the click's part of a fill 83 ms, the band's 62 ms, a wait for the lock 76 ms)
  and a strum came in 20 ms late, 7 s after the phone woke, on the 100 ms the look-ahead is awake.
  Nobody can change the band from another app, so the look-ahead could be as it is asleep whenever the
  app isn't the one in front. That might also catch the moment the phone falls asleep, if iOS says the
  app has left the front before the audio takes bigger slices. Tomisin, 2026-12-13: a follow-up, after
  this branch (`docs/backlog.md`).

## Consequences

- **The damping time moves from the renderer to each note.** One `NoteRenderer` holds a chord's key
  (0.1 s), a string stopped by another stroke (25 ms) or by the hand (60 ms), and a muted pick (a frame)
  side by side. The drums' notes carry their 30 ms the same way.
- `KeysFeed` becomes `ChordsFeed`, and the chords play from a `ChordsBank`: the keys', the guitar's, or
  both while a change of sound lands. Each sound's recordings load when it is picked with Chords on;
  a new play keeps only the one it plays.
- `ChordLoop` keeps `sound` and `guitarRhythm`, read leniently: a loop kept before the guitar reads as
  the keys and Folk, and a sound this build doesn't know reads as the keys.
- `ProgressionResolver.shape(root:quality:)` is the one place a chord's shape is chosen, for the
  progression sheet and the guitar alike.
- `GuitarRhythm.strums` is the three the page offers; Boom-chick and Syncopated stay cases of
  `GuitarRhythm`, played by the tests. `GuitarRhythm.level` plays Reggae 9 dB up (D2).
- `ChordSchedule.ringSeconds` rises from 7 s to 9 s: a note is let go only once it has rung out, and
  the guitar's 8 s last 8.5 s played a semitone down.
- `scripts/cut-sounds.py` keeps the guitar's notes 8 s (amending ADR 0357 D7), and
  `scripts/encode-guitar.py` ships 26 of them in `Pocket/Resources/Guitar/`. The app grows by 2.6 MB.
- The manual's metronome page and its reference gain Sound and the guitar's rhythms; Sound credits
  gain Meta Steel Guitar.
- `MetronomeScheduler.horizonFrames` adds `asleepWait` while the slice says the phone is asleep (40 ms
  or longer), and `LookAheadSlice` keeps the asleep slice for 3 s after it wakes (D8). The Debug readout
  on the Chords page gains the fills' readings from `FillProbe`: the longest waits, split, and the latest
  late strikes with what their fills saw. `ChordSchedule.latestLateness` says how late the latest was.

## Verification

Built and checked on the simulator on 2026-12-12 and 13: the iPhone 17 (iOS 26.5), and for the UI tests
also the iPhone 16 Pro on iOS 18.5, which CI runs. Heard on Tomisin's phone on 2026-12-13, in a Debug
build (below); before that, rendered by the app's own renderer from the shipped notes, in
`comparisons/guitar-banks/07` to `10`.

- **Unit tests.** PocketLogic: 5,609 tests, 0 failures. `GuitarStrummingTests` (17) holds the rhythms
  the page offers and the two it holds back, their strokes written out and what the symbols mean, each
  sound keeping its own rhythm, the settings kept and read leniently, the shapes (open where one fits,
  otherwise the lowest grip, every type at every root on frets 0 to 13), each stroke's strings, order,
  gaps and level, the mute's direction, the 13 notes' names and picks, and the nearest recording, a
  semitone or less away, the lower of two as near. `ChordScheduleGuitarTests` (17) runs the schedule on
  a toy clock: comps, strums, mutes, accents, Down-up's every eighth on the medium pick, another meter,
  an empty bar, a stop, a change of sound, a sound still loading, and the notes handed to the audio
  thread. `GuitarRenderTests` (3) uses the
  shipped notes: the 26 files load at the length their provenance gives, and the longest, 8 s, ends
  before the schedule lets a note go even played a semitone down, as the keys' longest does; every
  rhythm is within 2 LU of the keys' Two-feel, Folk within 1; and a change of sound loads its notes
  beside the other's, the next play keeping only its own. `KeysRenderTests`, `DrumRenderTests` and
  `ChordScheduleTests` play the shared renderer and schedule with each note's own damp and the longer
  ring. `ChordScheduleWakeTests` (4) plays the phone's own timeline (D8): 44.1 kHz, slices of 941 frames
  awake and 3,764 asleep, a fill every 10 ms but for the five waits the probe read. At five tempos, for
  four of the keys' comps and the guitar's three strums, no strike is late after the moment the phone
  falls asleep, and at most one in all, where three slices alone leave more than five late as the phone
  wakes and more than five asleep. It pins the hold's 3 s to the frame, and the look-ahead either side of
  40 ms.
- **How loud** (BS.1770, eight bars of I–V–vi–IV in G at 90 BPM, from the shipped notes): the keys'
  Two-feel −26.4 LUFS; the guitar's Folk −26.8, its other rhythms between −27.1 and −25.8, and Reggae
  −26.3 once turned up 9 dB (−35.3 before). Before the strums lost their harder first stroke (D4),
  Folk was −25.5 and Down-up −24.9.
- **Each new test fails when what it guards is broken.** 36 mutants, each caught by the test aimed at
  it, read from the log by name and line (the six of D8 on the code as it stands, the rest before D8):
  - The strokes, six: a down-strum crossed high to low; a mute going against the hand; an up-strum
    3 dB down rather than 6; a string not stopped when struck again; a muted strum that doesn't stop
    the chord; every up-mute the same take.
  - When and how hard, six: every comp strike hard; a strum played in 3/4; an accent not picked
    hard; a strum's first stroke picked hard again; the old sound stopped a frame after the new one
    starts; a sound still loading struck anyway.
  - The shapes and the notes, seven: the barre grip where an open shape fits; a muted take choked half
    as fast; the hard pick read from the medium notes, in the bank and, separately, in the notes handed
    to the audio thread; a mute at a struck string's level; a tie going to the higher note; a G5
    expected in the bank.
  - The settings and the page, four: the two sounds' rhythms swapped; a loop kept with no sound read as
    the guitar; a strum's legend naming a symbol it doesn't use; a muted strum offered.
  - Loading, level and ring, seven: a change of sound loading nothing; a new play keeping the other
    sound's notes; Reggae not turned up; the guitar 6 dB louder; a note let go at 7 s; and, in
    `ChordScheduleTests`, a rung-out note let go a frame early, and a frame late.
  - The look-ahead as the phone wakes (D8), six: no hold after waking; the hold a frame longer; a hold
    of 1 s; nothing for a fill that waits; the wait covered awake too; asleep only past 40 ms. The first
    and the fourth leave strikes late on the phone's timeline; the others are caught where they move the
    hold's end, the look-ahead awake or the line at 40 ms.
- **UI tests.** `MetronomeChordsUITests` (3) and `MetronomeGrooveUITests` (1) pass on iOS 26.5 and
  iOS 18.5: Sound picks the guitar, Comp and Strum show, Reggae is marked and written out, the tile says
  it, and back on the keys the strums go. `MetronomeTakeUITests` and `KeyboardDismissUITests`, which
  flip a switch the same way, pass too. On iOS 18.5 that takes the switch helper's fix from PR #519's
  full UI run: there, a tap 95 % across a List row's switch missed it, so the helper taps the switch's
  own control. The guitar's page and the tile were looked at in screenshots on both.
- **On the phone** (2026-12-13, Debug, Down-up, several rounds of locking and unlocking each). Tomisin
  found the sound good, and heard a strum come in late the moment the phone was unlocked.
  - With the probe, in Low Power Mode, on the charger: the fills waited 300 to 370 ms asleep and waking,
    and one of 323 ms, as the phone woke, placed a strike 90 ms late (D8).
  - With the fix, Low Power Mode off: one strike late of 288, by 36 ms, in the moment the phone fell
    asleep (0358 D7), and none on waking; the look-ahead read 768 ms with the phone just unlocked, then
    100 ms. But no fill waited longer than 34 ms within 3 s of waking, so the fix had nothing to cover.
    Once, the scheduler was held up for a tenth of a second (the band's part of a fill took 93 ms, and a
    fill waited 47 ms for the lock); the audio played on, and no strike was late.
  - With the fix, in Low Power Mode, off the charger: the fills waited 236, 245, 323 and 326 ms as the
    phone woke, and once 556 ms, and no strum came in late on waking; one strike late of 352, by 84 ms,
    in the moment the phone fell asleep (0358 D7). Then, with Photos in front, one more, 20 ms late
    (Not decided here).
- **Lint** (`--strict`) and `scripts/check-manual.py` pass.
- **Heard by Tomisin, 2026-12-29, and right:** at 60 BPM a chord struck once a bar rings until the next one, and Reggae is about as loud
  as Folk.
