# ADR 0358 — Chords on keys: the band plays the bars you fill in

- **Status:** Accepted 2026-12-11, when Tomisin said to build it as written below. Proposed the same
  day. Tomisin made the seven calls the same day in the doc *Chords on keys:
  your options* (https://claude.ai/artifact/H7tJfBAy8WrhQ9X47euVaM). For the rhythms Tomisin added a
  fifth choice, Mix (D2), and on chord lengths asked whether whole bars first is the easier route; it is
  (D4). Two calls made while writing this, shipping the medium strength alone and the shipped files
  entering the repo (D6), Tomisin agreed the same day. Then, from another app's chord picker, Tomisin
  chose to drop the list of progressions and have players choose the chords bar by bar (D1). The
  mockup, *Chords · bars you fill in* on the canvas *Metronome redesign, from scratch*
  (https://claude.ai/artifact/RCLQCsue3EruuwCY4TpvVu), Tomisin was happy with. On two chords in a bar,
  Tomisin asked for whichever is easier: one chord a bar, for now (D4). Started on
  `pocket-533-chords-on-keys`. After the first phone pass the same day, Tomisin chose empty bars for
  **Clear** (D1), and the lag heard with the screen locked, on about every third bar, was traced and
  fixed (D7). After the second pass the same day, Tomisin found that a key set and then transposed left
  the chords a semitone under the key, and chose for Key to move the chords and Transpose to go (D5);
  and asked for the band sheet and the Ramp sheet to open at full height, the Mix faders to fill it,
  the Ramp's Off to become a switch and *Play chords*' line to move behind an ⓘ (D8).
- **Date:** 2026-12-11
- **Amends:** ADR 0353 (its slice 5, chords, comes before its slice 2, the playing view; its open
  question on long progressions is settled, D4; and D4 and D5's sheets open at full height, not half,
  and the Ramp's Off is a switch, D8) · ADR 0357 (its open question on how the files ship is
  settled for the keys, and D2's rule that no file made from the libraries enters the repo gives way for
  the files the app plays, D6) · ADR 0325 (its 100 ms look-ahead grows while the keys play and the phone
  renders large slices, D7)
- **Amended by:** ADR 0362 — D8: asleep, the look-ahead also covers half a second of a fill waiting,
  768 ms at 44.1 kHz where D7 here gives 267 ms at 48 kHz, and keeps that for 3 s after the phone wakes.
  The fills waited 300 to 370 ms with the phone asleep and as it woke (the phone pass of 2026-12-13),
  and a strum came in late on unlocking. D7's three slices, its margin and the rest of it stand.
  ADR 0363 (2026-12-13) — D8's *while playing, the screen is unchanged* ends: the playing view shows
  the chord card (0363 D2). The rest of D8 stands.
  ADR 0372 (2026-12-15) — D4's *one chord a bar* ends: a bar holds one chord or two, the second from a
  later beat. D4's three costs are answered there (where each rhythm strikes, the meters that don't
  halve, the picker). The rest of D4 stands: a held chord fills the bars after it, the same chord again
  keeps its voicing, and strikes are placed in beats from the loop's start.
  ADR 0430 (2026-12-30) — D1: the bars' heading only counts them, and the line under them says they go
  round. Stopped, a chord, a sound or a rhythm is heard as it's tapped, *Listen* plays the loop once
  through, and the bar being heard is ringed. How the bars are filled, and the picker, stand.
  ADR 0431 (2026-12-30) — D2: the keys have eleven rhythms, one the player taps out, others that go a note at a time. The
  page lists the ones that play in the meter, and they swing with the drums. The five here, Mix's weights and Two-feel first
  stand.
- **Relates to:** 0218 (*Use a progression* and My progressions, which *Start from* fills the bars
  from) · 0123 (how a note is spelled, which decides how chords are named) · 0352 (the drone's renderer,
  which the keys voice follows) · 0325 (the timeline the strikes are placed on) · 0326 (swing) · 0346
  (presets, which save the band in 0353's slice 3) · 0287 (the take arm) · 0070 (nothing here grades
  playing)
- **Schema:** none. The chords' settings are app settings, like the drone's.

## Context

ADR 0353 planned chords as its fifth slice, after the playing view. But the playing view (layout C) is
built around the chord card, which shows the chord sounding and the one coming next. It can't be drawn
honestly until chords play. The keys files were cut on 2026-12-11 (ADR 0357) and heard on the phone, so
chords come first, on keys only. Guitar chords wait for the strum data and the four muted strums.

This is the first change to ship recorded sounds. So it also settles how they ship, which 0357 left
open, and adds the credits screen that 0357 D3 requires.

Tomisin chose by ear, from examples built out of the cut keys the way the app would play them:
`~/Documents/redmoon-sound-sources/comparisons/chords/` and `chords-size/`, outside the repo, matched in
loudness (BS.1770). Already settled elsewhere, and not reopened: chords are free (backlog, 1.7 rule 8).
The count-in is the click, and chords come in on bar 1. Click withdrawal thins only the click and the
drums (rule 9). The keys sound is Meta Piano with the gentle tone built in (0357 D6).

The first draft of this ADR had the metronome play a progression picked from a list, as *Use a
progression* offers them. A player who wants the chords of a song would have had to leave, write it as a
progression in Toolkit, and come back. Choosing the chords where they play is shorter, and the list
still has a use: a quick way to fill the bars.

## Decision

### D1. Chords chosen bar by bar

The Chords page shows the loop as a strip of bars, four to a row, each with its chord, under "4 bars,
then around again". Tapping a bar opens the picker under the strip:

- **The root**, C to B, then ♭ ♮ ♯.
- **The type**, the twelve most played under *Common* (major, m, 7, m7, maj7, m7♭5, dim, 6, m6, 9,
  sus4, sus2) and the other eleven under *More*: the 23 the app knows.
- **Previous and Next** move through the bars without closing it, so a song's chords go in one after
  another. **Done** closes it.

Around the strip:

- **Bars** sets the loop's length, from 1 to 64, the ceiling the redesign proposed. That holds a 32-bar
  tune twice over. A new bar repeats the last one's chord, and taking one away takes the last.
- **Start from** fills the bars from a progression the app already has: the player's own first, under
  *Your progressions*, then the eight built-in ones, drawn as *Use a progression* draws them (0218). It
  replaces every bar, and Bars becomes the progression's length, each chord taking as many bars as its
  step holds. A built-in is written in the current key, and a saved one in its own key (D5). A saved
  progression longer than 64 bars fills the first 64, and the page says so.
- **The bars are the metronome's own.** Start from copies a progression, so editing it later in Toolkit
  doesn't change the bars, and deleting it loses nothing here.
- **A chord is kept as the player wrote it**, letter, accidental and type, so B♭ stays B♭ until the
  player picks A♯. Start from and Transpose name the chords for the key (D5, as 0123 spells notes).
- **A bar can be empty.** The picker's **No chord** empties one, and **Clear**, beside the bar count,
  empties them all and keeps how many there are, so the player fills in only the bars they want. The keys
  rest in an empty bar: what was sounding is damped at its downbeat, and the click and the drone go on.
  An empty bar takes a root before its accidental or type. Until a bar is given a chord, **Undo** under
  the strip brings back the bars as they were. The tile names the chords without the empty bars, and
  says *No chords* when every bar is empty. Chosen by Tomisin after the first phone pass, over going back
  to one bar of the key's chord or to the first bars.
- **The first bars are I–V–vi–IV in A:** A · E · F♯m · D.
- **During a play** an edit is heard from the next downbeat on: the loop keeps its place, and a changed
  bar plays its new chord when it next comes round. Start from begins at its first bar on the next
  downbeat. If Bars shrinks under the bar that is playing, the loop goes back to bar 1 at the next
  downbeat.

### D2. Five rhythms in 4/4, with Two-feel first

Where each rhythm strikes in a 4/4 bar:

| Rhythm | 1 | & | 2 | & | 3 | & | 4 | & |
|---|---|---|---|---|---|---|---|---|
| On 1 | ● | | | | | | | |
| **Two-feel** (default) | ● | | | | ● | | | |
| Charleston | ● | | | ● | | | | |
| Push | | | | | ● | | | ●, the next bar's chord |
| Mix | one of the four above, picked for each bar | | | | | | | |

- **Mix** was Tomisin's addition (2026-12-11). It picks one of the other four at random for every bar,
  so the comping never settles into one figure. Picked evenly, it was "a bit too restless"
  (`chords/rhythm-5-mix`), so the steadier two come up more: Two-feel 40 %, On 1 30 %, Charleston
  15 %, Push 15 % (`chords/rhythm-5b-mix-weighted`, 16 bars of the ii–V–I).
- **Push** brings each chord in on the *and* of 4 before its bar. The first bar of a play has nothing
  before it, because the count-in is the click alone, so that chord comes on 1.
- **Swing:** the off-beat strikes of Charleston and Push swing as the click's eighths do, by the Time &
  feel swing (0326). That swing needs the click on eighths or sixteenths. Swinging chords under a
  quarter-note click is not decided here.
- **Other meters:** the four patterns and Mix are 4/4 figures, so the page offers On 1 alone in other
  meters and says so. The 4/4 choice is kept, and comes back when the meter does.

### D3. One voicing: the root low, the rest moving smoothly above it

This is how a pianist comps with two hands. The left hand plays the root, so every change is clear. The
right hand moves to the nearest notes of the next chord. There is no setting: every setting is a
question to answer before hearing anything, and one can follow if players ask for it.

- **The root** sits between C2 and B2.
- **Above it**, a chord of three notes or fewer plays all of them. A larger chord plays its notes
  other than the root, up to four. A ninth or thirteenth drops its fifth, as pianists do.
- **Where the upper notes sit:** in close position, the lowest of them between G3 and G4. Each chord
  takes the inversion whose notes move least, in total, from the last chord's. A play starts on the
  inversion centred nearest E♭4.
- **The 23 chord types** get a new table of their notes, read from each type's name. Altered 7 is
  ♯5 ♯9, as the app labels it. The app's grips can't serve here, because they are fret shapes, not notes.

### D4. One chord a bar now; the engine counts in beats

Each bar holds one chord. A chord held for longer fills the bars after it, as Start from writes a step of
several bars, and each of those bars is struck as its rhythm says. The same chord twice keeps its
voicing (D3), so it sounds held and struck again.

**On two chords in a bar, Tomisin asked for whichever is easier. One chord a bar is.** Two would need
every rhythm to say where it strikes in half a bar, Push above all, and a rule for the meters whose bars
don't halve (3/4, 5/4, 7/8), and a second chord in the picker. A chord lasting part of a bar is a beat
length, so two chords in a bar come with beat lengths, not before. What makes that change cheap is
placing strikes in beats from the start of the loop, the bars times the beats in a bar. Beat lengths
then change the page and how the bars are kept, and the engine not at all.

**Long progressions** (0353's open question): up to 64 bars (D1), played whole and looped.

### D5. Key moves the chords

The first build had two controls. **Key** set the band's key and moved no chord, on the reasoning that a
player who wrote G · C · D and then sets the key to G is correcting the key, as the progression builder
does (0218, `ProgressionDraft.setTonic`). **Transpose** (− and +) moved every chord and the key by a
semitone. On the phone (2026-12-11), a key set and then transposed left the chords a semitone under the
key: ii–V–I in G under a key of A♭, which read as Transpose landing in the wrong key. Tomisin chose one
control:

- **Key is the band's key, and the chords go with it.** Picking a key moves every chord into it, named
  for it as 0123 spells notes, so the chords always read in the key. It is the note the drone holds,
  through 0353 D5's switch, which is on by default, so a player with Chords and the drone on sets one
  key, not two, and the key Start from writes a built-in in. An empty bar stays empty. Which way round
  the chords move doesn't matter: the voicing picks each chord's register (D3), so only the names move.
- **Transpose is gone.** Its − and + did by semitones what Key now does in one tap.
- **The Drone page's key, while the drone follows, is the band's key**, so it moves the chords too.
- **What is given up:** setting the key under chords written by hand without moving them. A player who
  writes G · C · D under a key of A hears the drone on A; turning the drone's follow switch off and
  giving it G covers that. The progression builder keeps its own rule: a progression there is written
  as steps from a tonic, where these bars are written as chord names.
- **The key starts as the drone's key** (A, unless it was changed), so turning Chords on never moves
  the drone.
- **A saved progression opens in the key it was written in** (its stored tonic), since the player wrote
  it there for a reason: Start from moves the key to it. One with no stored tonic is written in the
  current key.
- **The drone holds the key's root** as a pedal note under every chord, and doesn't follow each chord.
  The keys already play every chord's root low (D3), so a moving drone would only double it.
- **Separate keys** remain possible: turning the Drone page's follow switch off gives the drone its own
  key again.

### D6. How the keys ship

- **Medium strength only, 17 notes.** Every example Tomisin chose from played the medium layer, so that
  is what ships: 1.4 MB as AAC, where all three strengths would be 4.2 MB. The soft and hard notes join
  when something plays them. Dynamics are not decided here.
- **AAC at 128 kbps.** Tomisin chose it after the `chords-size` examples. The differences from the
  original sit about 40 dB under the music. Lossless would be 2.0 MB for the same 17 notes. An m4a made
  by `afconvert` keeps its priming information, so each file decodes at its original length with its
  sound starting on the same sample (checked on all 51 keys files), and chords stay on the beat.
- **The files the app plays enter the repo,** in the app's resources, with their `provenance.json`
  entries. That amends 0357 D2: the libraries, and the cut WAVs, still stay out. A script encodes the
  shipped files from the cut, so they can be made again.
- **Loaded when Chords is turned on**, off the main thread, not when the app opens. The app starts no
  slower, and a player who never uses chords holds none of them in memory. Decoded, the 17 notes take
  about 18 MB, freed when Chords is turned off. A play that starts before they're ready brings chords
  in at the first downbeat after, as the drone does with a loop still building.

### D7. The keys are rendered on the audio thread

The keys voice is an `AVAudioSourceNode` on the main mixer, like the drone (0352 D5), not a pool of
player nodes. A chord rings across many render slices. It must be cut short when the next strike
comes, and a note between two recorded ones plays faster or slower. All of that is done where the phone
asks for audio, so it can't run dry with the screen off. The rules of `docs/audio-gotchas.md` apply in
full.

- **A note between two recorded notes** is the nearest recorded note, played up to a semitone faster or
  slower, as a sampler does. The examples placed every such note within 4 cents of its name.
- **A strike holds until the next strike**, and then its notes are damped over 0.1 s, as in the
  examples. Stopping, or turning Chords off, damps the same way.
- **Strikes are placed by the scheduler**, from the timeline the click and the drone keep to (0325), and
  handed to the audio thread as versioned states, as the drone's are (`DroneFeed`).
- **Changes** take effect at the next downbeat: an edited bar, Start from (from its first bar), Bars, a
  new rhythm, the key or Transpose. Turning Chords on brings it in at the next downbeat. The level
  changes at once.
- **Far enough ahead with the screen off.** The first phone pass heard the chords lag on about every
  third bar with the screen locked, though the keys sounded right. A locked phone renders 85 ms at a
  time, and a strike can't be placed before what the audio thread may have rendered plus one more slice
  (the drone's margin, 0352 D5). The scheduler meets a beat when it comes within the click's 100 ms
  look-ahead, which, with the render head moving 85 ms at a time, can be as little as 15 ms before it:
  so most strikes on the beat were placed late, up to about 90 ms, and which ones depended on where the
  bar fell against the slices. (The drone's ADR had seen it coming: a downbeat is usually inside the
  reach when its click is queued.) Now, while the keys play, the look-ahead is three of the latest
  slices and a little more whenever that is longer than 100 ms: 267 ms at 48 kHz on a locked phone,
  100 ms awake (`MetronomeScheduler.horizonFrames`, amending 0325). A change made on a sleeping phone
  takes longer to be heard, but a sleeping phone can't be touched. In the moment the phone falls
  asleep, one strike may still be late. A test plays a minute on the real timeline with a phone that
  locks after 4 s, the audio thread a whole slice past the render head: at 100 ms more than five
  strikes in every run are late, and at the new look-ahead at most one. A strike on an *and* was never
  late, since the timeline reports it with its beat, half a beat sooner. A Debug build shows the keys'
  readings under the strip: strikes, late ones, the latest slice, the look-ahead and the most it reached
  this play, since the latest is back to 100 ms by the time the phone is unlocked to read it. On the
  second phone pass, locked: one strike of 78 late on the first play, in the moment the phone locked,
  and none after. (Since 0362 D8, asleep and for 3 s after waking, the look-ahead also covers half a
  second of a fill waiting: on the guitar's phone pass the fills waited 300 to 370 ms as the phone slept
  and woke, and a strum came in late on unlocking.)

### D8. The Chords tile and page

- **A Chords tile** on the stopped screen says its setting: the chords in order, a chord held across
  bars named once, four at most, then the rhythm, such as "A–E–F♯m–D · Two-feel" or
  "A7–D7–A7–E7… · On 1". It has a power button, and tapping it opens the Chords page (0353 D3).
- **A Chords page** in the band sheet, beside Mix, Click and Drone, holds the *Play chords* switch, the
  bars and their picker (D1), Bars, Start from and Key (D5), and the rhythm (D2), as the mockup draws
  them. When the chords come in (at the next downbeat, and on when the click drops out) is behind an ⓘ
  beside the switch's name, since it is read once and the page is full (Tomisin, 2026-12-11).
- **The band sheet opens at full height** (Tomisin, after the second phone pass; amending 0353 D5's
  half height). The Chords page needs the room: at half height Key and Start from sat below the edge
  under a long loop, and the sheet had to grow while a list was open. The screen behind is no longer in
  reach while the sheet is up; the click plays on under it, and Done brings Start and the tempo back.
  **The Mix page's faders hang from just under the page's line, 310 pt long** (150 pt at least, where
  a small phone or large text leaves less room). Tomisin drew where their tops should be on a
  screenshot: stretched to fill the page they read too long, and 150 pt, centred, looked lost in it.
  The bars show three rows, the blues' twelve, before the strip scrolls.
- **The Ramp sheet opens at full height too, and its Off is a switch** (Tomisin, the same pass;
  amending 0353 D4 and the panel's Off / By Bars / By Time control): *Ramp the tempo*, then *By Bars*
  or *By Time* once it's on. Turned on, it arms in the unit it last had, as the tile's power button does
  (`setRampOn`).
- **Mix gains a Chords fader** and power button (0353 D5).
- **The settings are app settings**, kept like the drone's, so the metronome opens as it was left.
  Presets save them when presets save the band (0353's slice 3).
- **While playing**, the screen is unchanged until the playing view (0353's slice 2) brings the chord
  card.

### D9. Sound credits

**Settings ▸ Help & About ▸ Sound credits**, under Help & FAQs, lists only the sounds the app ships. This slice
lists Meta Piano. The drum and guitar libraries join when their sounds ship. The draft wording:

> Red Moon's instruments are recordings their makers gave to the public domain. Thank you to:
>
> **Keys:** Meta Piano, by Meta Platforms, from Meta Open Sound. Released under CC0.
>
> None of these makers is connected with Red Moon or endorses it.

The library's name links to where it was published. The app uses no third-party code packages, so the
screen lists no software licences.

## Not decided here

- **Two chords in a bar**, which come with beat lengths (D4), in their own change after the playing
  view.
- **Saving the bars as a progression** for drills. Start from reads progressions; nothing here writes
  one.
- **Dynamics:** whether strikes vary in strength, and so whether the soft and hard keys ship (D6).
- **Swung chords under a quarter-note click** (D2).
- **Turning the band down while a take records** (backlog, 1.7 rule 10). It is owed for the drone and
  the chords together.
- **Guitar chords**, which wait for the strum data and the four muted strums.

## Consequences

- The app grows by about 1.4 MB, from about 20 MB.
- The engine gains a third voice and a second real-time render path. The drone's renderer is the model
  for it.
- The first files made from the libraries enter the repo (D6). Every one of them is traced to its
  source by `provenance.json`.
- The metronome keeps chords of its own, apart from My progressions. A loop written here isn't in
  Toolkit, and a progression changed in Toolkit has to be filled in again to be heard here.
- The playing view (0353's slice 2) follows, with chords to show.

## Verification

To come with the build:

- **Pure logic, unit-tested:** the voicing (D3); the strike positions of each rhythm, and of Mix with a
  seeded random source (D2); beats from bars (D4); Start from, built-in and saved, with and without a
  tonic, and past 64 bars (D1, D5); Bars adding and taking away (D1); Key moving and renaming the
  chords, empty bars included (D5); the tile's text (D8); and the chord-type table (D3).
- **The engine:** strikes rendered offline land on their sample, a strike damps the one before it, and
  an edit during a play is heard from the next downbeat with the loop keeping its place.
- **On the phone before the slice is called done**, with the screen off and sound on the speaker, as
  `docs/audio-gotchas.md` asks: no late strikes and no gaps, with the screen measuring itself.
- **By ear:** Tomisin hears the chords in the app against the examples chosen from.
