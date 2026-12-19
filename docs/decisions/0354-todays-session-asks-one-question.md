# ADR 0354 — Today's session asks one question: how long have you got?

- **Status:** Accepted — design chosen by Tomisin on 2026-12-09 on the canvas *Today's session
  redesign* (https://claude.ai/artifact/JKPeR9iHiDi5HGKjHbw1sU), direction **B, One question**, with
  the Goals sheet drawn under it. Both open calls (D5, D6) and the Practice button (D7) were confirmed
  the same day. Built on `pocket-527-todays-session-one-question` on 2026-12-10, after the metronome
  work merged. Tomisin was offline for the build and asked for the details left open to be decided
  and written down here for review: those are marked **Decided in the build**.
- **Date:** 2026-12-10
- **Amended by:** ADR 0380 (2026-12-19) — **D2**: the away switch's line reads *Built from your loops and
  saved puzzles*, since a saved round of puzzles can be in an away session. It is no wider than the line
  below, so it is still one line.
- **Amends:** ADR 0171 D6 (the ranked list's one editable surface moves into the Goals sheet, and its
  own screen goes, D7), D8 (*This session* becomes the *Today* tab, D3), D10 (*Build from* and the
  read-only long-term section give way to two switches and a sentence, D4) and D11 (*Clear* goes,
  because today's goals clear themselves, D5) · ADR 0257 D2 (the Today's session card becomes Home's
  button, without the goal chips, D7) · ADR 0243 D4 (the way back to an unsaved session becomes a slim
  row under that button, D7) · ADR 0015 (a short-term goal now counts only on the day it was set, D5)
  · ADR 0113 Slice 2 (the profile's minutes no longer pick the planner's length; they mark one
  *Your usual*, D2)
- **Relates to:** 0139 O3 (the away constraint, unchanged as a parameter; only its switch moves, D2)
  · 0046 (the planner as the Practice side's main door) · 0072 (Generate's Quick fallback, kept for
  nothing-in-use, D4) · 0073 (every length always builds something) · 0090 (sheets by stable identity)
  · 0256 (the plan's lock on the door) · 0318 (a save the player asked for is never silent, D6) · 0070
  (nothing here grades)
- **Schema:** none. `Goal` keeps its `dateAdded`, which is what D5 reads.

## Context

Home's button says **Start today's session**, and it opened a form. The planner had grown to as many
as six sections: the length, the away switch, *Build from*, this session's goals with *Clear* and a
*Met* list, a read-only copy of the long-term list, and **Generate** at the bottom, which then opened
the review screen. Three taps and three screens before anything played, and most of the first one
was settings to read past.

Two things were also quietly wrong. Short-term goals were stored and never ended, so they piled up,
which is why *Clear* existed. And *Build from* had three segments to say which of two lists to use,
with a section hiding or showing depending on it.

On 2026-12-09 three directions were drawn: A, *Result first*, B, *One question*, and C, *No screen*.
Tomisin chose B.

## Decision

### D1. One question, then the session

The screen asks **How long have you got?** and offers three lengths, *Quick*, *Focused* and *Full*.
Each is a button: tapping one builds the session and opens it. There is no Generate.

The screen it opens is the review screen there already was, the provisional `RoutineDetailView`
(ADR 0243). It can be reordered, given rests, added to and trimmed, and it has **Save** in its
toolbar. Tomisin asked for exactly that to stay.

**Decided in the build:** that screen is unchanged. The canvas drew an *About N min* header on it.
The screen already shows its estimated length, and changing the routine editor that every routine
shares is a change of its own, not a side effect of this one.

### D2. What each length says, and the away switch

Each length shows its minutes, its name and an outline of what it is built as, from the preset
itself: *A warm-up and three blocks*, *A warm-up, six blocks and a play-through*. The count is the
preset's own, so the words can't drift from what gets built.

**Decided in the build:** a *block* here is a row of the session, the word a routine card already
counts in (*4 blocks · 2 rests*), so the count is the preset's items (3, 6, 12), not the planner's
internal 15-minute blocks (1, 2, 4). The first build counted the planner's and said *one block* over
a Quick session that opened with four rows.

The length the profile's *minutes a day* points at carries a **Your usual** tag. *It varies* marks
none: that answer says there is no usual. This replaces ADR 0113's use of the answer (its Slice 2),
which picked the planner's default length. With no default to pick, a tag is what is left of it.

**Away from your instrument** is a switch under the lengths, with one line under it: *Listening work
built from your own loops*. With it on, each outline says only how many blocks of listening work,
because away there is no warm-up and no play-through to promise (ADR 0139 O3). It resets each time
the screen opens.

**Decided in the build:** the ⓘ and the two-sentence caption beside the switch went. The switch sits
under the lengths now, and one line is what fits there without pushing them up.

### D3. The Goals sheet: Today and Long-term

Under the lengths, pinned to the bottom, a card says **Shaped by** and, in a sentence, which goals the
session will follow, with **Edit goals ›**. That opens the **Goals** sheet.

The sheet has two tabs, **Today** and **Long-term**, each with its count of goals in play. At the top
of each is one switch, **Use for this session**, with a line under it saying what that list does:
*Dealt first, before your long-term goals*, or switched off, *Off: this session leaves today's goals
out*.

- **Today** lists today's goals, newest first, with **Add a goal for today**. A goal opens the same
  editor as before. Swipe to delete.
- **Long-term** is the ranked list of ADR 0171: numbered rows, **Add a long-term goal**, a
  **Reorder** control at the head of the list, swipe to delete, and the met goals in their own section
  below. Everything the list's own screen did.

### D4. Two switches replace *Build from*

The two switches decide which lists the session uses. **The tab being viewed decides nothing.** A tab
that quietly meant *use only these* would change the session by browsing.

Both start on, every time the screen opens, because which goals suit this sitting is a fact about this
sitting, like the away switch. Today's goals are dealt first, then the long-term ones in rank order,
as before (ADR 0171 D3).

With both off, or with nothing on either list that is switched on, the session is the quick, due-based
one (ADR 0072), so every length still builds something (ADR 0073).

The sentence on the card is the screen's one statement of what will be used, and it is true in every
case the switches allow:

| Today | Long-term | The sentence |
|---|---|---|
| in use | in use | *First today's goal, Build speed. Then your long-term goals, in order.* |
| in use | off or empty | *Only today's goal, Build speed.* |
| off or empty | in use | *Your long-term goals, in order, starting with Improvise.* |
| no goals at all | | *No goals yet, so you'll get a quick session from what's due.* |
| goals, none in use | | *No goals in use, so you'll get a quick session from what's due.* |

More than three of today's goals read *A, B and 2 more*, so a long day can't turn the line into a
paragraph.

### D5. Today's goals clear themselves overnight

A goal on the Today tab counts on the calendar day it was set, by the player's own calendar, and from
midnight it doesn't. It no longer shapes a session, appears on the Today tab, counts as a goal a new
drill serves, or reaches the Oracle's context.

It is **hidden, not deleted.** The row stays in the store and in a backup, and nothing the player
wrote is destroyed because the date changed. That is also why *Clear* went (amending ADR 0171 D11),
and the *Met* list under it: the day clears the list. A today's goal can still be marked met in its
editor, and the row says so.

Every reader asking *which short-term goals count?* goes through `Goal.todays`. That is the planner,
the Goals sheet, the drill editor's *serves* footer and the Oracle's context. The backup reads them
all, as it should.

**For players updating:** short-term goals set before the update day stop shaping sessions when the
update lands. They are still in the store. A player who wanted one to keep can add it again, or set
it as a long-term goal. This is the cost of D5, and it was accepted with it.

### D6. *Make long-term*

Each row on the Today tab has **Make long-term**. It moves the goal to the bottom of the long-term
list, keeping its name, its skills and its target song, and takes it off Today. Its priority doesn't
come across: a long-term goal pulls by its place in the ranking (ADR 0171 D3), which the player sets
by dragging. The player asked for it to be kept, so a failed save is said (ADR 0318).

When the long-term list is at its ten (ADR 0171 D4), *Make long-term* is off, and the footer says why:
*Your long-term list is full, so mark one met or delete one to make room for another.*

### D7. One button on Home and Practice, and the list's own screen goes

Practice's Today's session card becomes **the same button as Home's**, one view used in both places:
**Start today's session**, subtitled **Choose how long you have**. Home's lock (ADR 0256) is drawn
only on Home. Practice is behind the plan already.

The goal chips under it go (amending ADR 0257 D2). The goals are edited behind *Edit goals*, where the
sentence says which shape the session. The session started and not saved keeps its way back, as a
slim row under the button, there only when one exists (amending ADR 0243 D4). The smaller card is
what lets the Loops shelf show without a scroll.

With the chips gone, the long-term list's own screen had no door left, so it went too. The Goals
sheet's Long-term tab is now the only place the list is edited. ADR 0171 D6 asked for one editable
surface, and there still is one; it has moved (amending D6). The echo on Progress is untouched.

The way to the goals is **Practice ▸ Start today's session ▸ Edit goals**, or the same from Home.

**Decided in the build:** the reorder control moved from the screen's toolbar to the head of the
ranked section, as **Reorder**, because the sheet's toolbar holds **Done**. It still reads *Reorder
goals* to VoiceOver.

## Consequences

- Two taps and two screens from Home to a session you can start, instead of three and three.
- `PlannerGoalsSection`, `PlannerLongTermSection`, `LongTermGoalListView` and `GoalChip` are gone.
  `SessionGoalSource` (three cases) became `SessionGoalUse` (two switches).
- `Goal` keeps its weight and its editor: a today's goal is still weighted by priority. Only
  *Make long-term* drops the weight.
- The manual's figures of the planner, the long-term list and the Practice hub are stale until
  reshot. The shoot harness was moved to the new screens in the same change.
- Not decided here: replacing today's goals with a single unsaved *focus* pick. That was raised on
  2026-12-09 as an alternative and left open.
