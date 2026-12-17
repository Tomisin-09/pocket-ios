# ADR 0376 — A piece follows its loop when the loop is resized: count the new part, take out what's left outside

- **Status:** Accepted 2026-12-17. Tomisin found it on their phone: after transcribing a loop and then making
  it longer, there was no good way to fill in the new part of the transcription. I recommended this and
  they accepted it (*"I'm happy with your recommendation"*). They only hit the longer case. The shorter one
  is *"a possibility with other users"*, and they have shortened a loop themselves. Some details are mine,
  each said where it's decided:
  - D2: the smallest change the card mentions, 0.25 s.
  - D3: the lead-in is two beats at the song's tempo (1.5 s with no tempo), and a tap just before the
    new part's edge counts as part of it.
  - D4: saving a new part keeps the piece it replaces as an earlier version, as every count's Save does.
  - D5: *No new notes* is how you tell the card a longer loop added nothing.
  - D6: a trim keeps the whole piece as an earlier version, and takes out notes on one side only up to
    where the piece was counted.
  - D7: Name the notes opens on the first unnamed note.
  - D8: pieces saved before this get their span from the loop's span history (0199).

  Built on `pocket-553-count-the-new-part`.
- **Date:** 2026-12-17
- **Amends:** ADR 0374 — **D1**: the Count step is *next* again once the loop has grown since the piece
  was counted. Every other step that would be next waits as *later*, so there's still only one next.
  **D3**: under the piece, the card says when the loop and the piece no longer match, with *Count the new
  part* or *Take them out*, and *Name the notes* opens on the first unnamed note. The rest of D1 and D3
  stands.
- **Relates to:**
  - 0225 D3: taps are song seconds. The span a piece was counted over is in song seconds too, so the notes
    that stay inside a resized loop never move.
  - 0231: *Recount a stretch* stays rejected. It threw away the names in the stretch. Counting only the
    part that was added throws nothing away.
  - 0233 D3, 0375 D1: every count you save keeps the piece it takes over from.
  - 0199: the span history, read once to give older pieces their span (D8).
  - 0070: nothing is graded. The lines say what changed, never whether anything is wrong.
  - 0090: the sheet is presented from the body root.
  - 0318: Save says when it fails.
- **Schema:** none in SwiftData. A piece gains one optional field in its JSON, `span` (D1), as 0310's
  `copiedAt` did. An older build ignores it, and the archive carries it with the piece.

## Context

A loop's piece is a list of taps in song seconds (0225 D3). Moving the loop's start or end changes
nothing in the piece. That part works: the notes inside the new bounds are still in the right places. What
was missing was any way to deal with the rest:

- **Made longer**, the new part has no notes. *Count again* recounts the whole loop and starts the names
  from nothing (the old piece is kept, but its names don't carry over). *Missed a note?* adds notes one
  at a time, and past the last note it reaches only 1.5 s (`PassCorrection.edgeReach`). Filling three
  seconds of new music means doing it again and again from the newest note.
- **Made shorter**, the notes past the new edge stay on the tab. The only way to remove them is *Take note
  N out*, one at a time.

The piece didn't record which bounds it was counted over, so the card couldn't tell a loop that grew by
3 s from a last note that rings for 3 s.

## Decision

| # | Decision |
|---|---|
| **D1** | **A piece records the span it was counted over**, `span`, in song seconds: the loop's bounds when the count was saved. Saving a count sets it, *Count the new part* (D3) widens it on that side, a trim (D6) narrows it, and a copy the map writes (0232 D16) takes the bounds of the loop it writes into. Naming changes nothing about it. A piece with no span reads as spanning its loop as it is now. |
| **D2** | **The card works out how the piece fits the loop now**, each time it's drawn, from the loop's bounds, the span and the taps (`PieceFit`). Nothing more is stored. The loop **has grown** at an edge when it reaches at least 0.25 s past the span there: less than that is a nudge of the bounds, not a new part. A note is **outside** the loop when it's more than 0.05 s past either edge. |
| **D3** | **Count the new part.** Under the piece, a grown loop gets *The loop is longer than when you counted it: 3.2 s more at the end.* (*at the start*, or *2.1 s more at the start and 3.2 s at the end*) and the button **Count the new part**. It opens the count sheet, titled *Count the new part*, and the loop plays only the added part, with a lead-in: two beats at the song's tempo, or 1.5 s with no tempo, and never past the loop's other edge. At the end, the lead-in comes before the new part. At the start, it comes after, so you hear the new part run into what you counted. Each pass row shades the lead-in. A tap there isn't counted, and the pad says *Wait for the new part* (at the start, *That part's counted*). A tap up to 0.06 s before the new part's edge counts as part of it, as a tap that close to the loop's seam counts for the next pass (`TapTally.earlyWrap`). With both edges grown, the button counts the start first, and the card offers the end after. |
| **D4** | **Saving adds the pass to the piece.** The pass's taps join the piece in use in time order, unnamed, and every name already given stays. A join that no longer fits is taken off, as a correction does (0231 D4). The span widens to the loop's edge on that side, and the piece is dated now. The piece as it was is kept as an earlier version, as every count's Save keeps one (0233 D3). VoiceOver says *Added 5 notes. Next, name them.* |
| **D5** | **No new notes.** A longer loop may have added only a ringing tail. With no pass to save, the count sheet offers **No new notes**, which widens the span and adds nothing, so the card stops asking. VoiceOver says *Nothing added. The piece covers the whole loop.* |
| **D6** | **Take them out.** A loop with notes outside it gets *3 notes are past the loop's end now.* (*before the loop's start*, or *outside the loop* for both) and the button **Take them out** (*Take it out* for one). It takes those notes off the piece, along with their names and any join they break, and narrows the span to the loop. The whole piece is kept as an earlier version, and the card says *Took 3 notes out. The whole piece is in Versions.* until you leave. It never happens by itself: shortening a loop to drill one bar is common, and the rest of the tab is still yours. When no note would be left, the line is *None of this piece is in the loop now.* and there's no button. *Count again* is already on the card. |
| **D7** | **Name the notes opens on the first unnamed note**, or on the first note when none or all are named. After *Count the new part*, that's the first new note. |
| **D8** | **Pieces saved before this** get a span once, at launch, beside the other backfills: the loop's span at the time the piece last changed, read from the span history (0199). If the history has no change after that time, the span is the loop's bounds now. A loop resized and then named again before this build can't be told apart from one that always had those bounds, so its card says nothing. *Count again* and *Missed a note?* work there as before. |

### Rejected

- **Trim the piece as soon as the loop is shortened.** Shortening a loop to drill one bar is common, and
  doing that would delete the rest of the tab.
- **Count the new part with the whole loop playing, counting only the taps past the old end.** You'd wait
  through every note you'd already counted on every pass.
- **No lead-in: loop the new part alone.** It starts wherever the old loop happened to end, often in the
  middle of a note, with nothing to show where you are.
- **Let *Missed a note?* take many taps and reach the loop's end.** Cheaper, but it only helps a longer
  loop, and only from the last note. You still hunt for where the new part starts.
- **Guess the old bounds from the notes**, such as the gap after the last note. A last note that rings
  looks just like a loop that grew, and the card would ask about a part with nothing in it.
- **Detect the new notes.** Nothing listens for notes (0225). The taps are yours.

## What stays out

- No waveform (0104 E2).
- Nothing compares passes for you (0225 D2), and nothing is graded (0070).
- The song map and the Journal show the piece as they did. A note outside its loop is drawn where it is.

## Consequences

- **Pure and unit-tested:** `PieceFit` (`Core/Theory`) holds D2's reading, the new part and what it plays
  and counts (D3), the merge (D4, D5) and the trim (D6), with `PieceFitTests`. `TranscribeCard` gains the
  lines, the Count step's rule and the first note to name (D7), in `TranscribeCardTests`. The backfill's
  rule, the span at a time from a loop's history, is in `PieceSpanBackfillTests`.
- **The player loops a stretch:** `LoopRunModel.setStretch` re-arms the engine on a stretch in place of the
  loop's region, and `ContinuousLoopPlayer.focus(on:)` sets it while stopped. The host focuses the player
  when the sheet opens and puts the loop's region back when it closes. Nothing else plays a stretch.
- **The count model** takes an optional `NewPart`. Its region, grid and dots follow what plays, it drops a
  tap in the lead-in with a nudge, and Save merges into the piece instead of replacing it. The host keeps
  one for the part being counted, so its passes last the visit, as 0374 D5's do.
- **The seed:** `-seedGrownLoop` gives *Verse riff*'s piece a span that ends before the loop does, and
  `-seedOverhang` puts two notes past its end. `CountTheNotesUITests` drives *Count the new part* and
  *Take them out*.
- **Docs:** the manual's Transcribe card paragraph, PROJECT.md, the CHANGELOG, and the reshoot notes (the
  card with a line, and the sheet in this mode).
- **Owed:** a phone pass: extend a lick, count the new part at speed and slowed, and name it.
