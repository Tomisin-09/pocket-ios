# ADR 0404 — Puzzles keep to their settings, a neck you can press, and three about scales

- **Status:** Accepted 2026-12-25. Tomisin played the puzzles for a while and asked for six things. I answered with the cause
  of each and a page to try the answers on (*Puzzle changes to try*, private). They chose from it, and asked for all of it to
  be built and merged. Their words, by where each is decided:
  - D1: *"in find the note, when you select either one string or every place and specify s fret range, some questions still
    come outside these settings"*, and *"I'd want to ensure that whatever settings are applied are adhered to for all
    exercises"*.
  - D2: *"I'm a little concerned that the frets are too small to select properly on iphone"*, and of a lit string *"it's not
    always clear what it's meant to be, is there a way to make it more conspicuous?"* From the page: *"Fitted to the frets you
    set"* and *"The new look"*.
  - D3: *"it would be nice to mix and match between one string and every place"*.
  - D4: *"Its own chip"*.
  - D5: *"for chord tones, i'd also like to include suspended chords (sus2, sus4). in future updates i'd like to explore
    including more complex jazz chords maybe?"*
  - D6: *"are there any puzzles we could include involving scales and modes maybe?"* From the page: *"Which scale?, Make the
    mode, Finish the scale"*.
  - D7: *"Maybe we can offer a full screen version?"* How it works is mine, and so are the points under *Decided while
    building*: **open for Tomisin to change**.
- **Date:** 2026-12-25
- **Amends:** ADR 0378 — **D2**: fourteen puzzles in four groups, not eight in three; the chord puzzles' kinds are a chip each and
  include sus2 and sus4 (D5 here); Two notes asks for the same note only where its chip is on (D4). **D4**: what's lit, and how
  a fret is tapped (D2). **D5**: a missed question waits while the settings wouldn't ask it (D1). · ADR 0379 — **D1**: options that
  leave no note still ask along the whole of the strings, and that's one choice of them all (D1 here). **D4**: Find the note asks
  *Both* ways too (D3), and a fret outside the frets set never counts (D1). **D7**: the other thirteen are the plan. · ADR 0380 —
  **D4**: the skills the three new puzzles serve when saved (D6). · ADR 0042 — *Full screen* turns a round on its side (D7). Every
  other screen keeps its policy.
- **Relates to:** 0403 (the scale boxes the new puzzles draw) · 0382 D2 (layout follows the window's size) · 0226 D4 (the
  counted claim on landscape) · 0313 (the triads, which stay as they are) · 0094 T3 (nothing here is a score).
- **Schema:** none. The settings are one stored value, and every new key reads forgivingly (Consequences).

## Context

**The strays were missed questions.** Every new question was already drawn from the settings. But a round brings back up to five
that were missed before, and those came back as they'd been asked, whatever the settings had become since: miss a G at the 12th
fret with the whole neck set, choose frets 3 to 8, and the G at 12 came back. In a round of ten that's up to half of it. Two
smaller ways out were found while looking: Find the note took a tap anywhere on the string as an answer, and Two notes asked for
the same note whatever intervals were picked.

**The frets were small because the neck always showed all of them.** On an iPhone 17 a fret of thirteen is about 26 points wide
and a string 24 high. Apple asks for 44 for a tap.

## Decision

| # | Decision |
|---|---|
| **D1** | **A round keeps to its settings, in every puzzle.** A missed question comes back only where the settings as they are now would ask it, and it's asked as they ask it: their answers, their spelling, their way of playing. Until then it waits, still kept. It's the same question whatever it was set to when it was missed, so getting it right once is enough. A fret outside the frets and strings set is never right or wrong: a tap there plays its note. The rule holds for a saved round too. One choice of every one there is leaves nothing to ask, *Only sharps and flats* on *The dots* of the D string alone, and a round then asks along that whole string, as the settings say it will (0379 D1). *Hide 3* still hides two of a three-chord progression, whose first chord is always heard (0378 D2). |
| **D2** | **The neck is fitted to the frets you set, and you press it.** It shows only the frets set, with rows 48 points high, so six frets are about 60 points wide each and the frets of a hand's span are as wide as a finger. **Press** and the fret lights, with its number in a bubble above the finger; **slide** to correct it; **lift** to answer; slide off the neck to let go of it. Where one string is asked, the whole column counts, so a finger on the next string is still an answer on the right fret. Where the answer can be is **lit**: it stands on a pink wash with a bright outline, its strings in pink and their names in pink tabs, and the rest of the neck dims. When the answer shows, nothing is lit, and the neck opens out to the note it was found from when that's within four frets. |
| **D3** | ***Ask for* has a third choice, *Both***: one string and every place, half and half, never the same note twice running. |
| **D4** | **The same note is a chip of its own in Two notes**, on to start and in *Every interval*. A list kept before this reads it as on only where every interval was picked, since with some picked it was the question nobody had asked for. |
| **D5** | **The kinds of chord are a chip each**, seven of them: major, minor, 7, maj7, m7, **sus2** and **sus4**, each with its tones under its name, and *Major, minor · Sevenths · Suspended · All* pick a few at once. In Chord tones, Chord tones by ear and Which chord?, which needs two at least. A sus answer says what its 2nd or 4th does: *Asus4: the 4th stands in for the 3rd, and wants to fall to it.* The ten shapes are the band's, on the roots where they sit as low as the others. The two chord-tone puzzles still start on the five they had. **9ths, 13ths and altered chords can join this list as chips** when Tomisin wants them: the shapes are there, and the names, the chip rows and the number of tones a neck can show are what's left to settle. |
| **D6** | **Three scale puzzles, in a group of their own between Intervals and Progressions, on the plan.** **Which scale?** plays a root and a scale climbing an octave over it: which is it? Major and its modes, starting on major, natural minor, Dorian and Mixolydian. The answer gives its degrees and what sets it apart, *Natural Minor with the 6th a fret higher*, and every scale's button plays on the same root. **Make the mode** draws a scale you know and names a mode of the same root: tap the one note that changes, anywhere it is. It then moves, and the two scales play. **Finish the scale** leaves three notes out of a shape: tap where they go. A fret that isn't in the scale is struck; a note of the scale that the shape has on the next string only plays. The two on the neck draw *Most common* shapes, or *All five*. The shapes are the app's own (ADR 0403), and the keys are those whose notes have plain names. Saved, they work on *Modes*, *Major / natural-minor scales*, *Pentatonic scales* and *Relative pitch / interval recognition*. |
| **D7** | **A round can go *Full screen*, and never has to.** On an iPhone a button in the round's bar turns the round on its side, where a neck is twice as wide: thirteen frets are about 50 points each. It holds the phone's screen on its side whichever way the phone is held, its rotation lock on or off, for every question of the round and its end, and the choice is remembered. The same button turns it back. An iPad has no such button, as its window already turns with it. |

## Decided while building

- **Nothing is lit where everything would be.** With the whole neck in play the wash says nothing, so it isn't drawn.
- **On its side a round is laid out for a wide, short window**: the question is one row at the top, and the answers are beside what's
  asked rather than under it. A neck question gives the neck the whole width, and its button moves into the top row.
  What's asked keeps its half once it's answered: Hear the gap draws its shape there, and Which scale? keeps its play button.
- **On its side the text stops growing** at the largest of the ordinary sizes. Past that, the words leave no room for the neck the
  phone was turned for: at the largest accessibility size on the smallest iPhone they pushed it off the screen. Upright it grows
  all the way, and the page scrolls.
- **On a small phone an answered neck closes up its strings** until *Next* is on the page. Rows of 48 put it under the edge of the
  smallest iPhone. While the neck waits for a tap it keeps them, and a page that still doesn't fit scrolls.
- **Numbers under every fret** up to eleven of them, and at the markers past that.
- **A tap up to 16 points off the neck** still counts for the string or fret beside it.
- **The bubble stands above the finger**, not only above the fret it means: with one string asked, the finger can be on a higher one.
- **The two chord-tone puzzles still offer the chord's own tones** (0378 D2). The page offered every tone of the kinds picked, which
  is harder, and nobody had asked for that.
- **In Finish the scale, the notes that are there play when tapped.** So does any fret, and only one outside the scale is struck.
- **A tap outside the settings plays its fret, and a slide that ends there lets go**, as one that ends off the neck does.
- **No puzzle asks the same thing twice running** while it has anything else to ask: not the same note, interval, chord, scale
  or progression. New questions keep the order they were made in, each made knowing the last, and a missed one is dropped in
  among them where it repeats neither neighbour. A round used to be shuffled at the end, which undid that.
- **The scales climb in every key.** Where a scale's most common shape hasn't the whole octave by the 12th fret, as E Dorian's
  hasn't, what's heard is taken from another of its shapes. So Which scale? asks on all twelve roots, and Make the mode always
  plays both of its scales.
- **The scale puzzles' root is the app's pink square**, as every other neck in it has, where the page had a white one.
- **VoiceOver reads each fret where an answer can be as a button**, *A string, fret 3*, so a neck is answered by a double tap and
  needs no sliding.

## Alternatives not taken

- **Every puzzle full screen, always.** Turning the phone for one question about a chord by ear is a cost for nothing, and
  fitting the neck to the frets set is what makes them big enough. It's offered for the whole neck, where it isn't.
- **Dropping a missed question the settings no longer ask.** It would lose what the player hasn't learned yet because they
  practised something else for a day.
- **A magnifier over the finger.** The bubble says which fret, which is what the finger hides.
- **Leaving the same note in every set of intervals**, since it's never wrong to know it. It's still a question outside the settings.
- **Harmonic minor, the pentatonics and the blues in Which scale?** They have other numbers of notes or a gap you can count, so
  they're told apart by that and not by their sound. They can join as chips later.

## Consequences

- **Settings and missed questions kept by an earlier build read as they were.** The three sets of chord kinds keep the words they
  were kept as, *everyPlace* is still read and written, and a missing key starts where the puzzle does. An earlier build that reads
  a value it doesn't know falls back for that one setting.
- **A round saved by an earlier build can still be edited.** It has none of the settings this adds, and that's no loss: only a
  value that reading dropped or changed makes it *read in part* (0380 D3).
- **A backup keeps its shape.** A missed question for a new puzzle is one an earlier build can't read: it keeps the row and doesn't
  ask it.
- **The words that count the puzzles** say thirteen others where they said ten, and a test counts them.
- **Anything new that asks on a neck uses `QuizNeckView`**, which has the pressing, the light and VoiceOver's buttons in one place.

## Verification

- **Every puzzle keeps to its settings.** `QuizSettingsKeptTests` draws each one under four sets of settings that share little,
  brings each set's missed questions into the others' rounds, and checks every question against the settings it was asked under.
- **Everything the scale puzzles can ask is played through**, every shape on both necks: it sounds, and it stays inside the
  recording (`QuizRangeTests`, `QuizSoundTests`).
- **A round saved by the build before is read by this one** in `QuizExerciseEditTests`, from two rounds that build's own code
  wrote, so *Edit puzzles* is still there and an edit is kept.
- **The tests can fail.** The code was broken on purpose in twenty places over three runs, and each break failed the test named for
  it: a missed question let back outside the settings, a finger well off the neck that still answered, an older round read as one from a
  newer Red Moon, a scale left silent, a round shuffled after it was made.
- 6,783 unit tests, none failing. The 28 UI tests on the puzzles and what they touch passed on an iPhone 17 simulator: a press, a
  slide off the neck, a finger on the next string, *Full screen* and back.
- **Looked at**, not only tested: all fourteen puzzles on an iPhone 17, upright and on their side; six of them in dark; nine on
  the smallest iPhone, both ways; the largest text there, both ways; and an iPad both ways round. That found *Next* under the
  edge of the smallest iPhone, and the largest text pushing a turned phone's neck off the screen.
- **A second reader**, given the code and not told what to expect, found seven faults, all put right here. Two mattered: *Make the
  mode* was silent for one or both scales in D, E♭ and E, and a round saved by an earlier build had lost *Edit puzzles*.
- **Not checked:** a finger on a real phone, *Full screen* with the rotation lock on, VoiceOver by hand, and the sus chords and the
  scales by ear.
