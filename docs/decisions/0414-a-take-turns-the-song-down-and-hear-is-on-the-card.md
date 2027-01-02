# ADR 0414 — A take turns the song down, and Hear is on the exercise's card

- **Status:** Accepted 2026-12-26, from Tomisin's calls that day, finishing 1.7: *"When recording a take on any of the practce
  features especially in active listening could we lower the level of the backing, like we do with the metronome backing? For the
  hear feature, first is it possible to make it more prominent, next to the the edit shape toggle? So the user doesn't have to go
  into edit shape to hear it? Also, when up and back is selected, the hear should end on the note it started from In edit shape,
  some of the options have different font sizes. Let's make them the same size."* They chose *Hear* beside *Edit shape* at the
  same size, and took all four of the small fixes in D5 and both of D6's limits. The calls marked **mine** were made while
  building, for Tomisin to confirm or overturn. **They kept every one they were asked about, on 2026-12-29.** Built on
  `pocket-617-takes-hear-and-editor-type`.
- **Date:** 2026-12-26
- **Amends:** ADR 0360 — **D2**: a song under a take on a loop turns down too, by the same rule and as far (D1 here). The drone
  and the chords are as they were.
- **Amends:** ADR 0381 — **D1**: Hear is on the exercise's own card as well as over the editors' boards (D3 here), and one pass of an
  up-and-back run ends on the note it started from (D2 here). **D3**: a chord exercise has Hear, which strums its chords in turn.
- **Amends:** ADR 0353 — **D2**: a marking's name is left off the tempo ruler where it would run into the next one's (D5 here).
- **Amends:** ADR 0255 — the time limits of its two jobs (D6 here).
- **Amended by:** ADR 0416 (2026-12-26) — the first item of *Not decided here*, a drill playing its own notes while it runs, is there.
- **Amended by:** ADR 0427 (2026-12-29) — **D2**: a scale or an arpeggio in a sequence ends on its home note by itself, so one pass adds
  nothing to it, and going round it plays that note twice. Every other run is as D2 says.
- **Amended by:** ADR 0440 (2027-01-02) — **D6**: the required job's limit is 60 minutes. The tests that draw screens in large text took it past 45.
- **Relates to:**
  - 0069: a take is the microphone alone, and how clean it is depends on the route.
  - 0077: *Edit shape* sits in the card's header. 0382 D4: the card in two panes, whose height Hear doesn't change.
  - 0367 D2: a run that rests already comes home before the rest.
  - 0116 and 0338: a bass arpeggio's two octaves. 0223 D1: the keyboard's ✓. 0293: the editors' rows. 0363: the chord card's text
    stops growing. 0394: a sent progression's card.
- **Schema:** none.

## Context

**The song buried the take.** The drone and the chords turn down 10 dB while a take records through the speaker (0360 D2). A loop's
song didn't, so a take in Active listening, Improvise or the loop trainer was mostly the record, played back by the phone a hand
away from its microphone.

**Hear was two taps from the exercise.** 0381 put it in the editors, so hearing a scale you'd already saved meant opening
*Edit shape*.

**Up and back stopped a note short.** A run going straight on leaves its home note off the end, because the next time through starts
on it. Hear plays one pass, so nothing followed: A minor up and back ended on B.

## Decision

### D1 — A take through a speaker turns the song down 10 dB

In the loop trainer, Active listening and Improvise, on their own and as a routine's blocks. It's `BandDuck`'s rule, so it's read
from one place: down while a take records and the sound comes out of a speaker, and nothing in headphones, where the microphone
can't hear the song.

The song is already down when it starts, since a take begins before anything sounds. If the take ends while the loop plays on, the
song comes back up over 0.3 s. A stop always puts it back. The song player's own click isn't turned down: it's what the playing is
heard against.

**It follows the sound for as long as the take rolls.** Pull your headphones out and the loop trainer pauses, as it always has;
Resume, and the song is down. Push them in and it comes back up. The route used to be read once, as the take began, so the drone and
the chords under an exercise had the same gap, and they follow now too. *Clean take — just your playing* is said only of a take
that has been in headphones from its start.

The song needed a level of its own for this. The main mixer also carries the click, and Apple doesn't promise that a player's volume
gets past the time stretch (`AVAudioMixing.h`: *"effect nodes cannot talk to their downstream mixer"*), though rendered offline it
did. So a mixer stands between the stretch and the main mixer. At full it changes nothing: the song comes out as loud as with the
stretch wired straight in, in mono and stereo, at full speed and at 70%.

### D2 — One pass ends where it began

Hear and Watch play an up-and-back run and then its home note, held as long as any other. It's the note the run ends on when it
rests (0367 D2), and is worked out the same way, so the two can't differ: a scale, an arpeggio and a picking run end on the note they
started from, and Triads on the chord. A picking run that climbs each pass ends on the note its last pass began on. The bass comes
home too, for Watch.

The run itself doesn't change. Practised, it goes round as it always did, its home note played once. A run going one way, a
progression and a drawn drill end where they end.

The board draws no arrow into the home note. The arrows start at the slot before, and the hand comes to this one from the run's last
note.

When the pass is over, a board that walks by itself goes on from its first note. It used to jump to wherever its walk would have
got to by then.

### D3 — Hear is beside *Edit shape*

On the exercise's own screen, in the card's header, drawn by the same function as *Edit shape*, so they're one size, colour and
style. It reads **Stop** while it plays. Everything else is 0381's: the recorded guitar, at the pace the board walks and not the
exercise's tempo, the board walking with it.

- **A chord exercise has it too.** Each chord is strummed as its diagram draws it, 1.15 s apart, and lit as it sounds, the row
  following along where it scrolls. The last rings out. Every chord gets the same time, whatever its beats, as a sent progression's
  does (0394).
- **Not on a strumming card**, with chords or without: the pattern is what those are for, and Hear doesn't play one. Not on the
  bass, which has no recordings.
- **In a routine it's there without *Edit shape*** (**mine**). A block waiting for its Start is where you'd want a reminder of how it
  goes, and hearing it changes nothing.
- **It stops** for Start, before the take's microphone opens; for any sheet over the card; when the last take is played beside it on
  an iPad, which it stops in turn; and for all of 0381 D4's reasons. A drill someone sent you, looked at before it's added, has none.

### D4 — One menu in *Edit shape*

Scale, Arpeggio, Root, Layout and Sequence were the system's own menu, which draws its value in the system's face a size up, whatever
font it's given. Rhythm, Repeats, Progression and Climb in drew theirs in Futura. All nine are `EditorMenu` now, in Futura at the
labels' size, and the steppers' values are that size too. The scales and the arpeggios keep the groups 0328 D8 put them in, each
under its name. A picker inside a menu leaves the names out, so those two are switches with one on (`EditorMenuGroups`).

A value keeps the width it needs, however little its row offers. The Triads editor's Key shares its row with Major and Minor, and
squeezed there it was two arrows and no letter. A progression's name is the player's own and can be any length, so that one is cut
to the room there is.

### D5 — Four small things

- **At the largest text sizes** the card's title stands over its buttons, where the three broke in the middle of a word. The
  strumming lane keeps to its card's width: its arrows stop growing, and past a bar of sixteenths they draw in. They pushed the
  whole screen off both its sides, at any text size where a pattern was long enough, as sixteenths in 6/8 are. The tempo ruler's
  words stop growing too: its names ran over the ticks, and its numbers off the bottom.
- **A song's notes**: *Update* stands clear of the keyboard's ✓, which lay over half of it and took the tap. Where that leaves
  *Cancel* and *Update* too little room, at the largest text sizes, one stands over the other.
- **A bass arpeggio has no Octaves row.** It plays its two-octave box whatever the row says (0116). A saved one plays as it did.
- **Two that didn't line up**: a sent progression's chords stand along the top, where one held for two bars stood higher; and the
  tempo ruler leaves off a name that would run into the next. That's *Larghetto* alone at the usual text size, 47 points of it in the
  48 before *Adagio*. Its mark stays, and at those tempos the line under the number still says it.

### D6 — GitHub's time limits go up before they're hit

The required check from 30 to 45 minutes, and the full UI run from 180 to 240. Both are there to stop a hung run, not to hold one to
a budget. A required check that passed took 29 minutes on 2026-12-25, on a slow runner, and a full run that passed took 149 the same
day.

## Rejected

- **Turning the song down in headphones too.** The microphone can't hear it there, and it's what you're playing to.
- **Mixing the song into the take.** It needs an input tap and latency compensation, which 1.4 turned down (`docs/backlog.md`).
- **A larger Hear over the board, or across the card's foot.** Offered; Tomisin chose it beside *Edit shape*.
- **Adding the home note to the run itself.** Going round, it would play twice in a row, and an 8-note bar would become 9.
- **Making Octaves trim a bass arpeggio's box**, as a bass scale's does. It would change what a saved one plays.

## Not decided here

- **An exercise playing its own notes while it runs**, a part under Backing beside *The drill's chords*, off until it's turned on.
  Agreed on 2026-12-26 for right after 1.7, and moved into it that evening: ADR 0416.
- **Hear for the bass**, which waits for bass recordings (0381 D7).

## Verification

- `SongDuckTests` renders the engine offline: as loud as recorded with no take, 10 dB down from the first sound with one, back up
  after, the same slowed down, and the click not behind it. It also starts a loop the ways the app does, and puts both loop screens
  on a window, to see each turn the song down and follow the headphones. `BandDuckTests` holds the rule, and that the route is
  followed.
- `FretboardOnePassTests`: every up-and-back run's pass is the notes it plays when it rests; one-way runs, progressions and drawn
  drills are unchanged; Hear's length covers its last note; the board stays on that note until the pass is over, and draws no arrow
  into it.
- `RunShapeCardTests`: Hear adds no height to the card, and no card is wider than the screen at any text size, down to 320 points.
- `HearOnTheCardUITests`: Hear plays from the card and from a chord exercise's, stops for *Edit shape* and for Start, and isn't on a
  strumming card.
- `EditorMenuTests`: a value is never squeezed, and everything a menu can say fits beside its label on the narrowest iPhone.
- `SongNotesUITests`: *Update* is in reach with the keyboard up. `OneOctaveUITests`: a bass arpeggio isn't asked for its octaves.
- `MetronomeBandTests`: the ruler leaves off *Larghetto* and nothing else.
- **Not covered by a test:** the loop trainer following headphones mid-run, one line like the two loop screens'; and that Hear stops
  *before* a take's microphone opens. Start takes the card away, which stops Hear too.
- **Tried by Tomisin, 2026-12-29, all working:** a take over a song out loud, in headphones, and with the headphones pulled out halfway;
  Hear on the card, up and back, on a chord exercise, on Triads, high up the neck and on a chord of theirs; and one size in *Edit shape*.
