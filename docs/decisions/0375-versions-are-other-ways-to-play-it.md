# ADR 0375 — Versions are other ways to play it

- **Status:** Accepted 2026-12-15. Drawn from the playable mockup Tomisin tried and accepted (*"I've tried
  it and I'm happy with it!"*), and built with 0373 and 0374 on one branch at their word (*"I think I want
  to fit all the transcription related features within one branch"*). Some details are mine, each said
  where it's decided:
  - D3: a name by ear matches a placed note of that name, and two placed notes match only at the same
    pitch, octave included. Two versions named by ear alike read *Same notes*, since there are no frets to
    compare.
  - D5: Done keeps the copy only if something on it changed, and Cancel keeps nothing. Name the notes' line
    on a copy reads *Place each note where you'd play it this time*, because the copy starts with the
    frets of the one it came from.
  - D6: the line over Watch's neck shows only when the loop has more than one version.
  - D8: the map's Versions row still shows only once there's an earlier version.

  Built on `pocket-547-repeat-and-all-named`.
- **Date:** 2026-12-15
- **Amends:** ADR 0233 — **D3**: an earlier version can be named where it is, without using it first.
  Save keeping the one it takes over from stands, and naming the one in use still edits it in place.
  **D4**: the Versions sheet shows each version as a card that says where it sits on the neck and how it
  relates to the one in use, and offers naming, *Play it another way* and Watch. *Use this version* and
  *Delete* stand, and so does the map's Versions row. **What stays out**: editing an earlier version
  without using it is now in. Naming a version (*Live*, *Studio*) and two versions side by side stay out.
- **Amends:** ADR 0254 — **D2**: one more door. Each card in Versions opens Watch on its own version,
  behind the same gate, read over that version. **D4**: the lick drawn is the version on show. When the
  loop has more than one version with a note on the neck, pills over the neck switch between them while it
  plays. The rest of D2 and D4 stands.
- **Amends:** ADR 0374 — **D3**: the card's Versions row shows once there's a piece, not only once there's
  an earlier version, and the footer reads *The song map, its tab and the Journal's Pieces show this one.
  Other ways to play it live in Versions.* The rest of D3 stands.
- **Relates to:**
  - 0373 D5 to D7: each card's *✓ All N named* line, and the banner's Watch.
  - 0305 D5: versions are shown as you hear them, and Versions isn't offered in another key.
  - 0070: a relation says what differs, never which is right.
  - 0090: sheets are presented from the body root.
  - 0310: a copy kept from Versions is the player's own, never the map's.
- **Schema:** none. Versions are already kept on the loop (0233 D2), and a copy is one more of them.

## Context

On a guitar the same notes can be played in several places. A lick worked out at the 5th fret may be
easier at the 10th, or on other strings. 0233 kept earlier versions only as a way back: one in use, the
rest frozen, to be used again or deleted. In the mockup, Tomisin made them the other ways you play it.
Every version can be named. A version can be copied, to place its notes somewhere else. Each version says
how it relates to the one in use. And Watch plays any of them.

## Decision

| # | Decision |
|---|---|
| **D1** | **The Versions sheet has one card per version.** The one in use comes first, with a green *✓ In use* and a green edge, then the rest, newest first, each dated. A line at the top reads *Every count you save, and every other way you play it, is kept here. The song map, its tab and the Journal show the one in use.* Under the one in use: *The song map, its tab and the Journal's Pieces show this one.* |
| **D2** | **Each card** shows the piece drawn as the Transcribe card draws it (`PieceDrawing`), with where it sits under its count: *Frets 5–8 · G to B strings*, *Fret 7 · G string*, *Named by ear, not on the neck*, *Counted, not named yet*, or *Muted on the neck*. A Chords loop named by ear just says *Named by ear*. A card whose every note is named says 0373's *✓ All N named*. Then come **Name the notes**, **Play it another way**, and **Watch it on the neck** when the version has a note on the neck. An earlier version adds **Use this version** and **Delete**. The frets are where the fingers go: a grace note's start counts, and a bend's reach doesn't. |
| **D3** | **Each earlier card says how it relates to the one in use**, from the names alone, in its title: *Same notes, same frets* · *Same notes, played another way* · *Same notes* · *Same count · 2 notes differ* · *Same count · not all named yet* · *8 notes · a different count*. Notes are compared in tap order. Two placed notes are compared by the pitch they sound, each read against its own strings. Anything else is compared by its name, so *D♯* and *E♭* are the same note. A difference outranks a note that isn't named yet. A Chords loop says *chords*. It's never a verdict. |
| **D4** | **Naming an earlier version edits it in place.** It keeps its place in the list, and it's re-dated only if something changed. Name the notes says *A version you're not using. The song map keeps showing the one in use.* The one in use is named as before. |
| **D5** | **Play it another way** opens Name the notes on a copy of the version, on *Fret & string*, with the line *A copy to play another way. Place each note where you'd play it this time.* The copy starts with everything the version had, names and frets. **Done** keeps it as the newest earlier version, dated now, if anything on it changed. **Cancel** keeps nothing, and neither does Done on a copy left as it was, which would just be the version it came from again. |
| **D6** | **Watch from a card watches that version.** When more than one version has a note on the neck, pills over the neck switch between them while it plays, without stopping it: *✓ Frets 5–8* for the one in use, *Frets 10–13*, or *8 notes, frets 3–5* for a different count. A line under the loop's name says which is shown: *✓ In use · Frets 5–8 · G to B strings*, or the relation and where it sits. When Name the notes is opened from Versions, its all-named banner opens Watch on the version just named, or on the copy if Done kept one. |
| **D7** | **The card's Versions row shows once there's a piece** (*Versions · 1*), because *Play it another way* is in there. The footer reads *The song map, its tab and the Journal's Pieces show this one. Other ways to play it live in Versions.* |
| **D8** | **Versions from the map's tab sheet has no naming**, because no loop plays there to name against. Its cards offer Watch, Use and Delete. Opening Watch pauses the song first, as the map's own Watch does. |

### Rejected

- **Name an earlier version only by using it first**, as 0233 D3 had it. Using a version moves the song
  map, its tab and the Journal to it, which is a bigger step than naming it, and the mockup showed the
  player naming a version they weren't using.
- **A copy that starts unnamed.** *Play it another way* means the same notes placed elsewhere. The names
  come with the copy, so each chip says what's there, and the player moves only the notes they play
  differently.
- **Add the copy before naming it, and take it away on Cancel.** Nothing is added until Done, so nothing
  is left behind if the sheet is swiped away or the app is quit mid-way.
- **A verdict between versions** (*easier*, *better*). The relation says what differs, from the names
  (0070).
- **Pills on the map's stretches.** A stretch merges several loops' pieces in use (0289), but versions
  belong to one loop.

## What stays out

- Naming a version (*Live*, *Studio*). Its date and its line still tell versions apart (0233).
- Two versions on the neck at once.
- Versions in another key: the card has no Versions row there (0305 D5).

## Consequences

- **Pure and unit-tested:** `PieceVersionLines` (`Core/Theory`) holds where a version sits, how it relates
  to the one in use, and its pill. `PieceVersion` names a version: the one in use, or an earlier one by its
  place. `PieceVersions` gains `piece(_:)`, `replace(_:with:)` and `keep(_:)`. Tests: `PieceVersionLinesTests`
  and `PieceVersionsTests`.
- **The model:** `Loop.heardPiece(_:)`, `setHeardPiece(_:_:)` and `keepHeardCopy(_:)` read and write any
  version as you hear it, as `heardTranscription` does the one in use. `NamingRequest` carries its version
  and whether it's a copy. `CountTheNotesModel.request(for:)` makes one, and `finishNaming` writes to that
  version, or keeps the copy.
- **Versions** (`PieceVersionsSheet`, with a `PieceVersionCard` per version) presents Name the notes and
  Watch itself, from its root. Active listening hands it `VersionNaming` (its count and its player). The
  map hands it nothing, so the map gets no naming. Each host's `quiet` stops what plays before naming or
  Watch: the loop and any take in Active listening, the song on the map.
- **Watch:** `WatchOnNeckSheet(loop:version:)`. What a loop's sheet draws is one `Shown` value. Picking a
  pill swaps it, so the player and the clock carry on. The pills and the line are `WatchVersionPicker`.
  Watch now has seven doors.
- **`PieceDrawing`** takes an optional `detail` under its line, where a card puts where it sits.
- **UI test:** `PieceVersionsUITests` covers Cancel keeping no copy, then a copy with one note moved being
  kept on Done with its relation, then Watch on the copy, switched to the one in use while it plays.
- **Docs:** the manual's Versions, PROJECT.md, architecture, the design brief and the CHANGELOG. Back
  edges in 0233, 0254 and 0374.
- **Owed:** a phone pass, VoiceOver, and the reshoot (a Versions figure).
