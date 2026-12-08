# ADR 0348 — The Done screen's tempo card keeps what you set, and the note records the move

- **Status:** Accepted — Tomisin, 2026-12-08: *"when you finish an exercise, change the command tempo
  and then decide to record how clean it felt, the command tempo changes are discarded, could we
  change this behaviour?"* and *"if a journal entry is made and the command tempo is changed, could
  this change be recorded in the journal entry itself?"* Built on
  `pocket-521-loops-in-practice-and-done-card`.
- **Date:** 2026-12-08
- **Amends:** ADR 0134 — §2's live re-lean now applies only while the card is off. Switched on, the
  card holds the lean it opened with, and no rating moves, resets or hides it (D1, D2). §2's table,
  the unrated default and the rating-3 dead band stand for a card that is off.
- **Amends:** ADR 0038 — a note written on a Done screen keeps one more thing beside its snapshot:
  where the screen moved the command (D3). The snapshot is still fixed at writing, and still the run
  as played.
- **Schema:** two additive optional columns on `JournalEntry`, `commandBpmMovedTo: Int?` and
  `commandTempoMovedTo: Double?`, with no declaration default (CoreData 134110; ordinary work under
  ADR 0189). The archive's `JournalEntryRecord` gains the same two optional fields, with no
  `schemaVersion` bump.

## Context

The Done screen after a run asks *How clean did that feel?* and offers a card, off by default, to
change the command tempo. ADR 0134 §2 made the rating lean the card: unrated, either way; 1–2, down;
3, no card; 4–5, up. Each change of lean re-seeded the command value, dropped a warm-up or reach set
by hand (ADR 0333 D3), and switched the card off. That was written for a player who rates first and
then opens the card, and it stopped a raise value being carried into a settle card.

A player who opens the card first lost their work. Unrated, the card opens neutral; they step command
to 104; then they rate the run 4, and the card re-leans to raise, resets and switches off. On Finish,
nothing moves. A rating of 3 took the card away altogether.

Separately, a note written on that screen is saved **before** the move lands, on purpose (ADR 0250):
its snapshot is the tempo the run was played at and the rating given at it. So the note recorded the
played tempo and nothing about the move made in the same breath.

## Decisions

### D1 — The rating leans the card until it is switched on

Switching the card on holds the lean it opened with. While it is on, a rating tap changes nothing in
it: the headline, the range, the command value, and a warm-up or reach set by hand all stay.
Switching it off lets go, and the card follows the rating again. If the rating has changed since, the
card re-seeds to the new lean, as §2 had it. The rule is pure: `CommandOffer.cardStance(mastery:anchors:held:)`.

### D2 — A rating of 3 cannot take away a card that is on

Off, 3 is still the dead band and there is no card. On, the card stays. The player has answered two
questions separately, and the app does not arbitrate between them (ADR 0070).

### D3 — The note keeps the move beside the tempo it was played at

When the Done screen commits a command move together with a note, the note keeps where the command
moved to: BPM for an exercise, a song fraction for a loop, the same units as its snapshot. The
snapshot itself is unchanged. The note is still written before the move, so its tempo and rating are
the run as played.

Only the command is recorded, which is what was asked for; a warm-up or reach change is not. Only a
note records it: a move with no note writes nothing to the journal. All three Done screens do it,
standalone exercise, standalone loop and a routine block, through `JournalWriter.add(…commandMove:)`.

### D4 — It reads as a move

On the Journal feed and in a unit's journal, the snapshot line shows from and to, in the form the
card itself uses: `96 → 102 BPM · 16ths` for an exercise (the Done screen moves the tempo, never the
rhythm), `●●○○○ · 90% → 85%` for a loop. The entry's editor adds a **Moved command to** row under
**Command tempo**. A note whose command didn't move reads exactly as before.

### D5 — Older notes are not back-filled

Notes written before this have no move, and none is invented for them: the snapshot is a record, not
a reconstruction (ADR 0038). An archive written before this restores its notes without one.

## Consequences

- **The card can disagree with a later rating.** A card switched on leaning up still says *Increase
  the command tempo* after the run is rated 2. That is the player's own pair of answers. Switching the
  card off and on again re-leans it.
- **A thread's first and latest readings** (`JournalTimeline.reading(of:)`) still read the tempo
  played, not the move. A note's reading is where things stood when it was written. Whether a thread
  should read the move is not decided here.
- **The practice log is unchanged.** It logs the command the run was played at (ADR 0117).
- **Manual:** the Done screen's paragraph in Exercises gains how the card and the rating interact;
  the journal's *What a note remembers* gains the move.

## Alternatives considered

- **Re-lean the copy but keep the values.** Rejected: a settle card holding a value above command is
  the contradiction §2's reset existed to prevent, and narrowing the range would have to clamp the
  player's number anyway.
- **Ignore the rating entirely once anything on the card is touched**, rather than once it is
  switched on. Rejected: harder to see, since the toggle is the visible commitment and touching the
  card is not.
- **Append the move to the note's text.** Rejected: the text is the player's own words and is
  editable. The move is a fact about the run, so it sits with the snapshot, which is neither.
- **Write the note after the move, so its snapshot is the new tempo.** Rejected: it would lose the
  tempo played, and the rating, which the move sets aside (ADR 0250).
