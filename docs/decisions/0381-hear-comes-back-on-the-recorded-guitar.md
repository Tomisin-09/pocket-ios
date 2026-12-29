# ADR 0381 — Hear comes back on the recorded guitar

- **Status:** Accepted 2026-12-20, from Tomisin's calls. On 12-18: *"With the sounds we've integrated, I
  want to bring back the hear feature"*. On 12-19, the scope: *"I'm happy to leave bass for now, tuner we
  can keep the synth and the chords hear, I'm happy to move it to guitar. Name the notes, we'll leave for
  now"*, and for the notes above E5, *"cut the three high notes first so I can listen"*. On 12-20, after
  `comparisons/guitar-banks/18` to `23`: *"happy with the long runs approach, I've listened and I like
  the new notes, happy to move forward with it."* Two things were decided while building and told to
  Tomisin the same day, for the phone to confirm or overturn: a note lets go as the next is picked (D2),
  where the listening files 22 and 23 let notes on different strings ring on; and the new notes ship with
  the medium pick alone (D6). Built on `pocket-560-hear-returns`.
- **Date:** 2026-12-20
- **Amends:** ADR 0253 — **D1** and **D3**: the exercise editors have Hear again (D1 here), and it did not
  come back as a revert. D3 expected a sample bank behind the same `ToneEngine`, still fed MIDI; the
  recorded guitar plays through the band's renderer instead, so Hear is new code over it (D5). D2 stands,
  bar the chord row (D3 here).
- **Amends:** ADR 0097 — **D4.1, D4.2, D4.4, D4.5 and D4.6**, on the guitar: a chord, a scale, an arpeggio
  and a run sound on the shipped recordings, a chord strummed down rather than as a block, through a player
  of their own rather than the shared `ToneEngine` (D1, D3, D5). The built-in tone stands for the tuner and
  for a bass chord, and D4.3's SoundFont route is no longer needed.
- **Amends:** ADR 0303 — **D1** and its table's `ToneEngine` row: Hear can sound for more than a few
  seconds and claims no lock screen; it never plays unseen instead (D4). A chord's Hear moves from that row
  to the guitar, and still stops by itself within three seconds.
- **Amends:** ADR 0357 — **D7**: two notes more, B♭5 and C6, cut with the medium pick alone and their
  recordings' own endings (D6). The brief's 14, their strengths and the tuning stand.
- **Amends:** ADR 0362 — **D6**: the app ships G5, B♭5 and C6 too, with the medium pick, for a note played
  alone above E5: 29 files, 2.8 MB, about 35 MB in memory. The band's 13, with both picks, are unchanged.
- **Amended by:** ADR 0414 (2026-12-26) — **D1**: Hear is on the exercise's own card as well, beside *Edit shape*, and one
  pass of an up-and-back run ends on the note it started from. **D3**: a chord exercise has Hear too, its chords strummed
  in turn. D2 and D4 to D7 stand.
- **Relates to:**
  - 0378 D6: the puzzles' guitar, which Hear plays through, each note levelled to a note alone's loudness.
  - 0227 D8: *Name the notes*' sounds stay withdrawn (D7).
  - 0313: a Triads run's preview pace and its Together shapes. 0336 D6 and 0341: drawn bends, lengths and
    ties. 0116: the bass neck.
  - 0323: a call, Siri or the headphones coming out cut Red Moon's sound, and nothing picks it up again.
  - 0065 and 0077: Watch, the walk that Hear starts.
- **Schema:** none. Hear stores nothing.

## Context

ADR 0253 took Hear out of the exercise editors on 2026-10-04. It played the run through the built-in
sampler tone, which next to a real guitar didn't sound close enough to be worth hearing. It was to come
back with real guitar sounds. Those are in the app now: Meta Steel Guitar's notes, cut and shipped for the
band's chords (ADRs 0357 and 0362) and played a note or a chord at a time by the puzzles (0378 D6), each
note brought to one loudness so a note alone sounds as loud as the next.

0253 D3 expected the return to be a revert: a recorded bank loaded into `ToneEngine`'s sampler, still fed
MIDI. That isn't how the recordings play. They are AAC files decoded into the band's `GuitarBank` and read
by `NoteRenderer`, a note at a rate from the nearest recording, on the band's engine or the puzzles'
(`QuizGuitar`). `ToneEngine` has no recorded voice to swap in.

Three things had no answer before:

- **The recordings stop at E5**, the high e's 12th fret, and the editors reach the 24th. Above E5 every note
  was E5 read faster, up to an octave.
- **A run can last a minute.** A two-octave scale round trip at the preview's one note a second is about
  half a minute, and *Draw your own* has no cap. ADR 0303 D1 says anything that sounds for more than a few
  seconds claims the lock screen.
- **The puzzles ring each note for its pitch's time** (1.5 s up high to 2.5 s on the low E), which Tomisin
  chose for a note alone. A run's notes are written with lengths.

## Decision

### D1 — The exercise editors have Hear again

The bar over every fretboard editor's board (Scales, Arpeggios, Triads, the warm-up and picking runs, and
*Draw your own*) reads **Hear · Watch · Display**. Hear plays one pass of the drill the board shows, at the
pace the board walks (60 BPM; a broken triad 30, ADR 0313), never the exercise's tempo. The board walks with
it from note 0, starting when the sound is heard rather than when the tap lands, since the first tap loads
the notes. The button reads **Stop** while the run plays and **Hear** again at its end.

**In Triads the bar moves under the chord line**, over the board as in the other editors. Beside the line
(0313 D8), Hear moved at every chord the walk named, as it was reached for, and at the larger text sizes
Hear and Display broke a letter to a line.

**Guitar only.** A drill on the bass neck has no Hear: the guitar bank starts at E2 and there are no bass
recordings (Tomisin, 12-19). The test is the editor's own: the neck it names notes on
(`FretboardDrill.editorOpenMidi`), so the bar needs no instrument passed in. Hear is dimmed while a drawn
drill has no notes.

### D2 — How a drill sounds

`GuitarPhrase.drill(_:bpm:)`, pure and unit-tested:

- **Each slot is picked on its beat and held for as long as it's written**, so a note sounds for as long as
  the board lights it: a half note in *Draw your own* rings through its two beats.
- **A note lets go as the next is picked on another string, over 25 ms**, as an interval's first note does
  in the puzzles, so a line of single notes never sounds like a chord. Picked again on its own string, it is
  struck again. A rest and the end of the pass let go too.
- **A tie holds the note before it on**, unpicked (0341 D4). A tie that doesn't match the note before it is
  picked.
- **A bend sounds where it lands**, the note it's named as: a recording can't be bent. A release sounds on
  its fret. Vibrato, and a hammer-on, pull-off or slide into a note, are picked like any note.
- **A slot's notes sound together, strummed down**, 11 ms a string, sharing one note's power, as a Triads run
  played Together lights its shapes (0313 D8).
- **Every note at a note alone's loudness**, from the nearest recording, as the puzzles play it.

### D3 — A chord's Hear strums on the guitar

`ChordHearButton`, on a saved chord in My chords and in the custom chord sheet, strums a guitar shape down
on the recordings, as the *Which chord?* puzzle plays the shape it shows: low to high, each string ringing
for its pitch's time, all of it gone within three seconds. **A bass shape** keeps the built-in tone, and so
does **the tuner**'s reference (Tomisin, 12-19).

### D4 — Hear never plays on unseen

No lock-screen claim. A run stops, and nothing starts it again, when:

- its button is tapped again (Stop);
- the editor closes, or its board scrolls off the screen;
- the app goes to the background, which includes the phone locking;
- Red Moon's sound is cut from outside: a call, Siri, the headphones taken out (0323);
- Watch restarts the walk, or the drill changes, so the board never walks one thing while another plays.

The guitar opens on the first tap, never as the editor appears: opening takes the sound from the player's
music, and a screen that's only looked at shouldn't. It keeps the notes until the screen goes, so the next
tap plays at once.

### D5 — The player is the puzzles' guitar

`HearPlayer` plays through a `QuizGuitar` of its own (0378 D6): its own small engine, the phrase placed
whole on the audio thread's timeline, the notes handed over by the band's `NotesFeed` and rendered by its
`NoteRenderer`. A note Hear holds rings until a lift stops it (`GuitarPhrase.Pick.held`). The walk starts
from `QuizGuitar.heard(_:)`, when the placed phrase starts to be heard. Each surface has its own player,
closed as it goes; the bar holds the editors' one, outside the two layouts its row measures.

### D6 — Three notes above E5

**G5, B♭5 and C6**, the high e's 15th, 18th and 20th frets, ship with the medium pick, the one a note alone
plays with. Up to C♯6 every spot on the neck plays from a recording a semitone or less away. Meta recorded
the high e no higher than C6, so frets 21 to 24 read C6 one to four semitones faster.

- **B♭5 and C6 are new to the cut**, with their recordings' own endings. The cut's 2 s fade would have
  started 0.41 s into C6's 2.4 s, inside the time it rings. Both die away to −72 dB by themselves. G5 was cut
  with the brief's 14.
- **The medium pick alone.** Cut with the hard picks, C6's would have been the set's loudest peak, and the
  guitar's set gain would have moved from +5.97 to +5.67 dB, changing the level of all 26 files the band
  plays. Without them the 177 files already cut come out byte-identical.
- **Measured as the app decodes them**: G5 −24.6, B♭5 −23.2, C6 −17.8 LUFS at their loudest 400 ms, so each
  note alone lands at −23 like the rest. Every note from E2 to E6 is held to within 0.5 LU of it.

Tomisin heard them in `comparisons/guitar-banks/18` to `23` (12-19): *"I like the new notes"*.

### D7 — Not decided here

*Name the notes*' *Hear it, then mine* and its sound when an answer is picked (0227 D8) stay out: *"Name the
notes, we'll leave for now"*. Hear for the bass waits for bass recordings.

## Rejected

- **The revert 0253 D3 expected.** There is no recorded voice behind `ToneEngine` to restore it onto, and the
  recordings already have a player built for a phrase at a time.
- **A lock-screen claim** (0303 D1 as written). Hear is a preview you watch, the board walking with it;
  there's nothing to do with it from the lock screen. Stopping when the app goes is simpler and leaves no
  sound playing that the player can't see.
- **Letting a note ring on under the next**, as files 22 and 23 did. A line of notes would blur into chords,
  and the board lights one at a time. Open to the phone: one line changes it.
- **Ringing each note for its pitch's time**, the puzzles' rule. A note written long, or tied, would die
  before the board moved on.
- **Opening the guitar as the editor opens.** It would take the sound from the player's music on every
  editor opened, and hold 35 MB for a button that may not be tapped.
- **The hard picks of the three, and C♯6.** The first moves every shipped file's level; the second Meta
  didn't record.
- **Hear for the bass from the guitar's notes.** Its notes sit an octave below E2, the lowest recording.

## Consequences

- The editors' bar has three items again. With the default settings, *Watch* is hidden (the board already
  walks), so it reads **Hear** and **Display**. Figures of the five editors go on the reshoot list.
- The manual's *New exercise* page says what Hear plays, and the chord pages that Hear strums a guitar.
- The bank is 2.8 MB in the app (2.6 before) and about 35 MB in memory while something plays it (33).
- **Heard by Tomisin, 2026-12-29, all working:** a drawn run with a long note and two tied, a scale, a Triads run both ways, a scale high
  up the neck, and one of their chords; and leaving the screen stops it. Still owed on the phone: that a call and locking it each stop a
  run, and VoiceOver on *Hear the run* and *Stop*, which is for the accessibility review (`docs/backlog.md`).

## Verification

- `GuitarPhraseDrillTests`: a slot's pick, hold and letting go; rests and ties; bends; Together; lengths;
  the bass neck; the pace and the pass's end; a chord's Hear gone within three seconds.
- `ExerciseInstrumentUITests`: Hear over a guitar scale's board, none over a bass one's.
  `InterruptionUITests.testACallStopsHear`: a call stops a run under way.
- `QuizGuitarScoreTests`: a held note rings until its string is struck again or let go, past its pitch's
  time.
- `QuizGuitarRenderTests`, `GuitarRenderTests` and `GuitarStrummingTests`: the shipped notes load (16
  medium, 13 hard), every spot to the 24th fret plays from the nearest recording, and every note alone from
  E2 to E6 hits within 0.5 LU of −23 LUFS and peaks under −1 dBFS.
- `scripts/cut-sounds.py` and `scripts/encode-guitar.py`, run again: 177 cut files and 26 shipped files
  byte-identical, and the new strengths check fails on a soft pick for B♭5 or a missing hard pick for G5.
