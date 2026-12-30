# ADR 0390 — The producer's grooves come in from MIDI files

- **Status:** Accepted 2026-12-24. Built after Tomisin's *"I'm still waiting for the grooves from the producer but we'd need to
  to factor this work"*, on `pocket-587-ready-for-the-producers-grooves`, with no groove from the producer in it yet: Rock and
  Jazz still play, note for note as they did. They marked the two calls put to them *Fine*: which kick each groove uses, and
  that a ramp started over a playing click doesn't move a two-bar groove.
- **Date:** 2026-12-24
- **Amends:** ADR 0361 — **D1**: a groove can have sixteenths and be two bars long. **D2**: a groove can have a swing of its
  own, heard where the click plays none of its notes, and a 12/8 groove plays in 4/4 too. **D8**'s rule, that only the hits
  the grooves use ship, stands. Rock and Jazz, their trims and the rest are unchanged.
- **Amended by:** ADR 0425 (2026-12-29) — the files came, and all eighteen grooves are in. **D1**: a groove can have notes twice
  as quick as a sixteenth, and there are two toms. **D5**: the manifest is the app's whole list, with Jazz in it by
  name. **D7**: only Rock took over a stand-in. Two of its *Not decided here* are settled there. The rest stands.
- **Amended by:** ADR 0426 (2026-12-29) — **D5**: the script reads a groove's fill from a file of its own.
- **Builds on:** ADR 0389 (a groove keeps its name, and rests where it can't play)
- **Relates to:** ADR 0357 (the recorded kit, and which kick is whose), ADR 0326 (the click's subdivisions and swing),
  ADR 0358 (the chords' *ands*), ADR 0356 (what a file may say)
- **Schema:** none.

## Context

The Groove page has two stand-ins, Rock and Jazz, written by hand as tables of hits (ADR 0361). A producer is making twelve
to replace them: Rock, Funk, R&B, Boom bap, Lo-fi, Afrobeats, Jazz, Bossa nova, Slow blues, Shuffle, Ballad and Jazz waltz.
They'll arrive as MIDI files, one or two bars each, straight, with the swing written beside them.

Today's table can't hold them. It has places for the beat, the *and* and the triplets, and most of the twelve need
sixteenths. It's one bar long, and some of theirs are two. It has no clap, shaker, open hi-hat or ride bell. And nothing
turns a MIDI file into a table, so every groove would be copied out by hand, a hit at a time.

## Decision

**D1. A groove can have sixteenths, two bars and four more pieces.** The clap, the shaker, the open hi-hat and the ride's
bell. An open hi-hat is stopped by a closed stroke or the foot, as the real one is. A written groove is laid out a row to a
drum, `DrumLane(.snare, per: 4, "---- h--s ---- h---")`, so it can be read against a drum tab.

**D2. Where the click plays a note, the drums land on it. Where it doesn't, the groove keeps its own swing.** Two things can
swing: the click, which the player sets, and the groove, as its maker wrote it. Were each to go its own way they'd sound a
hair apart, like a bad drummer.

| The click plays | A groove with sixteenths | A groove whose smallest notes are eighths |
|---|---|---|
| Nothing between beats, or triplets | swings its sixteenths; its *ands* stay halfway | swings its *ands* |
| Eighths | its *ands* are the click's; its sixteenths swing inside each half | its *ands* are the click's |
| Sixteenths | on the click's | on the click's |

A triplet plays as written whatever the swing, as before. So a groove that should always swing is written in triplets, as
Jazz is. The click's notes count whether or not the click can be heard.

**D3. A groove plays in its own meter, and a 12/8 groove plays in 4/4 as well**, its eighths becoming the triplets of four
beats: the same drums at the same moments. A shuffle counted in twelve would have to stop at a tempo of 100. One that goes
between 12/8's eighths stays in 12/8.

**D4. The bars are counted from the play's first bar, or the first after the count-in it opened with**, and from the first of
a new meter. So a two-bar groove comes out of a one-bar count-in at its beginning. They're counted whether or not the drums
are on, so a groove turned on or changed while the metronome plays comes in where the music is, as the chords do. A ramp
started while the click plays counts in over the music, and that moves neither.

**D5. A script reads the producer's MIDI files and writes the tables**, `scripts/grooves-from-midi.py`, with what each file
is in `scripts/grooves.json`: its title, meter, tempo range, kick, swing and trim. It writes Swift
(`DrumGroove+Written.swift`), so the compiler checks it and there's nothing to load on the phone. It refuses a file with
every reason at once, by bar and beat, and writes nothing unless every file passes: a note off the grid, swing already
played in, a drum it can't play, the wrong length, meter or tempo, a loudness it would have to guess. CI and the pre-push
hook run its tests, then check that the generated file is what the script would write.

A second generated file, in the tests, is what it makes of four small grooves: Rock, Jazz, a 12/8 blues, and two bars with a
clap and a shaker. So what it writes is compiled and played by the tests now, without waiting for the producer.

**D6. The producer's files stay out of the repo, which is public**, and the recordings for the four new pieces ship with the
first groove that uses them. Nothing plays them yet, so shipping them now would be weight for nothing. The script names the
recordings a groove needs and the app lacks.

**D7. A producer's groove takes over the stand-in of the same name.** So a preset saved with Rock plays the new Rock.

## Not decided here

- **Whether the chords follow a groove's own swing.** They keep to the click's, as they do beside Jazz now (ADR 0358 D2 left
  it open). It can only be heard over a groove whose *ands* swing by themselves, and there's none yet.
- **Chords switched on over a two-bar groove.** They begin their loop at the next downbeat, whichever of its two bars the
  groove is on. Nothing can show it until a two-bar groove ships. *Settled by 0425 D6: the groove starts over there.*
- **Which kick the bossa nova and the jazz waltz use.** The manifest has Virtuosity's own, as ADR 0357 D4 proposed. *Settled by
  0425: it's Virtuosity's for both.*

## Consequences

- Nothing sounds different until a file arrives. `DrumScheduleTests`, which holds Rock and Jazz hit by hit, wasn't edited.
- When one does: put it in `~/Documents/redmoon-sound-sources/grooves/`, fill in its swing and detail in the manifest, run
  the script, and listen. A table that passes every check can still feel wrong, and only an ear finds that.
- Both generated files say what they were made from, so an edit by hand fails the check.
- The terms with the producer have to cover the patterns being published, in the app and in its public source. *He agreed in writing on
  2026-12-30 to full creative use of them: 0425 D4.*
