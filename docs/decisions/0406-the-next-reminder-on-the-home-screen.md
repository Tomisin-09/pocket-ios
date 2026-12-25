# ADR 0406 — The next reminder, on the Home Screen

- **Status:** Accepted 2026-12-25 for 1.7. It was second on the mock-up Tomisin approved for 0396, and its new state, nothing
  set, is on *Red Moon plan widgets, Live Activity and watch*. They said *"I'd want widgets in 1.7 too please"*. **The hour in
  D2, and D3 and D4, are the builder's, and haven't been put to them.** Built on `pocket-606-the-next-reminder-widget`.
- **Date:** 2026-12-25
- **Amends:** ADR 0186 — **D8**: the reminder's widget ships. **D9**: the file carries the days and the time a reminder is set
  for, and the widget works out the date. **D10** is built, with the lock where the bell is.
- **Amends:** ADR 0396 — **D1**: a fourth widget, and the first on the plan. **D2**: the file also says which routines have a
  reminder, whether the plan is on and whether notifications are off. **D4**: a routine's page, its Start and Practice are
  places a tap can lead.
- **Relates to:** 0256 (the plan, and the wall a locked tap meets), 0257 D3 (a routine's card on the
  Practice hub: a ▶ that starts it and a body that opens it), 0387 (what a tapped reminder does when something is open), 0405
  (the click, whose button opens nothing)
- **Schema:** none. One optional value in the file the widgets read.

## Context

A reminder is an appointment you made with a routine (0186). It reaches you once, as a notification, and then it's gone. The
widget is the same appointment where you can see it coming, which 0186 D8 called the purer form of the idea: it never
interrupts anyone.

## Decision

**D1. It names the routine, when it's for, and how long it takes.** *TODAY 07:30*, *Morning Routine*, *6 blocks, about 7
minutes*. Small and medium. The medium one also draws the routine's blocks by their symbols, up to six, with the last one
counting the rest, and has a **Start**. The day is *Today*, *Tomorrow*, then its name, and a week ahead it's *Next Thursday*,
because today is a Thursday too. The time follows the phone's own clock. Nothing on it says whether you kept the last one.

**D2. It's the next reminder to come, and it stays up for an hour after its time.** When a reminder has just gone off is when
its Start is wanted. If another goes off within the hour, that one takes its place. The rule is given the days and the time you
picked, and nothing else, so like the notification's (0186 D1) it can't learn whether you practised. It says the same for the
whole hour if you've already finished.

**D3. A tap goes to the routine, and Start plays it.** The widget opens the routine's page, as the notification does, and leaves
it alone if you're in it. **Start** is the ▶ on the routine's card in Practice: it plays over Home, and closing it goes there.
If that routine is already being played, nothing happens. Both ask first when something would be lost (0387). With nothing set,
a tap opens Practice, where the routines are, and changes nothing if that's what's on screen.

**D4. It doesn't promise what won't happen.** Without the plan, the bell is a lock, *Practising is part of the plan* stands in
for the length, there's no Start, and a tap meets the wall. The routine and its time are still named, because the reminder still
comes: a plan that ends doesn't switch one off (0186 D12). With notifications off for Red Moon the bell is crossed out, and the
time stays, since it's still when you said you'd play.

## Alternatives considered

- **Move on as soon as it goes off.** At 07:31 the widget would name this evening's routine, with this morning's in your hands.
- **Stay up until you've played it.** It would have to know whether you had, which 0186 D1 rules out, and a reminder that waits
  for you to give in is the nag that ADR refuses.
- **Write the next dates into the file.** They'd run out, and they'd be wrong after a flight. The days and the time never are.
- **Leave the time out when notifications are off,** as the card in Practice does. The card has *Practised 5 times* to say
  instead. This would have nothing, and the widget itself is a reminder that still works.
- **Have Start open the routine's page.** A button that says Start has to start.

## Not decided here

- **Coming to the top of a Smart Stack at its time.** iOS lets a widget say when it matters.
- **A routine picked by hand** in place of the next one due.

## Consequences

- `PracticeReminderPlan` is built into the widgets too, so it has to stay free of the app's own types. The notification and the
  widget can't disagree about when a reminder is, because it's one rule.
- The file is written as Red Moon is left. A plan that ends while it's closed leaves the widget unlocked until Red Moon is next
  opened, and the gate behind the tap is the one that counts.
- A routine started from outside is a cover of the root's, like a shared song: `RootNavigation.makeWay` closes it.
- **Owed, on the phone:** that it changes at the reminder's time and an hour later with Red Moon closed, since iOS decides when
  a widget is drawn; Start with Red Moon closed; and a look at it in light, dark and tinted.
