# ADR 0431 — The chords can go a note at a time, and in a rhythm of your own

- **Status:** Accepted 2026-12-30. Trying the mock-up of ADR 0430, Tomisin asked whether the chords had any rhythms *"other than the ones
  presented"*, and then for *"user set"* eighths and *"even arpeggiated chords"*. Seven went on the page to be heard, and the answer was:
  *"they all sound great, i'm really happy with this!"* The calls marked **mine** were made while building, for Tomisin to confirm or
  overturn. Built on `pocket-629-groove-tiles-and-listen`, with 0430.
- **Date:** 2026-12-30
- **Amends:** ADR 0358 — **D2**: there are eleven rhythms on the keys, the page offers the ones that play in the meter, and they swing with the
  drums. The default, Two-feel, stands.
- **Amends:** ADR 0362 — **D2**: the guitar has fifteen, and its *ands* land with the drums. **D5**: the rhythm picked is drawn on a card, and
  the strums aren't written out in letters. **D7**: Boom-chick is a bass note and then the chord, and needs no muted strum. Only Syncopated
  still waits for one.
- **Amends:** ADR 0372 — **D4**: a rhythm that takes its chord apart begins again where a split bar's chord changes.
- **Relates to:** 0071 (the app's strum patterns) · 0389, 0390 and 0425 (the grooves, their meters and their swing) · 0364 (a preset keeps the
  band) · 0369 (the same page on an exercise) · 0070 (nothing here grades playing)
- **Schema:** none. The rhythm and the player's own bar are kept with the chords.

## Context

The keys had five rhythms and the guitar eight, and every one of them struck the whole chord. So the band could comp and it could strum, but it
couldn't fingerpick, alternate a bass, or play a rhythm it hadn't been given. In any meter but 4/4 all of them became On 1, a chord at the top of
each bar. And with the click on quarters nothing told the chords to swing, so a comp's *and* fell ahead of a jazz groove's skip.

## Decision

### D1 — A rhythm is a bar of strikes, and both sounds read the same one

A strike says where it falls, on a fourth of a beat; what it plays of the chord; how long for; and whether it's a loud one (`ChordStrike`). The
guitar turns it into strings and the keys into notes. So a rhythm is written once, and sounds like itself on either.

What a strike can play: the whole chord, down or up; the chord over its bass; its top three together; or one note, which is the bass, the bass's
answer, the string Travis picking comes back to, or one of the top three.

### D2 — Six more, written for the app

| | In 4/4 | Also in | On |
|---|---|---|---|
| **Boom-chick** | bass, chord, its fifth, chord | 2/4, 3/4 (a waltz), 6/8, 12/8 | both |
| **Bossa** | bass on 1 and 3; short chords on 1, 2 and the *and* of 3, then the *and* of 1, the *and* of 2 and 4 | | both |
| **Stabs** | five short chords: 1, the *a* of 1, the *ands* of 2 and 3, the *e* of 4, over two bass notes | | both |
| **Up and down** | the bass, then a note at a time up the top three and back | 3/4, 6/8, 12/8 | both |
| **Rolling** | up from the bass, twice | | both |
| **Travis** | the thumb keeps the beat between two strings, the fingers answer | | guitar |

Stabs' five are the five kicks of a bar of Afrobeats, and claps of Sangotedo Rhythm. Picked notes ring over each other, as they do under a hand
that stays where it is. Bossa's two bars are counted where the drums count theirs, so the two agree.

### D3 — *Yours*: tap out a bar

The seventh is the player's own. Its card has the bar as eighths, *1 & 2 & 3 & 4 &*: a tap plays one, a second makes it louder, and a third
leaves it out. On the guitar each shows the way the hand goes, down on the beat and up between. The keys and the guitar play the same bar.

- It starts as the strum it's picked over, if there is one, and else on something worth playing: down, down-up, down, down-up.
- In 4/4 three plain words fill it: *Every beat*, *3-3-2*, *Off the beat*.
- **Each meter keeps its own**, so a waltz's bar is there again when 3/4 is. In 6/8, 7/8 and 12/8 the metronome's beats are the eighths.
- A chord that comes in halfway through a bar where nothing is tapped is struck once where it comes in, so no chord goes by unheard (**mine**).
- With everything left out, the chords rest.

### D4 — They swing with the drums

A strike between the beats falls where the groove's own hits do: with Jazz on, a comp's *and* is on the ride's skip, and with Boom bap its
sixteenths lean as that groove's do. With no drums the click says, as before. So Charleston sits with a jazz groove at last, whatever the click is
playing.

### D5 — The rhythm picked is on a card, and only what plays here is offered

The page's *Rhythm* is laid out as the Groove page is (0430): the one picked on a card, over chips for the rest.

- The card has its name, what it plays in a line, and a picture. *Yours* and the strums are the bar of eighths. The others are two bars of dots,
  the chord over its bass or a lane for each string or finger, and a small dot is a short chord. It keeps one height, so the chips stay put.
- The guitar's are under *Strum*, *Pick* and *Comp*. The keys' have one heading, *One note at a time*.
- **A rhythm with no bar in the meter isn't listed.** It used to be, and played On 1. The one picked in 4/4 is kept, and is back when 4/4 is.
  Two-feel now plays in 6/8 and 12/8, on the two halves of the bar.

### D6 — *With Rock*: the rhythm and a groove it suits

Beside *Listen* on the card. *Listen* plays two bars of the chords in the rhythm, at the metronome's tempo. *With Bossa nova* plays four with the
drums, at the groove's tempo, because a comp only makes sense against a drummer. Each rhythm has the groove it's heard with; *Yours* goes with the
one the player has picked. Where that groove rests in the meter it's the first that doesn't, and in 5/4 and 7/8, where none plays, the button
isn't there. Which goes with which is **mine**. Nothing is changed by it: the metronome's groove and tempo stay as they were.

The drums' recordings are loaded as the Chords page opens, and kept until the sheet closes. They take a third of a second to load on a simulator,
which was heard as a wait on every tap.

### D7 — Every rhythm is about as loud as the rest

As 0362 D2 has it, on both sounds now. One string, or three plucked together, is turned up against a strum of six, and so is one key against two
hands. On the keys a busy bar, one with a chord on every beat or a note on every eighth, is turned down 2.5 dB (**mine**: on the mock-up those
rhythms were 2 to 3 dB louder than Two-feel, and picking one would have meant going back to the fader). What's inside a rhythm keeps the balance
it had on the mock-up.

Measured from the shipped notes, eight bars of I–V–vi–IV at 90 BPM, in dB against the keys' Two-feel:

| | On 1 | Two-feel | Charleston | Push | Boom-chick | Bossa | Stabs | Up and down | Rolling | Yours |
|---|---|---|---|---|---|---|---|---|---|---|
| Keys | −2.1 | 0 | +0.1 | +0.2 | +0.3 | +0.4 | +0.7 | +0.5 | +0.3 | +1.9 |
| Guitar | −0.7 | 0 | 0 | +0.1 | −0.9 | +1.0 | +2.0 | +0.7 | +1.2 | +1.5 |

The guitar's own are Folk −0.4, Down-up +0.6, Reggae 0 and Travis +0.4. Mix is one of the first four in each bar. *Yours* is measured as it
starts; a player who fills every eighth, or makes them all louder, hears it louder, as they'd expect to.

## Rejected

- **Writing each rhythm twice**, once for strings and once for keys, as the guitar's and the keys' lists were. Every one would have had to be
  changed in two places, and *Yours* would have needed two editors.
- **Sixteenths in *Yours*.** Sixteen slots don't fit across a phone at a size a finger can hit, and eighths are what was asked for.
- **Letting a player mute an eighth.** The guitar's muted strum doesn't sound right yet (0362 D7).
- **Choosing the strings of an arpeggio one by one.** That's writing tab, which *My tabs* does.
- **Listing every rhythm in every meter**, and saying under them that they play On 1. A chip that does what another chip does is a wrong turn.

## Not decided here

- **A muted strum that sounds right**, and with it Syncopated (0362 D7).
- **The player's own strum patterns** from their exercises, as a rhythm here (0362's own open question).

## Consequences

- `ChordRhythm` names every rhythm for both sounds, and `GuitarRhythm` is gone. Loops kept before this read as they were: the names in them are the
  same. A rhythm this build hasn't got, or one its sound isn't offered, reads as the sound's first.
- `ChordPattern`, `OwnRhythm` and `ChordRhythm.shelves` are pure and tested. `ChordSchedulePatternTests` plays them on a toy clock with every
  meter, a split bar and a swung groove, and `GuitarRenderTests` measures each from the shipped notes.
- The scheduler marks each beat with the places of the groove's sixteenths before it fills the chords (`DrumSchedule.marking`).
- After a fill the groove begins its two bars again, and Bossa doesn't: with a loop of an odd number of bars they can part until the chords begin
  again. Only Rock, Boom bap and Lo-fi have a fill, so it takes Bossa over one of those.
- The tile says the rhythm heard in the meter, so a waltz with Folk picked reads *On 1*.
- `docs/manual/metronome.md` and the reference page list them all.
