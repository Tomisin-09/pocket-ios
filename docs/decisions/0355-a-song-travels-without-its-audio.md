# ADR 0355 — A song travels without its audio

- **Status:** Accepted — decided by Tomisin on 2026-12-10, in conversation: *"it's about the
  facilitation of illegal file sharing and I believe that the app is capable of this … We can share
  the loops and annotations but to get the file itself, they'd have to do it outside of Red Moon or at
  least it wouldn't be enabled by us."* Built on `pocket-529-loops-travel-without-audio`.
- **Date:** 2026-12-10
- **Amended by:** ADR 0395 (2026-12-24) — *Not decided here*: putting received loops onto a song the receiver already has
  is decided, and built. **D4** stands for a song they don't have.
- **Amended by:** ADR 0392 (2026-12-24) — **D2**, **D3**: a second carrier beside `.redmoonpractice`, a link, with the same
  contents. D1 stands: no audio.
- **Amends:** ADR 0236 — **D1**: a third thing Red Moon is not, a courier (D1 here). **D4**: a song
  goes with its loops, markers and tempo and without its audio, and can be sent whether or not Red Moon
  keeps a copy (D2). **D6**: a routine's songs go the same way, and every song a block plays can go
  (D3). **D8**: nothing writes a pack any more; one already sent opens for its practice, not its audio
  (D5). D2, D3, D5, D7 and D9 stand · ADR 0188 — **D3**: the pack type stays declared so a pack already
  sent still opens, and nothing writes one; kind `song` now travels in a `.redmoonpractice` (D2).
  **D4**: with *Include the songs* on, a routine's songs travel as records without audio and its blocks
  bind to them (D3), so "audio never leaves the device" holds for this door again.
- **Relates to:** 0150 (the legal review it waited on, which never happened) · 0152 (relink, and its
  different-length warning, which is now the receiver's check) · 0148 (the kept copy, no longer needed
  to send) · 0181 (a restored song already arrives without audio, D4) · 0273 (the audio door in,
  unchanged) · 0064 (no hosting, unchanged) · 0258 (the Audio file screen, where both rows stay)
- **Schema:** none. No `@Model` changes and no change to `SharedPractice`'s fields. A sent song's
  `SongRecord.audioFileName` is `nil`, and kind `song` now appears in a JSON file.

## Context

ADR 0236 let practice leave the phone as files. It decided the question ADR 0150 had parked, on the
owner's judgement and without the legal review 0150 asked for, on one frame: Red Moon is a tool, so
as long as it never hosts a file and never sells export as a way to share music, the player is the
host of whatever they send.

Two of its features did more than hand a player their own work. **Send this song** zipped the song's
audio into a `.redmoonpack` beside its loops and markers, and **Send this routine** with *Include the
songs* on did the same for every song its blocks played. At the other end, Red Moon opened the pack,
showed *Add this song?* and copied the recording into the receiver's library.

Most songs players import are commercial recordings. A built-in way to move one from one person's
library into another's, with a preview and an **Add** button, is the thing App Review guideline
5.2.3 means when it says an app should not *facilitate illegal file sharing*, whatever the button is
called. Avoiding the word *share* (0236 D1's word list) changes the label, not what the feature does.

The app is not on sale yet (availability is off), so packs exist only on testers' phones. Changing it
now costs the least it ever will.

## Decisions

### D1 — Red Moon never carries a recording from one person to another

0236 D1 said Red Moon is not a **host** and not an **inducer**. It is not a **courier** either: no
feature takes audio out of one player's library and delivers it into someone else's Red Moon.

The test is whether audio leaves one player's Red Moon for someone else's. What falls on each side:

| Goes | Stays as it is |
|---|---|
| The audio inside **Send this song** (D2) | **Export take…**: the player's own recording (0236 D2) |
| The audio inside **Send this routine** with its songs (D3) | **Export audio file only…**: the player's own file, handed back to them as Files would, with no Red Moon waiting at the other end (0236 D3) |
| Reading audio out of a pack (D5) | Tabs as text or PDF: no audio (0236 D9) |
| | Audio shared in from another app: a file already on the phone, from wherever the player got it (0273) |

What the receiver needs to practise the song, the recording itself, comes from outside Red Moon: their
own copy, got however they get music.

### D2 — A song sends its loops, markers and tempo, not its audio

**Send this song…** sends everything 0236 D4 sent except the audio file: title, artist, album, genre,
year and key; the tempo and beat grid; every loop with its settings; every marker with its sections.
What stays with the sender is unchanged, and **the audio file** heads that list on the send screen.

- **`audioFileName` is written `nil`.** It names a file on the sender's phone, and nothing in the file
  is that file now.
- **`duration` still goes.** It is what the receiver's copy is checked against (D4).
- **It travels as a `.redmoonpractice`**, the JSON file, with kind `song`. With no audio there is
  nothing for a zip to hold. It is named the way a routine's or a drill's file is.
- **Any song can be sent.** Nothing needs the copy Red Moon keeps, so the row shows on every song's
  Audio file screen, including one whose audio is missing or linked in place. *Export audio file
  only…* still needs the kept copy, and shows only when there is one (0236 D3).
- **The name stays *Send this song…*.** The song is what Red Moon knows about the recording, and the
  send screen and the Audio file screen's footer both say the audio stays.

### D3 — A routine's songs travel the same way

*Include the songs* stays, on by default. With it on, each song a block plays goes as D2 sends it, and
the blocks are bound to them on arrival, as before. The file is a `.redmoonpractice` either way.

- **Every song can go,** so the *Can't go* rows and their note go: they marked songs Red Moon had no
  copy of, and a copy is no longer needed.
- **The size line goes.** Songs without audio are a few kilobytes. The switch's note says the songs go
  with their loops and markers and that the receiver adds their own copy of each recording.

### D4 — The receiver brings the recording

A received song lands the way a song restored from a backup does (0181): everything D2 carries, a new
`sourceID`, no audio and no waveform. Its length is the sender's.

- **Opening it shows the missing-audio notice**, and **Find the file** points it at the receiver's own
  copy (0152). A copy more than a second off the sender's length gets 0152's warning that the loops and
  markers may not line up. That warning is the only check: Red Moon doesn't compare audio and can't
  (0236 D5).
- **The notice gets a third cause.** It named two: Red Moon's copy is gone, or a pre-0148 link broke. A
  song with neither a copy nor a link now reads *There's no audio for this song on this device yet. A
  song someone sends you arrives without its recording.* That is true of a received song, and of the
  rare restored song that never had a copy of its own.
- **The preview says so before Add**, and the routine preview's songs section says it for each song.
- **The *Added* alert offers Open** for a song, as 0273's does for shared audio, so Find the file is
  one tap away.
- **A routine's blocks bind to its arrived songs** and play once their audio is found.
- **Decided in the build: the demo song is told apart by its id.** The three players (the song
  player, a loop run, a play-along) read a song with neither a copy nor a link as the demo song and
  played a generated arpeggio for it. A received song is exactly that, so it would have played a
  made-up tune instead of asking for the file. They now play the arpeggio only for the demo's id
  (`Song.playsGeneratedSample`), as the starter track is known by its id, and every other song with no
  audio shows the notice. A restored song that never had a copy gets the notice too, where it got the
  arpeggio before.

### D5 — A pack already sent still opens, without its audio

Nothing writes a `.redmoonpack` any more. The type stays declared, as an exported type and a document
type, so a pack a tester already holds still opens in Red Moon.

- **Reading one reads `practice.json` and nothing else.** The `songs/` folder is never unpacked, and
  the song or routine lands as D4 says.
- **A build from 1.4 to 1.6.1 refuses the new files.** Sent a D2 song or a D3 routine with its songs,
  it says *This file says it holds a song, but the song or its audio is missing* and adds nothing. Those
  builds are only on testers' phones, and updating fixes it.

### D6 — The rest of 0236 stands

Takes (D2), *Export audio file only…* (D3), copy names (D5), the sender's name (D7) and tabs (D9) are
unchanged, and so is D1's word list.

## Not decided here

- **Putting received loops onto a song the receiver already has.** A student who already has the
  recording in Red Moon gets the teacher's song as a copy beside it (0236 D5), and Find the file opens
  Files, which can't reach Red Moon's own copy. If that proves clumsy, the next step is a choice on the
  preview: add these loops and markers to the song you have.
- **A sender's own recording travelling with them**, such as a teacher's backing track, on the sender's
  word that it is theirs.

## Consequences

- **The build that goes public must carry this.** 1.6.1 (15), submitted on 2026-11-26, still writes
  packs with audio.
- **The privacy texts change.** *A song with its loops and markers* still leaves when the player sends
  it, but without audio. The in-repo policy changes here; the live one on the `site` branch is a
  separate PR.
- **The manual changes** (0165): Song details › Audio file, Send this song, Send this routine, the two
  receive previews and the missing-audio notice.
- **The "teacher sends a whole lesson" case is weaker.** A student who only has a song on a streaming
  service can't use the loops until they have a file of it. That is the trade this ADR makes.
