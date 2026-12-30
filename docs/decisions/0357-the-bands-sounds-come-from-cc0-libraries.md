# ADR 0357 — The band's sounds come from CC0 sample libraries, chosen by ear

- **Status:** Accepted — decided by Tomisin on 2026-12-11, in conversation, after listening to
  comparison files: *"it replaces the producer's sounds ... we'll test their keys at some point but
  let's move forward under the replacement assumption."* Built on `pocket-532-cc0-sounds-cut`.
- **Date:** 2026-12-11
- **Amends:** ADR 0327 — the recordings it was built to hear come from CC0 sample libraries, cut by
  `scripts/cut-sounds.py`, instead of the recording session (the four muted strums are still to
  record), and `SampleName` reads a second kick, `kick_jazz` (D4). The audition path, its measures
  and the brief's other names stand.
- **Amended by:** ADR 0358 (2026-12-11) — how the keys ship is settled: the medium notes, as AAC at
  128 kbps, loaded when Chords is turned on. The files the app plays enter the repo with their
  provenance, so D2's rule now covers the libraries and the cut WAVs only (0358 D6).
- **Amended by:** ADR 0362 (2026-12-12) — D7's guitar notes ring 8 s, their last 2 s dying away
  evenly in decibels, instead of ending at 2.5 s with a 0.3 s fade, so a chord rings through a slow
  bar; the app ships 13 of the 14, medium and hard (0362 D6). The notes, strengths and tuning stand.
- **Amended by:** ADR 0381 (2026-12-20) — **D7**: B♭5 and C6 are cut too, with the medium pick alone and
  their recordings' own endings, for a note played alone above E5. The 14, their strengths and the tuning
  stand.
- **Amended by:** ADR 0425 (2026-12-29) — **D4**: the kit has a high tom and a low one, Virtuosity's like the rest, and the
  split of the kicks is as proposed here, bossa nova included. **D5**: there are grooves that play the clap and the
  shaker now, and both stay as they were cut. The libraries and the rest stand.
- **Relates to:** 0097 (D4.3 named a redistributable CC0 guitar as the only way a licence question
  could enter; this is that question, answered for 1.7's band, not for that preview) · 0353 (the
  metronome's playing view, its slice 2, waits for keys files) · 0352 (the drone, synthesised, so not
  touched here) · 0070 (nothing here grades playing)
- **Schema:** none.

## Context

1.7's grooves and chord loops play recorded one-shots: a kit, guitar notes and, optionally, keys
(`docs/backlog.md`, *Recordings*). The plan was a recording session with a producer, and ADR 0327 built
a Debug screen to hear its files on the metronome's clock. The session recorded keys and guitar and
only part of the kit, and the guitar was put on hold in case it needed recording again.

Two things then changed the question. A drum kit in Tomisin's documents, shared online as free, turned
out to be sounds taken from commercial records: there is no licence to ship it, so it never will be.
And a search for sounds whose licence allows shipping the raw recordings inside an app found
complete, well-recorded libraries released under **CC0**, a public-domain dedication that asks for
nothing, credit included. For a product that ships the sounds themselves, CC0 is the licence that
leaves no question open. CC BY was a second choice, because of its clause against adding technical
restrictions, which sits awkwardly with an App Store app; share-alike and "royalty-free for your
music" licences don't allow redistributing the sounds as an instrument at all.

Tomisin chose between them by ear on 2026-12-11, from comparison files rendered the way the app plays
sound: mono, trimmed to the attack, and matched in loudness. The first round taught one thing worth
keeping: matching on plain RMS let the kick's low end, which the ear barely hears, set the level, so
the close-mic beats came out 1 to 8 dB quieter to the ear than the others, and Tomisin heard three of
them as "a bit too loud". Matched on loudness as BS.1770 weighs it, they were within 0.3 dB.

## Decisions

### D1 — Five CC0 libraries replace the session's recordings

| Library | Maker | Version | Used for | Archive (sha256) |
|---|---|---|---|---|
| Virtuosity Drums | Versilian Studios | 0.925 | the kit, the jazz kick | `github.com/sfzinstruments/virtuosity_drums`, release v0.925 (`c6c5d0fe…1963a`, matches the published digest) |
| Big Rusty Drums | Karoryfer Samples | 1.100 | the kick | `github.com/sfzinstruments/karoryfer.big-rusty-drums`, release v1.100 (`d4a9990a…a8744`; none published) |
| VCSL | Versilian Studios | master, 2026-01-14 | clap, shaker | `github.com/sgossner/VCSL`, 163 percussion files, each matched to GitHub's git blob id |
| Meta Piano | Meta Platforms (Meta Open Sound) | 1.0.0 | keys | `github.com/facebookincubator/Meta-open-sound`, release meta-piano-v1.0.0 (`0536f29e…bf60`, matches) |
| Meta Steel Guitar | Meta Platforms (Meta Open Sound) | 1.0.0 | guitar | the same repository, release meta-steel-guitar-v1.0.0 (`caaa8a9c…a909`, matches) |

Each archive's own `LICENSE` is the full CC0 1.0 legal code; that file, not a web page, is what was
relied on. Two parts of the same downloads are **not** used: Virtuosity's `Samples/perc/`, whose readme
says it comes from VSCO 2 Pro, a commercial library, so the CC0 statement may not cover it; and the
Oculus Audio Pack in Meta's repository, which is CC BY 4.0.

The producer's part becomes the groove patterns. Testing the producer's keys against Meta Piano later
is left open (*Not decided here*).

### D2 — The libraries, and every file made from them, stay out of the repo

The downloads live in a staging folder outside the repo (`~/Documents/redmoon-sound-sources`), whose
`SOURCES.md` records the full download and checksum log. `scripts/cut-sounds.py` reads them and writes
the app's files to a folder beside them; it refuses an output folder inside the repo. Beside the files
it writes `provenance.json`: for every file, the library, the source file, the gain, and the file's own
sha256. When a slice ships the sounds, that list ships with them, so every file in the app can be
traced to the recording it came from.

### D3 — Every source is credited, and no credit suggests an endorsement

CC0 asks for no credit; Tomisin wants every source credited anyway. The app has no credits screen, so
one is owed **in the change that first ships one of these sounds**. A credit names the library and its
maker (the table in D1) and nothing more: CC0 waives copyright, not trademark, so nothing may suggest
Versilian, Karoryfer or Meta endorse Red Moon.

### D4 — One kit, two kicks

**Virtuosity's close mics for every piece**: the drum's own mic where it has one (the kick, and the
snare for its hits and cross-stick), with the overheads under it at 0.7; the cymbals from the overheads. The room and vintage mics, and Big Rusty's
overheads, were heard and passed over.

**The kick changes with the groove.** Virtuosity is a jazz kit, and its kick, played with the snares off,
sounds it: 93 % of its energy sits between 60 and 120 Hz and under 1 % below 60 Hz, and it rings about
half a second. Played quietly under a swing ride that suits it, and Tomisin preferred it there. Under a
rock beat it is thin: Big Rusty's 24-inch kick puts more than half its energy below 60 Hz and stops in
about 150 ms, and Tomisin preferred it there. So the kit has two kicks:

- `kick`: Big Rusty's, for the rock side: rock, funk, R&B, boom bap, lo-fi, Afrobeats, the 12/8 slow
  blues and shuffle, the 6/8 ballad.
- `kick_jazz`: Virtuosity's own, for swing, bossa and the jazz waltz.

That split is proposed, not yet confirmed by Tomisin; bossa is the judgement call. Each groove names its
kick, so changing one is a change to that groove's data. `SampleName` lists `kick_jazz` after `kick`,
titled *Kick, jazz*.

Soft, medium and hard are the recorded layers 15 %, 55 % and 95 % of the way through each piece's range,
as heard and approved (no piece bothered Tomisin, and the soft hits are loud enough for ghost notes).
Each strength has two takes, the closed hat four; a piece recorded without alternate takes (the snare,
the cross-stick) takes its neighbouring layer as the second.

### D5 — The clap and the shaker are provisional

Tomisin left them to me until the groove patterns arrive. VCSL's `Clap` is a group clap (three to eight
attacks in its first 60 ms) with six different takes, so no two claps in a bar are the same file. The
shaker is VCSL's small shaker, its quick down and up strokes alternating as takes, as a player's hand
does. Both were recorded at one strength, so soft, medium and hard are made by level: each lands as loud
to the ear as the snare (clap) or the closed hat (shaker) at that strength. VCSL's strokes stop while
still sounding (the down strokes 21 and 26 dB under their peak), so each ends in a 30 ms fade that falls
60 dB evenly in decibels, the way a rattle dies away. The 15 ms straight fade first used there clicked
nowhere the ear could find, but it left the last 10 ms loud enough for the audition to flag. Congas, a
bell and a tambourine wait for a pattern that uses them.

### D6 — Keys: Meta Piano, with a gentle tone built into each note

The brief's 17 notes, C2 to C6 a minor third apart. Meta Piano recorded four strengths and the app plays
three, so soft, medium and hard are strengths **2, 3 and 4**. Strength 1 is a whisper, 8 to 14 dB under
strength 2, while 2, 3 and 4 sit about 5 dB apart and brighten in step; the progression Tomisin liked
already used 2 and 3.

Tomisin wanted a warm, mellow, lo-fi sound rather than a copy of a Rhodes, and liked the recording's own
warmth. Of four treatments, they chose the gentle one: the top rolled off from 4 kHz, the bottom from
75 Hz, and a little saturation. Its tape wobble and hiss can't be built into a note's file (every note
would carry its own hiss, so a chord would hiss louder, and stop hissing when the notes stopped); built
into the files without them, it still sounded the same to Tomisin. So the keys files carry the gentle
tone and **the app adds no live effect to them**. The saturation meets each note at the level it had in
that comparison, so the files match what was approved.

### D7 — Guitar: Meta Steel Guitar, each note from its open-position string

The brief's 14 notes, E2 to G5 a minor third apart, each taken from the string it sits on in open
position (E2 and G2 on the low E, B♭2 and C♯3 on the A, E3 on the D, G3 and B♭3 on the G, C♯4 on the B,
the rest on the high E). Meta recorded three strengths, but they differ in pick tone more than level:
in a strummed chord its softest came out 2.8 dB louder than its medium, and duller. So **soft is the medium pick turned down
6 dB**, medium is the medium pick and hard the hardest. Notes end at 2.5 s with a 0.3 s fade.

**Every guitar note is tuned to its name.** Meta's guitar runs sharp, as the audition showed on the phone:
its medium picks 0 to 12 cents, its hardest 1 to 6 more, as a hard pick pushes a string sharp. G2's
hardest read +18.6. Against the player's tuned guitar or the drone, that beats about once a second on a
low G. So each note is read the way the audition reads it, a quarter of a second after the attack, and
played that much slower or faster: a change in length under 1 %, which keeps its tone. Each file's
correction is in `provenance.json`. The keys needed none: every note is within 6 cents of its name,
inside the audition's 10.

Up-strums play the soft layer on the top three strings, about 5 dB under the downs: the choice Tomisin
made between three strumming files. That is strum data for slice 6, recorded here so it isn't lost.

Meta recorded no muted strums. The brief's four (`mute_down_1`, `mute_down_2`, `mute_up_1`,
`mute_up_2`) are still to record.

### D8 — How every file is cut

Mono, 44.1 kHz, 16-bit WAV, named as the brief names files. Each starts 3 ms before its first sample
within 24 dB of its peak, the audition's own measure of a start, with a 1 ms fade-in. The comparisons
trimmed at 30 dB, which kept three quiet lead-ins: the foot hat's tick 24 ms before its chick, a shaker
stroke's slow rise, and on the guitar 10 to 35 ms of pick scrape before the string sounds, which would
have put notes up to 35 ms behind the beat, by a different amount on each string. Each file ends where
it falls 60 dB under its peak (50 dB for keys, with a 6 s limit), in a fade. Each set (kit, keys,
guitar) takes one gain, so its loudest file peaks at -1 dBFS and its balance is kept. Loudness is
compared by BS.1770, never by plain RMS.

The script refuses to write a set that has the wrong number of files, a name `SampleName` wouldn't read,
a peak over -1 dBFS, a start later than 5 ms, a last 10 ms within 40 dB of the peak, a note more than 10
cents from its name, or a sound whose soft, medium and hard don't get louder in that order. Those are the
audition's own checks, read the same way from the samples as written, so a cut that passes shows no
warning on the phone. Run twice, it writes the same bytes.

## Not decided here

- **How the files ship**: their format (the backlog proposes lossless for the kit, AAC for held
  sounds), loading on demand, and the app's size. That is the slice that first plays one in a shipping
  path.
- **Whether the producer's keys are better.** Tomisin will test them at some point; if they win, D6
  changes, and so does D1's table.
- **Effects as a feature of their own**, such as a lo-fi wobble and hiss over the whole output,
  proposed by Tomisin. Nothing here needs one.
- **Which grooves take which kick**, beyond the split proposed in D4, and any percussion beyond the clap
  and the shaker: both follow the groove patterns.

## Consequences

- The keys files now exist, so the metronome's playing view (0353's slice 2) no longer waits on a
  recording session; it waits on bundling them.
- The recording brief's kit, keys and guitar sections are replaced. What's left to record is the four
  muted strums; the producer's brief (a shared document) needs updating to say so, which is not done
  here.
- The cut is 177 files and 57.0 MB as WAV: 84 kit hits, 51 keys notes, 42 guitar notes. Compression
  comes with shipping.
- The comparison files, the scripts that made them and what Tomisin said about each live in the
  staging folder's `comparisons/`, outside the repo.

## Verification

- `scripts/cut-sounds.py` wrote all 177 files with every check passing. Three deliberately broken
  copies were refused, each for the fault put in: soft and hard swapped in the kit, the same in the
  keys, and a misnamed piece. An output folder inside the repo was refused. Two runs gave byte-identical
  files, compared through the sha256 in `provenance.json`.
- Every file name was read with the app's own `SampleName`, built from this branch: 177 names, none
  unknown, 43 groups (12 kit pieces, 17 keys notes, 14 guitar notes). Built from `main`, the same check
  reads the six `kick_jazz` files as unknown, so it can fail.
- `SampleNameTests` pins the jazz kick: its own piece, after the kick, never joined with it.
- **Heard on the phone** on 2026-12-11, a Debug build of this branch, on Settings ▸ Developer ▸
  *Audition recordings*. Tomisin: *"they sound fine."* The audition still flagged 11 files the script
  hadn't checked for: five guitar notes out of tune (+12.2 to +18.6 cents) and six shaker strokes that
  ended while still sounding. The script now makes both checks (D7, D5, D8).
- The app's own `SampleAnalysis` and `PitchDetector`, built for the Mac, read every file as the phone
  does: on the first cut their numbers matched the phone's screenshots to the decimal, and on this one
  they flag none of the 177. The script's copy of the pitch reading agrees with the app's within 0.05
  cents on all 93 notes. A copy of the script with the tuning turned off, and one with the old shaker
  fade, were each refused, naming exactly the files and readings the phone flagged.
- Only the 42 guitar notes and the 12 shaker files changed; the other kit files and the keys are
  byte-identical to the cut first heard.
- The tuned guitar and the new shaker endings were heard on the phone the same day. Tomisin: *"happy
  to move forward."*
