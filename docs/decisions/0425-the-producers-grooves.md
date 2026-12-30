# ADR 0425 — The producer's grooves

- **Status:** Accepted 2026-12-29. Tomisin chose every groove that day from a page that played each on Red Moon's drums beside the
  producer's own demo of it, and named them: *"Let's start building."* The calls marked **mine** were made while
  building, for Tomisin to confirm or overturn. Built on `pocket-627-the-producers-grooves`, with ADR 0426. On 2026-12-30
  Tomisin moved two of them onto Red Moon's drums (D4).
- **Date:** 2026-12-29
- **Amends:** ADR 0361 — **D1**: Rock is the producer's now, and Jazz is one of nineteen. **D7**: each has its trim, and three play a little
  under the rest (D8 here). **D8**: 66 hits ship, not 26. **D10**: who wrote the grooves is credited too (D7 here).
- **Amends:** ADR 0390 — **D1**: a groove can have notes twice as quick as a sixteenth, and there are two toms (D3 and D5 here). **D5**:
  the manifest is the app's whole list, in its order, with Jazz in it by name. **D7**: only Rock took over a stand-in. Of its *Not
  decided here*, chords turned on over a two-bar groove are settled (D6 here), and so are the bossa nova's kick and the jazz waltz's.
- **Amends:** ADR 0357 — **D4**: the kit has two toms, and its split of the kicks stands as proposed there, bossa nova included. **D5**: the
  clap and the shaker have a pattern that uses them, and stay as cut.
- **Amended by:** ADR 0430 (2026-12-30) — D1: the page has them as tiles under five families, in this order within each. The manifest
  gives each its family, how it feels and its tempo, and the line under each title is what VoiceOver says of its picture.
- **Relates to:** 0389 (a groove rests where it can't play, and the page lists the ones that can) · 0364 and 0368 (a preset and an exercise
  keep the groove by name)
- **Schema:** none.

## Context

The Groove page had two stand-ins, written by hand while a producer, AB Composer, wrote the real ones (0361). The script to bring his in
was built and waiting (0390). On 2026-12-29 he delivered eighteen grooves and three fills as MIDI, a demo of all but one fill, and drum
sounds.

Every groove was usable and hardly any passed as it came. The script turned down notes a few milliseconds off the grid, loudnesses the
brief hadn't asked for, a shuffle written at half its length, swing already played into a file marked straight. Those were put right in
copies, kept outside the repo with a note of every change. His own files weren't touched.

Then Tomisin listened to all of them, and picked.

## Decision

### D1 — Nineteen grooves, in this order

| | Groove | Meter | Bars | Drums | Swing of its own | Fill |
|---|---|---|---|---|---|---|
| 1 | Rock | 4/4 | 2 | rock | | yes |
| 2 | Funk | 4/4 | 2 | rock | | |
| 3 | R&B | 4/4 | 2 | rock | medium | |
| 4 | Boom bap | 4/4 | 1 | rock | hard | yes |
| 5 | Lo-fi | 4/4 | 2 | rock | hard | yes |
| 6 | Afrobeats | 4/4 | 2 | rock | light | |
| 7 | Sangotedo Rhythm | 4/4 | 2 | rock | | |
| 8 | Bossa nova | 4/4 | 2 | jazz | | |
| 9 | Jazz | 4/4 | 1 | jazz | triplets | |
| 10 | Walking Jazz | 4/4 | 2 | jazz | triplets | |
| 11 | Slow blues | 12/8 | 1 | rock | | |
| 12 | Shuffle | 12/8, and 4/4 | 2 | rock | triplets in 4/4 | |
| 13 | Molawa's Groove | 4/4 | 1 | rock | | |
| 14 | Lekside's Groove | 4/4 | 1 | rock | | |
| 15 | Raven's Groove | 4/4 | 1 | rock | | |
| 16 | Deco's Groove | 4/4 | 1 | rock | | |
| 17 | AB's Groove | 4/4 | 1 | rock | | |
| 18 | Ballad | 6/8 | 1 | rock | | |
| 19 | Jazz waltz | 3/4 | 2 | jazz | triplets | |

*Rock* drums have Big Rusty's kick, *jazz* drums Virtuosity's own (0357 D4). The page lists the ones that play in the meter: sixteen in
4/4, two in 12/8, one each in 6/8 and 3/4. In 2/4, 5/4 and 7/8 there are none yet, and the tile says so and the page lists them all, as
before.

The titles are Tomisin's. The order, and the line under each title, are **mine**: the ones people look for by name first, then the rest,
with the odd meters last because they're only ever seen by themselves.

### D2 — Jazz stays, and Rock is his

The producer's Rock takes the name, as 0390 D7 said, so a preset kept with Rock plays the new one. His jazz is called *Walking Jazz* and
stands beside Red Moon's, so one kept with Jazz plays what it always did, note for note. The manifest lists Jazz where it goes, and says it
was written by hand.

### D3 — Two toms

The fills go round them, and *Sangotedo Rhythm* answers its claps on them. Both are Virtuosity Drums', like the rest of the kit, at the three
strengths, two takes each. One of his fills plays three toms: the middle one plays the high.

### D4 — Every groove plays on Red Moon's drums

The producer made *Sangotedo Rhythm* and *Bossa nova* on drum sounds of his own. Tomisin liked them best that way, and that's how they were
first built, on twelve recordings of his.

He agreed in writing on 2026-12-30, to full creative use of the files and the sounds, for Red Moon. That settles the patterns, which he
wrote. It doesn't say where the drum sounds came from, and he can only pass on what's his: sounds that come with music software or in a
sample pack are mostly licensed for making music, not for shipping one by one inside another product. Told that, Tomisin chose the same day:
*"if it's gonna be a rights issue, let's use red moon drums for bossa nova and Sangotedo rhythm."*

So both play on the kit, as they did on the page Tomisin chose from: the same drums, each hit as strong as it was there. *Sangotedo Rhythm*
has Big Rusty's kick, and *Bossa nova* Virtuosity's (0357 D4). **None of his sounds are in the app or in this repo**, and there's no question
left to ask him about them.

### D5 — Notes twice as quick as a sixteenth

*Deco's Groove* and *AB's Groove* have soft kicks that quick. On sixteenths they'd land a half-step out, and that's what you'd hear. A
row of a written groove can be `per: 8`, and such a note falls halfway between the two sixteenths beside it, wherever swing puts those.
The script asks the manifest before it takes one (`finest`), so a note played badly in some other file is still turned down.

### D6 — Where the chords begin, a groove's two bars start over (**mine**)

Turn the chords on over a two-bar groove, or pick a progression with **Start from**, and the groove's first bar falls on the chords' first.
Otherwise they could go round a bar apart until you stopped, and each time you'd have to notice it and start again. Chords turned off,
or coming round to their first bar again, change nothing. On an exercise, chords that come in part-way round their loop don't either.

### D7 — Sound credits names him first

**Settings ▸ Help & About ▸ Sound credits** starts with a thank you, then AB Composer: he wrote every groove but Jazz. Under *Instruments*
come the libraries, with the Versilian Community Sample Library new among them, for the clap and the shaker. The wording is **mine**.

### D8 — How loud each one is

The trims go on doing what 0361 D7 asked of two: about −30.5 LUFS each at full fader, and the drums alone peaking under −4 dBFS, which
leaves room for a click, chords and a drone on top. Three can't have both. *Molawa's Groove*, *Lekside's Groove* and *Jazz waltz* have a
few loud hits and little between them, so they're turned down until they fit, by about a decibel at most.

A fill can go a decibel and a half over that ceiling. It's one bar in eight and it's meant to stand out.

## Rejected

- **Bossa nova and Sangotedo Rhythm on his own drums.** That's how Tomisin liked them best, but the rights to the sounds aren't settled (D4).
- **Snapping the quick kicks to sixteenths.** It moves two or three notes a bar by a thirty-second, and they were the point of the groove.

## Not decided here

- **Grooves in 2/4, 5/4 and 7/8.** None came, and none was asked for.
- **Whether the chords follow a groove's own swing** (0390). Still can't be heard. Every groove here with a swing of its own has sixteenths,
  so its *ands* stay where the chords' are.

## Consequences

- 66 recordings ship instead of 26, 1.7 MB instead of 1 MB, and about 19 MB of memory while the drums are on instead of 12. All of them are
  CC0.
- `scripts/cut-sounds.py` cuts the toms, and `scripts/encode-drums.py` takes out a recording no groove plays any more. What each file was made
  from ships with them.
- The old Rock lives on in the tests, as a plain beat to count on.
- 1.7's submission says it contains other people's work and that we have the rights to it, where every version before said it had none
  (`docs/app-store-license-obligations.md`).

## Verification

- What the script writes is checked against its manifest by the hook and CI, and its own tests turn down what it should turn down.
- Every groove and fill was written out by the app and laid over its clip on the page Tomisin chose from: on 2026-12-29, and again on the
  30th with the two on Red Moon's drums. All of them match, with one difference: Lo-fi's fill swings now (0426 D5).
- Tests play all nineteen through the app's own path and measure them: how loud, how high they peak, and that no hit is left out. They hold
  the list's order, what plays in each meter, what each needs that ships, and that Jazz is as it was.
- **By ear, Tomisin's, owed:** all nineteen on the phone, and *Bossa nova* and *Sangotedo Rhythm* first, on the drums they moved to.
