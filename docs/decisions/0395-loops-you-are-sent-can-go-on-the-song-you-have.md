# ADR 0395 — Loops you're sent can go on the song you already have

- **Status:** Accepted 2026-12-24. Tomisin approved the mock-up these two screens were drawn on (*"I like these ideas"*,
  2026-12-23). The rules below are the builder's, and Tomisin marked the ones put to them *Fine*. Built on
  `pocket-592-loops-onto-your-own-song`.
- **Date:** 2026-12-24
- **Amends:** ADR 0236 — **D4** and **D5**: *"The receiver always gets a new song"* becomes a choice when the song is one
  they have. A separate song, and its name, are as they were.
- **Amends:** ADR 0355 — its *Not decided here*, on putting received loops onto a song the receiver already has, is decided.
  **D4** stands for a song they don't have.
- **Amends:** ADR 0188 — **D1**: an id in a file may be compared with the library's, to choose what to ask. It's still never
  written, and every id that lands is still minted here. **D6** stands: neither door destroys anything, so this only adds.
- **Relates to:** 0031 (a loop's colour), 0148 and 0152 (the kept copy, and a file of another length), 0199 (the shortest
  loop), 0232 (sections and repeats), 0256 (a song somebody sends is free), 0318 (saved as it's made), 0343 (a pick can be
  dropped), 0388 (an engine is made when it's needed)
- **Schema:** none.

## Context

A teacher sends a student the loops for a song they're both working on. The student has the recording already, in Red Moon.
What they got was *Low Road - Ade copy*: a second song with no audio, which asks for a file they've already imported once,
and whose loops are no use until they find it again. ADR 0355 saw this coming and left it for if it proved clumsy.

An import mints its own id, and an MP3 has no *this is Low Road* inside it. So Red Moon can't know two songs are one
recording. It can notice that they look like it, and ask.

## Decision

**D1. When a song you're sent looks like one you have, Red Moon asks where its loops go.** **Add these loops?** offers
**Put them on my Binta**, and **Add as a separate song**, which does what it always did. Your own song starts picked only when
the match is sure: loops on the wrong song cost more than a tap.

**D2. What looks like it.** The same library entry (the starter track, or one player's two phones). Or the same title, by the
same artist where both name one. Or a title that could be the file's name, *Jack Trader - Slow Bend*, when the lengths are
within a second. A common title with an artist missing, at another length, is offered and not picked. At most three songs.

**D3. A loop goes by its seconds**, never by its share of the song, which would stretch it with the length of the recording.
It's cut to the recording. One that would be cut to under half a second is left off, and the screen names it, and says which
end it fell off. The section the recording starts in is cut to it too, so it lands at 0:00.

**D4. It only adds.** New loops and markers go on your song, under new ids. Its title, tempo, beat, pitch, map, notes, audio
and your own loops are never written, and nothing the sender measured lands, as before.

**D5. A song with a map keeps it.** On a song with none, the sender's sections and repeats land as sent. Untick a section and
no repeat lands, because a repeat runs to a section's end. On a song with its own, their sections land as markers.

**D6. What you have already starts unticked** and says *You have this one*: a loop of the same name in the same place, give
or take half a second. Sent the same song again next week, you see what's new. A loop whose name you use for something else
is called *Loop 1 - Ade copy*, the way a song is.

**D7. When the recordings differ by more than a second, you line them up by ear.** **Check they line up** plays one of the
loops on your recording, and **Earlier** and **Later** move all of them together, a tenth of a second at a time. They start
where loops you already share say, or where you each put the 1, when that fits the difference in length. Otherwise they
start unmoved. A name Red Moon gave, *Loop 1*, is on most songs, so when the recordings differ by more than ten seconds it
counts only if another loop or the 1s agree.

**D8. Undo is on the confirmation**, and takes back what was just added and nothing else. After that they're your loops:
nothing marks them as somebody's.

## Not chosen

- **Matching by the sound.** The sender's recording stays with them (ADR 0355), so there's nothing here to compare with.
- **Putting them on without asking,** even when the id is the same. It's the player's song.
- **Moving each loop by itself.** The recordings differ by what comes before the music, so one move is right for all of them.
- **Holding the sheet open against a swipe.** A pick is quick to make again.

## Not decided here

- **Songs inside a routine**, which still land as separate songs. The gain is bigger there: its blocks would play at once.
- **Choosing the song by hand**, for one this doesn't notice.
- **The sender's tempo and 1**, when yours has none.
- **A recording at another speed**, such as a live version or a rip from vinyl. One move can't line that up.

All four are in `docs/backlog.md`.

## Consequences

- A student with the recording can play a teacher's loops straight away.
- **Add this song?** shows only for a song you don't have, or have under a name this can't recognise.
- **Check they line up** pauses whatever was playing underneath, and nothing it plays is logged as practice. **Tried by ear by
  Tomisin, 2026-12-29, and working**, with loops from another recording.
- **Open**, on the *Added* message, pauses it too, whatever landed. Until this, a recording shared while a song played opened
  over that song and left it sounding, with no control for it on screen (0273 D3).
