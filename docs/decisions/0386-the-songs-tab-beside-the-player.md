# ADR 0386 — The song's tab beside an iPad's player

- **Status:** Accepted 2026-12-22 for what it does: ADR 0382 D4 holds Tomisin's five calls. How it's built
  was settled overnight on 2026-12-23, on *"I'm gonna hand off the rest of the ipad plan to you while I go
  to bed"*. Five things in it are my calls, for Tomisin to confirm or overturn on the iPad: when the tab
  moves (D2), what a tap does while a loop goes round (D3), the words on the folded row (D4), that a
  crowded line breaks at a bar line, or a too-full bar at its middle note, where the map's scrolls sideways
  (D5), and that the tab's text stops growing at the first accessibility size (D5). Built on
  `pocket-573-song-tab-beside-player`.
- **Date:** 2026-12-23
- **Amends:** ADR 0382 — **D4**: the tab beside the player, decided there, is built, and the column it
  shares with the loops has its rule (D1).
- **Amends:** ADR 0232 — **D10**: on an iPad the Tab view has a second home, where it follows the song, a tap
  on a row goes to that spot rather than to the board, and a row too crowded for the width is broken at a bar
  line rather than scrolled sideways. The map's own Tab view changes in one way: its rows grow with larger
  text, which they used to print over (D5). At the default text size nothing on it moved.
- **Relates to:** 0225 and 0235 (nothing on a tab is filled in for the player), 0202 D2 (a panel folded to a
  row that says *None*), 0125 (a delete waits out its Undo), 0054 (what may read the playhead).
- **Schema:** none.

## Context

The song's tab (ADR 0232 D10) is drawn from the notes a player has worked out, and it lives in the song's
map: Song details ▸ Map the song ▸ Tab. That's a screen away from the song. To play along with it you'd
read it there, come back, and play from memory.

On an iPad on its side the song player has two columns, and since 2026-12-22 markers and snags sit under
the transport, so the corner under the loops is free. ADR 0382 D4 gave it to the tab, and says what it
does:

1. It follows the playhead: it scrolls to the row being played and marks it.
2. The loops take what they need up to half the column, then scroll. The tab gets the rest.
3. With no notes worked out it's one folded row, *Tab · None*.
4. It's read-only. A tap on a row jumps the song there.
5. Only with two columns.

What was left is how it's built, and the cases those five don't settle.

## Decision

### D1 — The column is shared by asking the loops how tall they are

`SongPlayerLayout.sideColumn` is the rule, and it's pure:

- **Open,** the loops get their own height, up to half the column. The tab gets the rest, so it always has at
  least half.
- **Folded, or saying *None*,** the tab is as tall as its row, straight under the last loop. The loops
  scroll only when there isn't room for both.

`SongTabColumn` applies it as a SwiftUI `Layout`. The list is a scroll view, and asked without a height a
scroll view answers with its content's. So nothing is measured on screen first and drawn a second time at
the right height, which is how a measured layout locks itself in (the player's own slice met that).

### D2 — It moves as little as it can

- **The line being played is marked** as a playing loop's row is: green down its leading edge, with a faint
  wash behind. A section that's only *as Verse 1*, with nothing to write out, is marked on its name.
- **The tab moves when it has to, and not before:** when the line being played, or the one after it, isn't
  all on show. Then the playing line goes to the top, with its section's name if it's the first one under it.
  So it turns like a page and holds still in between. Text that moves while you read it is hard to play from.
- **In a loop, only the loop's own lines count.** The line after its last is the one above, where the loop
  goes back to. A loop whose lines fit never moves the tab, pass after pass.
- **A loop counts a line as its own when it plays more than half a second of it.** Loops are drawn by hand,
  a little before the 1 as often as on it. Without this the line before would be marked for a moment on
  every pass, and the tab would jump to it and back.
- **Stopped, it follows the playhead too,** when a tap or a drag on the waveform puts it somewhere else.
- **It scrolls freely by hand.** It comes back to the song when the next line starts, or on Play.
- With Reduce Motion on it goes there without sliding.

### D3 — A tap goes to that spot

- **The song goes to the line's start, playing or stopped as it was,** like a tap on the waveform. A section's
  name goes to the section's start.
- **Inside the loop that's going round, the loop stays.** A line that starts before the loop does goes to the
  loop's own start.
- **Outside it, a saved loop is let go,** as its ✕ does, and the song goes to the line. The player keeps an
  armed loop to its own stretch, so otherwise the tap would seem to do nothing.
- **A loop that isn't saved yet is never let go.** Neither is one being resized: the whole column stands
  back then, as the loops always have.
- **Nothing here writes.** The map's heading opens its marker; this one only goes there.

### D4 — What it says

- The panel is **Tab**. Folded, it says where its notes came from: *From 2 loops*. It's open whenever any loop
  has notes, until the player folds it; nothing about it is stored.
- With no notes it's folded to *Tab · None*, as Snags says it. Opened, it says *Notes you work out in Active
  listening show here as tab.* With a loop armed, **Active listening** is under that, and opens on that loop.
  The song stops first: Active listening plays the loop itself.

### D5 — The same drawing as the map's, broken to fit

`SongTab.drawn(from:)` builds it from the same pieces, by the same layout, spelled by the key you hear. A loop
or marker being deleted is gone from it at once, as it is from the rest of the player, and comes back with
Undo. The rows are the map's (`SongTabRowView`), with the card's own colour behind their numbers.

**A row that holds more than fits is broken in half at a bar line,** and each half again if it has to be: 4 bars
to 2 and 2, then to 1. Without a grid it breaks at the two-second marks. The column holds about 44 characters,
which is about 16 notes on the neck, so a riff in eighths comes out two bars to a line and one in sixteenths a
bar to a line. The map draws such a row wider and lets you scroll it sideways (0232 D10). That's fine for
looking something up, but nobody has a hand free for it while they play. It halves rather than fitting as many
bars as it can, so a riff that comes round again breaks in the same places. `SongTabLayout.fitting` is the rule,
and it's pure.

**One bar that's still too full is broken at the middle one of its notes,** and no bar line closes the first
half. Sixteenths with two-digit frets need it, and on an iPad mini so do some without. Tab on paper would keep
the bar whole and squeeze it. Here the numbers would print over each other.

**The rows grow with the text size.** They had fixed heights, so at the largest sizes one string's name printed
over the next, on the phone's map as well. Now both are drawn in proportion to their text, and at the default
size and under nothing has moved. Beside the player the tab's text stops growing at the first accessibility
size, where a line holds about seven notes. At the largest it would hold three, too few to play from.

### D6 — One small view reads the playhead

The playhead moves once a display frame, and only leaves may read it (ADR 0054). `SongTabPlayhead` draws
nothing. It works out which line is playing, and says so when that changes. Each line reads that for itself,
so a new line playing redraws two lines and not the whole tab.

## Alternatives considered

- **Slide the tab steadily, like a teleprompter.** The player reads ahead of the playhead, and moving text
  makes that harder.
- **Keep the playing line at the top, or in the middle.** It would move at every line, in a two-line loop
  twice a pass.
- **A tap plays from there,** as a marker's or a snag's row does. Those rows mark a spot to hear. A line of tab
  is mostly something to read, and a stray tap shouldn't start the song.
- **A tap outside the loop does nothing.** Safer for the loop, but it reads as a tap that failed, and the loop
  is one tap away in the list above.
- **Half each, always.** Two loops would leave most of their half empty.
- **Follow a crowded line sideways,** bar by bar, instead of breaking it. The line would move while it's being
  read, at every bar, which is what D2 avoids.
- **Show the tab in the stacked layout too.** ADR 0382 D4 settled it: there's no corner for it.

## Consequences

- The panel is the iPad's only, and only with two columns. The iPad is still Debug-only (ADR 0382 D9), so
  nobody sees it yet and the manual doesn't describe it.
- One thing reaches the iPhone: the map's Tab view at text sizes above the default, where strings, chords and
  bar numbers now keep apart (D5).
- The tab is built again each time a loop, a piece or a marker changes, not while the song plays.
- **Tried by Tomisin on their iPad, 2026-12-29, and working:** a song open with another app beside it, and the window made narrower.
- **Not checked:** VoiceOver by hand, which is for the accessibility review (`docs/backlog.md`).
