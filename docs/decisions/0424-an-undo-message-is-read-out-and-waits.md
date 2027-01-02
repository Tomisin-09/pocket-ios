# ADR 0424 — An Undo message is read out, and with VoiceOver on it waits

- **Status:** Accepted 2026-12-29. Tomisin's, from the page of checks for 1.7: asked *With VoiceOver on, should Undo be read out and
  stay up?*, they chose **Read it out and keep it up**. The calls marked **mine** were made while building, for Tomisin to confirm or
  overturn. Built on `pocket-626-the-count-in-clicks-and-undo-waits`, with ADR 0423.
- **Date:** 2026-12-29
- **Amends:** ADR 0019 — its message goes after four seconds, but with VoiceOver on it stays until it's used, closed or covered (D2 to D4).
  ADR 0125 — a delete waits as long as its message does, and in the song player leaving Red Moon closes the window too, as it did
  everywhere else (D5). ADR 0232 — **D17**: the song map's message, up for six seconds, stays as well.
- **Amended by:** ADR 0440 (2027-01-02) — **D2**, **D4**: it stays ten seconds for everyone, not four, and goes sooner if it's swiped down, or if
  something opens over it after the first four. With Switch Control on it waits as it does with VoiceOver. The rest stands.
- **Relates to:** 0213 (VoiceOver's own pass over the app, still owed) · 0318 D9 (what's done, and what's undone, is saved as it is)
- **Schema:** none.

## Context

Deleting something, setting a command, taking a new tempo or making a piece on the map puts a message at the bottom of the screen with
**Undo** in it. It's there for four seconds, six on the map. With VoiceOver on, nothing said it had come up, and four seconds isn't long
enough to find out and get to it. So for anyone using VoiceOver there was no Undo to speak of, in the song player or in any list.

## Decision

### D1 — It's read out

What it says, its second line, and where Undo is: *Deleted Chorus bend. Undo is at the bottom of the screen.* It's said a moment after it
comes up, when the menu or the sheet it came from has gone, over anything VoiceOver is saying and not cut short by what comes next.
VoiceOver itself stays where it was.

### D2 — It stays

Until it's used, closed, or followed by another. Turn VoiceOver off and it goes. For everyone else nothing changes.

Found there, it says *Undo* first and then what was done: *Undo. Deleted Chorus bend.* (**mine**) To VoiceOver the whole message is one
button, and its name was only what had been done. Told to look for Undo at the bottom of the screen, you'd have come to something that
never said it.

### D3 — It can be closed

It lies over whatever is at the foot of the screen, in the song player often the *Markers* row, so there has to be a way to send it.
VoiceOver has the action *Close message*, and the two-finger scrub does the same (**mine**). Closing isn't undoing: what was done stays
done.

### D4 — It goes when something opens over it (**mine**)

Two things about Undo were safe because it was so short:

- **A delete isn't done until its message has gone** (0125). The list it was made in hides the row meanwhile, and nothing else knows. Open
  the song's map from the player and a loop just deleted is on it.
- **Undo puts back what was there when the message came up.** Set a command, then start the loop's trainer with another, and an Undo from
  before both would take the loop back past both.

So once a sheet, another screen, a question or a menu is over the message, it goes within a second, and the delete is done. That's no
sooner than it would go with VoiceOver off.

### D5 — Leaving Red Moon closes it in the song player as well

The lists did this already. In the player, an app closed for good while a delete waited brought the loop back the next time it opened.
That took bad luck in four seconds, and with the message held open it wouldn't. It's for everyone, since it's one rule (**mine**).

## Rejected

- **Taking VoiceOver to the message.** It would lose your place in the list each time you delete a row, for something you seldom want.
- **A longer time, such as thirty seconds.** Whatever the number, someone is still looking when it runs out. And in thirty seconds there's
  time for both of D4's, so the rule would be needed all the same.

## Not decided here

- **Switch Control, Voice Control and Full Keyboard Access** still get four seconds (ten since 0440, and Switch Control as long as it needs). They're on the list for the accessibility review
  (`docs/backlog.md`), with the other messages that go by themselves.

## Verification

- **With VoiceOver running**, in the simulator on iOS 26.5 and 18.5, on a list with a delete, by a test inside the app. iOS said each
  message had been read out whole, about six seconds after it came up, two of them past the old four. It was there after nine seconds,
  and VoiceOver's name for it was *Undo. Deleted Spider. Its Journal stays*, with *Restores the deleted item* and the action *Close
  message*. That action and the two-finger scrub each closed it with the delete done, and a double tap undid it. With a menu opened over
  it, it had gone in under three seconds. The test isn't kept, since a test can't turn VoiceOver on by itself.
- `UndoMessageClockTests`, with VoiceOver said to be on or off: gone in its own time and silent without it; read out once and there long
  after with it, until it's turned off; gone once a sheet is over it, where it no longer says where Undo is; and nothing done twice when
  it's taken down first. A list's delete and the song player's each wait for their message. Leaving Red Moon finishes the player's.
- Each was seen failing with what it tests taken out.
- **For the accessibility review** (`docs/backlog.md`): what it's like to use, on a phone.
