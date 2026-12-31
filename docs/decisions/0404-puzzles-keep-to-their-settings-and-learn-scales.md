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
    building*. **Four of those choices were put to Tomisin on 2026-12-25, and they said *Fine* to each:** a question missed comes
    back even when it's got right later in the round, the chord-tone puzzles offer only the chord's own tones, I–V–IV can be
    right in *Which progression?*, and *Full screen* stays on for the next rounds. The rest are still theirs to change.
- **Date:** 2026-12-25
- **Amends:** ADR 0378 — **D2**: fourteen puzzles in four groups, not eight in three; the chord puzzles' kinds are a chip each and
  include sus2 and sus4 (D5 here); Two notes asks for the same note only where its chip is on (D4); Hear the gap offers the same
  answers whichever is right, and can ask an interval twice running; I–V–IV can be right in Which progression? (*Decided
  while building*). **D4**: what's lit, and how a fret is tapped (D2). **D5**: a missed question waits while the settings
  wouldn't ask it (D1), and one got right later in the same round still comes back (*Decided while building*). · ADR 0379 — **D1**: options that leave no note still ask along the whole of the strings, and that's one
  choice of them all (D1 here). **D3**: the words under a slow answer, and when the first question's clock starts (*Decided while
  building*). **D4**: Find the note asks *Both* ways too (D3), and a fret outside the frets set never counts (D1). **D5**: Which
  chord? asks about the suspended kinds (D5 here), and draws the kind before the chord (*Decided while building*). **D7**: the
  other thirteen are the plan. · ADR 0380 — **D4**: the skills the three new puzzles serve when saved (D6). · ADR 0042 — *Full
  screen* turns a round on its side (D7). Every other screen keeps its policy.
- **Amended by:** ADR 0418 (2026-12-27) — **D6**: in Which scale? an organ holds the root under the scale, where the guitar plucked it.
  Since 2026-12-28 Make the mode's has one too (0418 D7). The rest stands.
- **Amended by:** ADR 0422 (2026-12-28) — **D6**: Make the mode can start from major, Finish the scale can ask about the four modes and
  plays over an organ, and the notes on both can be marked by interval.
- **Amended by:** ADR 0434 (2026-12-31) — **D6**: fifteen puzzles in four groups, with *Stay in position* in the Fretboard's.
- **Amended by:** ADR 0436 (2026-12-31) — **D6**: sixteen puzzles, and the Scales group has a fourth, *Chords in the scale*.
- **Relates to:** 0403 (the scale boxes the new puzzles draw) · 0382 D2 (layout follows the window's size) · 0226 D4 (the
  counted claim on landscape) · 0313 (the triads, which stay as they are) · 0094 T3 (nothing here is a score) · 0050 (the screen kept awake).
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
| **D2** | **The neck is fitted to the frets you set, and you press it.** It shows only the frets set, with rows 48 points high. On an iPhone 17 six frets are about 60 points wide each and eight about 44; on the smallest iPhone, 54 and 40. **Press** and the fret lights, with its number in a bubble above the finger; **slide** to correct it; **lift** to answer; slide off the neck to let go of it. Where one string is asked, the whole column counts, so a finger on any string is an answer on that fret of the string asked. Two places are left out, the root in Two notes and, in its *Move*, the fret the note starts on: a tap there plays it. Where the answer can be is **lit**: it stands on a pink wash with a bright outline, its strings in pink and their names in pink tabs, and the rest of the neck dims. When the answer shows, nothing is lit, and the neck opens out to the note it was found from when that's within four frets. |
| **D3** | ***Ask for* has a third choice, *Both***: one string and every place, turn about but for those that come back, and never the same note twice running while there's another. |
| **D4** | **The same note is a chip of its own in Two notes**, on to start and in *Every interval*. A list kept before this reads it as on only where every interval was picked, since with some picked it was the question nobody had asked for. |
| **D5** | **The kinds of chord are a chip each**, seven of them: major, minor, 7, maj7, m7, **sus2** and **sus4**, each with its tones under its name, and *Major, minor · Sevenths · Suspended · All* pick a few at once. In Chord tones, Chord tones by ear and Which chord?, which needs two at least. A sus answer says what its 2nd or 4th does: *Asus4: the 4th stands in for the 3rd, and wants to fall to it.* The ten shapes are the band's, on the roots where they sit as low as the others. The two chord-tone puzzles still start on the five they had. **9ths, 13ths and altered chords can join this list as chips** when Tomisin wants them: the shapes are there, and the names, the chip rows and the number of tones a neck can show are what's left to settle. |
| **D6** | **Three scale puzzles, in a group of their own between Intervals and Progressions, on the plan.** **Which scale?** plays a root and a scale climbing an octave over it: which is it? Major and its modes, starting on major, natural minor, Dorian and Mixolydian. The answer gives its degrees and what sets it apart, *Natural Minor with the 6th a fret higher*, and every scale's button plays on the same root. **Make the mode** draws a scale you know and names a mode of the same root: tap the one note that changes, anywhere it is. It then moves, and the two scales play. **Finish the scale** leaves three notes out of a shape: tap where they go. A fret that isn't in the scale is struck; a note of the scale that the shape has on the next string only plays. The two on the neck draw *Most common* shapes, or *All five*. The shapes are the app's own (ADR 0403), and the keys are those whose notes have plain names. Saved, they work on *Modes*, *Major / natural-minor scales*, *Pentatonic scales* and *Relative pitch / interval recognition*. |
| **D7** | **A round can go *Full screen*, and never has to.** On an iPhone a button in the round's bar turns the round on its side, where a neck you answer on is twice as wide: thirteen frets are about 50 points each. It holds the phone's screen on its side whichever way the phone is held, its rotation lock on or off, for every question of the round and its end, and the choice is remembered. The same button turns it back. An iPad has no such button, as its window already turns with it. |

## Decided while building

- **Nothing is lit where everything would be.** With the whole neck in play the wash says nothing, so it isn't drawn.
- **On its side a round is laid out for a wide, short window**: the question is one row at the top, and the answers are beside what's
  asked rather than under it. A neck question gives the neck the whole width, and its button moves into the top row.
  What's asked keeps its half once it's answered: Hear the gap draws its shape there, and Which scale? keeps its play button.
  Which scale?'s line about its chips has no room, so its degrees say the root: *On A: R 2 3 4 5 6 7.*
- **On its side the text stops growing** at the largest of the ordinary sizes. Past that, the words leave no room for the neck the
  phone was turned for: at the largest accessibility size on the smallest iPhone they pushed it off the screen. Upright it grows
  all the way, and the page scrolls.
- **On a small phone an answered neck closes up its strings**, to 28 points at the least, until *Next* is on the page. Rows of 48
  put it under the edge of the smallest iPhone. A neck that's waiting for a tap closes them no further than 36, which that phone
  needs with *Display Zoom* on. A page that still doesn't fit scrolls.
- **Numbers under every fret** up to eleven of them, and at the markers past that.
- **A tap up to 16 points off the neck** still counts for the string or fret beside it.
- **The bubble stands above the finger**, not only above the fret it means: with one string asked, the finger can be on a higher one.
- **The two chord-tone puzzles still offer the chord's own tones** (0378 D2). The page offered every tone of the kinds picked, which
  is harder, and nobody had asked for that.
- **In Finish the scale, the notes that are there play when tapped.** So does any fret, and only one outside the scale is struck.
- **A tap outside the settings plays its fret, and a slide that ends there lets go**, as one that ends off the neck does.
- **No puzzle asks the very same question twice running** while it has another to ask. Where a question says what it's about,
  the next is about something else too: the note to find, the chord, the mode to make, the scale to finish, the progression to
  fill, the number in its key. New questions keep the order they were made in, each made knowing the last, and a missed one is
  dropped in among them where it's least like its neighbours. A round used to be shuffled at the end, which undid that.
- **Where that would be the answer, it can come twice running.** In Hear the gap, Which chord?, Which scale? and Which
  progression? the last answer is as likely as any other to be the next. The first draft of this left it out, so with two
  intervals or two scales picked a round went A, B, A, B, and could be answered without listening. What never comes twice running
  there is the start, its first note, its root or its key: since the very same question doesn't, hearing the same start again
  would say that the answer has changed.
- **Each answer is as likely as the others.** The kind of chord is drawn before the chord, since there are more major shapes than
  minor ones, and the ringed tone before the shape, since most shapes have two or three roots and one 3rd. With one kind picked,
  the same string can be ringed again late in a long round: while it couldn't, the rarer tones ran out and the last answers were
  mostly the root. In Which scale? no new question has a root again until all twelve have been: one that only came back with
  another scale gave that one away. What's left is Which chord?'s root. With major and minor picked, a chord on C is always the
  major one, for a player who can tell it's a C.
- **I–V–IV can be right in Which progression?** In the mockup it was only there as a fourth beside the three-chord ones, so
  anybody who noticed had three to choose from.
- **Hear the gap offers the same answers all round**: the intervals picked, and while they're fewer than four, the nearest to
  them as well. Four drawn around the right one gave it away by what was beside it. Two notes' four are still drawn around it: there
  the two notes are on the neck to read.
- **For a moment after something new shows, taps are let go**: 0.35 s, and 0.6 s as a round turns, however long the phone took to
  show it. The second tap of a double tap
  lands on whatever has come up under the finger. On its side *Next* is over frets that answer. In Fill the gaps *Hear yours* comes
  up where *Check* was, and would play the player's wrong chords over the right ones. At the end *See the round* is over *Another
  round* and *Done*, and in a saved round *Done* is over the *Finish* that leaves it unrated.
- ***Next* counts at once where it comes up clear of the finger**: upright, after a chip or a fret, so a player who goes straight on
  isn't held up. It waits after *Check* and *Show the rest*, which were where it is now, on its side, and where the page scrolls or
  its strings closed up.
- **On its side the round's two buttons change ends**, so the × isn't in the corner that turned the round: a second tap there
  closed the round, which keeps nothing. With the top of the phone to the left, *Full screen* is in that very corner.
- **A question that's back says *From an earlier round***, where it said *From last round*. Under D1 it can have waited for many. A
  slow answer *comes back in a later round*, for the same reason, and it's one the player got right, so the label doesn't say
  *missed*.
- **One missed and then got right in the same round still comes back.** The list at the end has it, under *These come back
  sooner*, and it used to be gone.
- **The first question's slow clock starts once it can be read** (0379 D3), as every other question's does, not at Start.
- **A round's guitar stops when Red Moon leaves the screen, and when a call or Siri takes the sound.** Left running, it kept Red
  Moon running too, behind a locked phone. It starts again with the next sound asked for and not as Red Moon comes back, so music
  you've put on since goes on until then. And where iOS won't start it, as during a call, the next sound tries again. A round used
  to stay silent to its end.
- **The screen stays awake in a round**, as it does wherever else you practise (0050): a question can take a while to work out.
- **Where a neck's page scrolls, a slide scrolls it**, and a tap answers, with no bubble. That's with large text, where the page is
  taller than the phone: the accessibility sizes on most, and a step or two over the usual one on the smallest with *Display Zoom*
  on. A swipe down it used to answer.
- **The scales climb in every key.** Where a scale's most common shape hasn't the whole octave by the 12th fret, as E Dorian's
  hasn't, or has some of it on the low E string, which would cut off the root it climbs over, what's heard is taken from another
  of its shapes. So Which scale? asks on all twelve roots, and Make the mode always plays both of its scales.
- **The scale puzzles' root is the app's pink square**, as every other neck in it has, where the page had a white one.
- **On a bass, a shape has the note a guitar plays on its B string where the shape reaches it on the G string.** That's the B of
  the open shape G major and its modes share, at the G string's 4th fret. Without it the shape lost its high B.
- **Every kind heard in Which chord? starts on the same low note.** The band's one sus2 shape has its root on the A string, which from
  E to G is an octave above the other kinds, so there its button plays 024400 moved up.
- **VoiceOver reads each fret where an answer can be as a button**, *A string, fret 3*, so a neck is answered by a double tap and
  needs no sliding. The root in Two notes, and the note a *Move* starts from, are buttons that play.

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
  ask it. One about a sus chord's 2nd or 4th it reads as being about the root, and marks wrongly. No released version has puzzles,
  so that's only builds made for testing.
- **The words that count the puzzles** say thirteen others where they said ten, and a test counts them.
- **Anything new that asks on a neck uses `QuizNeckView`**, which has the pressing, the light and VoiceOver's buttons in one place.

## Verification

- **Every puzzle keeps to its settings.** `QuizSettingsKeptTests` draws each one under four sets of settings that share little,
  brings each set's missed questions into the others' rounds, and checks every question against the settings it was asked under.
- **Everything the scale puzzles can ask is played through**, every shape on both necks: it sounds, and it stays inside the
  recording (`QuizRangeTests`, `QuizSoundTests`).
- **What gives an answer away is counted over whole rounds** (`QuizFairAnswersTests`): how often the last answer comes again, how
  often each answer is right, and whether what a question starts on says which one it is.
- **A round saved by the build before is read by this one** in `QuizExerciseEditTests`, from two rounds that build's own code
  wrote, so *Edit puzzles* is still there and an edit is kept.
- **The guitar is tested with a real engine** (`QuizGuitarRestTests`): at rest it gives the sound back and the next note opens it,
  and one that iOS wouldn't start tries again. `AudioPlumbing.refusesSound` stands in for a call.
- **The tests can fail.** The code was broken on purpose in 102 places, and each break failed a test meant for it. Three got past
  at first, and the tests are stronger for it.
- 6,904 unit tests, none failing. 21 UI tests on the puzzles passed on an iPhone 17 simulator: a press, a slide off the neck,
  a finger on the next string, *Full screen* and back, a double tap, and a swipe down a neck at the largest text.
- **Looked at**, not only tested: all fourteen puzzles on an iPhone 17 and on the smallest iPhone, asked and answered; those with a
  neck on their side on both; six in dark; two of the colour themes; the largest text, both ways; and an iPad both ways round. That
  found *Next* under the edge of the smallest iPhone, the largest text pushing a turned phone's neck off the screen, and a
  question's second line cut with room to spare.
- **Read four times** by agents that hadn't written it. The first found *Make the mode* silent for one or both scales in D, E♭ and E,
  and *Edit puzzles* lost from a round an earlier build had saved. The later ones found answers that took turns, buttons that gave
  Hear the gap away, and a guitar that stopped the player's music as a round was looked at again. All of it is put right here.
- **Tried by Tomisin on their iPhone, 2026-12-25, all working:** pressing and sliding on the neck, *Full screen* with the rotation
  lock on, a round keeping to what was set, what's lit, the sus chords and the three scale puzzles by ear, a round saved before
  this, another app's music, and a real phone call.
- **Not checked:** VoiceOver by hand, which is for the accessibility review (`docs/backlog.md`).
