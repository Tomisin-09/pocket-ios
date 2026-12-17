# ADR 0374 — Count the notes opens its own sheet, from a *Transcribe this lick* card

- **Status:** Accepted 2026-12-15. Drawn from the playable mockup Tomisin tried and accepted (*"I've tried
  it and I'm happy with it!"*), and built beside 0373 on one branch at their word (*"I think I want to fit
  all the transcription related features within one branch"*). Some details are mine, each said where it's
  decided:
  - D1: the card's title follows the loop's type, and a Chords loop has two steps.
  - D3: the card doesn't repeat *3 to name*.
  - D4: *Show beats* keeps its name, and moves under the controls when the row is too narrow.
  - D5: Cancel and a swipe leave the loop as it was, and Save stops it.
  - D5: there's no toast after Save. VoiceOver hears the toast's words instead.
  - D3: in another key, *Count again* sits beside the naming button.

  After trying it on their phone, Tomisin asked for a bigger pad, up to where the thumbs reach holding the
  phone in two hands (D4).

  Built on `pocket-547-repeat-and-all-named`.
- **Date:** 2026-12-15
- **Amends:** ADR 0225 — **D1**: Count the notes is a sheet. It opens from the *Transcribe this lick*
  card, and the card is now the section all three hosts get, under *Note what you hear*. **D6**: *Saved on
  this loop* becomes the card's piece. The rest of D1 and D6 stands, including that there's no waveform.
- **Amends:** ADR 0234 — **D1**: *Save* moves to the count sheet's bar. *Name the notes* moves to the card,
  where it's still the only way in. **D2**: the small ▶ moves into the count sheet beside the tempo, and
  still calls `LoopTransport.toggle`. The rest stands.
- **Amends:** ADR 0254 — **D2**: the door under *Name the notes* in *Saved on this loop* moves to the card,
  above *Name the notes*, and fills once every note is named. The gate is the same, and so is the rest of
  D2.
- **Relates to:**
  - 0233 D4: the Versions row moves with the piece, unchanged. 0375 changes it.
  - 0373 D5 and D7: the card reuses the green *✓ All N named* line and its words.
  - 0305 D5: in another key the names stay hidden, inside the card.
  - 0229 and 0232: the Journal's Pieces and the song map, which the card's line promises.
  - 0070: nothing is graded.
  - 0318: Save says when it fails.
  - 0090: sheets are presented from the body root.
  - 0104 E2: there's still no waveform.
- **Schema:** none.
- **Amended by:** ADR 0375 (Versions are other ways to play it, 2026-12-15) — **D3**: the Versions row
  shows once there's a piece, because *Play it another way* is in there, and the footer reads *The song
  map, its tab and the Journal's Pieces show this one. Other ways to play it live in Versions.* The rest of
  D3 stands.
- **Amended by:** ADR 0376 (A piece follows its loop when the loop is resized, 2026-12-17) — **D1**: the
  Count step is *next* again once the loop has grown since the piece was counted. **D3**: under the piece,
  the card says when the loop and the piece no longer match, with *Count the new part* or *Take them out*,
  and *Name the notes* opens on the first unnamed note. The rest of D1 and D3 stands.

## Context

Tomisin noticed that nothing in Active listening says it's a transcription tool. Count the notes was a long
section: the count, the pad, the pass rows, the beats, *Clear · Save*. *Saved on this loop* sat under it
with the piece, *Name the notes* and *Watch it on the neck*. Three things went wrong with that layout:

- The pad sat in the middle of a scrolling Form, so a scroll that started on the pad counted as taps
  instead of scrolling.
- The big play button was a scroll above the pad, which is why 0234 D2 added a small ▶.
- The steps of the work (count it, name it, see it as tab) were never said anywhere. A player had to find
  them from two section headers.

The mockup moved counting onto a sheet of its own and left one card on the screen. The card says what it's
for and where you are: Count · Name · Tab.

## Decision

| # | Decision |
|---|---|
| **D1** | **One card, where the two sections were.** Count the notes and *Saved on this loop* become one section, the *Transcribe* card, under *Note what you hear*. Its title says what it's for, by the loop's type: *Transcribe this lick*, *this riff*, *this passage*, or *this loop* for a loop with no type. A Chords loop's card is *Transcribe these chords*. A row of steps heads the card, **Count · Name · Tab**, and each step is done (filled, ✓), next (ringed, bold) or still to come (grey). Count is done once a piece is saved. Name is done once every note has a name, which is 0373's *all named*. Tab is done once every note is on the neck. A Chords loop has two steps, Count and Name, because a progression named by ear is finished there (0373 D7's reading). The screen's opening line says the same thing in words: *…or work out its tab below* (*its chords* on a Chords loop). |
| **D2** | **Before a piece, the card shows what you'll get.** A blank tab, with the tuner's strings and *Your tab appears here*. Then the line *Count the notes in the lick, then name each one on the neck. It becomes tab, on the song map and in the Journal.* A Chords loop's line is *Count the chords, then name each one by ear. They go on the song map and in the Journal*, with no blank tab. Once a pass is counted, a third line appears: *2 passes counted this visit. They're still there when you open it.* Last comes the **Count the notes** button. |
| **D3** | **With a piece, the card shows the piece and the ways to work on it.** The piece is drawn as it is everywhere (`PieceDrawing`, 0234 D8). Once every note has a name, 0373's green *✓ All N named* line follows the drawing. Until then the card says nothing more, because the piece's own line already says *3 unnamed*. Below that come the snags, then **Watch it on the neck** (filled once all are named, quiet before), then **Name the notes** and **Count again** side by side, then the Versions row. The footer: *Counting again keeps this one as an earlier version. The Journal lists the one in use under Pieces.* In another key, the hidden names (0305 D5) keep their words and their button inside the card, with *Count again* beside it: a count doesn't depend on the key. |
| **D4** | **Counting has its own sheet.** *Count the notes* and *Count again* open one sheet, titled **Count the notes**. In order: **Cancel** and **Save** in the bar; the loop's name with *tap once for every note you hear*; ▶, the tempo's − and +, and **Show beats** in one row; the count; the pass rows; **Clear**, or **Undo clear**, with *Save keeps pass N*; and the pad, pinned at the bottom. The pad fills the bottom 36% of the sheet, up to where the thumbs reach when the phone is held in two hands (Tomisin's phone pass). With no rows yet, the rows' space says *Your passes appear here, one row each. When two agree, you have the count.* ▶ is 0234 D2's button, and the tempo is the screen's own, since there's one player (Watch's sheet has the same row). The key control stays on the screen, because counting works the same in any key. *Show beats* moves under the other controls when the row doesn't fit. |
| **D5** | **Save, Cancel and the visit.** **Save** does what it did (0233 D3): the pass becomes the piece in use, and any piece already there is kept as an earlier version. Then the loop stops, finishing any take first, and the sheet closes onto the card, whose steps have moved on. VoiceOver says *Saved, 6 notes. Next, name them.* **Cancel**, or a swipe down, closes the sheet and keeps everything. Passes are the visit's scratch paper (0225 D2): they outlast the sheet, but not leaving Active listening. The loop is left as it was. |
| **D6** | **Every host gets it.** The sheet hangs from `EarTrainingView`'s body root, as Name the notes' sheet does, so all three hosts have it: the loop's edit sheet, the Loops screen and a routine's ear block. The count follows the loop from that body, not from the sheet, so a loop started before the sheet opens counts from the right pass. |

### Rejected

- **Keep counting as a section, and only add the card's title above it.** The pad stays in the Form, where
  a scroll that starts on it counts as taps, and the play button stays out of reach.
- **Push counting as a screen.** A sheet keeps Active listening's loop playing behind it, and Cancel is one
  tap away.
- **A toast after Save**, as the mockup had. No other save in the app shows one, and the card it would point
  to is already on screen, its steps moved on.
- **A count readout on the card.** It's the sheet's job, and a number on the card would read as a score.

## What stays out

- No waveform (0104 E2, 0225 D1).
- Nothing compares passes for you (0225 D2).
- Nothing is graded (0070). The steps say what you've done, never whether it's right.

## Consequences

- **Pure and unit-tested:** `TranscribeCard` (`Core/Theory`) holds the steps and their states, the title
  and lines by loop type, the passes line, and what VoiceOver says after Save. `TranscribeCardTests`.
- **The card:** `TranscribeSection` replaces `SavedPieceSection`. It keeps the snag rows, the hidden names
  and the `count.saved.*` identifiers, so the tests that open Name the notes and Watch from it still find
  them. The steps are `TranscribeStepsView`, and the blank tab is `BlankTabView`.
- **The sheet:** `CountTheNotesSheet` replaces `CountTheNotesSection`. Its parts are unchanged: the count,
  `PassRowsView`, the beats line, the long-pass tip, Clear and Undo clear, and the pad. Save's failure
  alert (0318) moves into it.
- **The pad grows to fit its words.** `TapPad` drew its words over a fixed height, and at the largest
  text sizes they were cut off (*Tap each n…*), in the Form before and pinned now. Its words now size it,
  never below its old height, so it looks the same at the usual sizes. Each line lays out both its
  wordings, so the pad doesn't change height when the loop starts or a nudge shows, and its edge never
  moves under the thumb. Name the notes' *Missed a note?* pad is the same view and gains the same. The
  count sheet's pinned pad caps its words at the first accessibility size, as Practice Settings' pinned
  staircase does (0366): uncapped, it took half the SE's height and covered ▶ and the tempo. Since the
  phone pass the pad fills the bottom 36% of the sheet (`CountTheNotesSheet.padHeight`): 268 points on a
  402 × 874 phone, where it was 118. It's a share of the sheet's own measured height, so it holds on the
  SE and in landscape, and it's never under 118.
- **The host:** `EarTrainingView` presents the sheet, and follows `player.isPlaying` for the count.
- **0373's line** is `AllNamedCaption`, shared by Name the notes' strip and the card.
- **UI test:** counting is driven for the first time: count, Cancel and the visit's line, count again,
  Save, and the card moves on. The naming seed now also clears earlier versions and any piece on its other
  loop, so the counting test leaves nothing for the next one. It also checks that the pad's top is at least
  30% of the screen up.
- **Docs:** the manual's Count the notes and saved-piece paragraphs, Watch's doors, PROJECT.md,
  architecture and the design brief, and the CHANGELOG. The *saved-piece* figure and a new count-sheet
  figure go in the reshoot notes.
- **Owed:** the bigger pad on a phone, VoiceOver, and the reshoot. Tomisin tried counting on the sheet on
  their phone on 12-15, was happy with it, and asked only for the bigger pad.
