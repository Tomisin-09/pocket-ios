# ADR 0406 — The next reminder, on the Home Screen

- **Status:** Accepted 2026-12-25 for 1.7. It was second on the mock-up Tomisin approved for 0396, and its new state, nothing
  set, is on *Red Moon plan widgets, Live Activity and watch*. They said *"I'd want widgets in 1.7 too please"*. The hour in
  D2, and D3 to D5, are the builder's. **All of that was put to Tomisin on 2026-12-25, who said *Fine* to each.** Built on
  `pocket-606-the-next-reminder-widget`.
- **Date:** 2026-12-25
- **Amends:** ADR 0186 — **D8**: the reminder's widget ships. **D9**: the file carries the days and the time a reminder is set
  for, and the widget works out the date. **D10** is built, with the lock where the bell is.
- **Amends:** ADR 0396 — **D1**: a fourth widget, and the first on the plan. **D2**: the file also says which routines have a
  reminder, whether the plan is on and whether notifications are off. **D4**: a routine's page, its Start and Practice are
  places a tap can lead.
- **Amends:** ADR 0387 — **D3**: with a shared song open over the routine's page, a tap goes back to the page (D3 below).
- **Amends:** ADR 0273 — **D3**: what arrives is said once what's open has been closed, and never over it (D5 below). Its
  consequence about an alert over a cover was a guess, and wrong.
- **Amended by:** ADR 0409 (2026-12-25) — **D4**: the bell is crossed out too where nobody answered iOS's question, not only
  after a no.
- **Relates to:** 0256 (the plan, and the wall a locked tap meets), 0257 D3 (a routine's card on the
  Practice hub: a ▶ that starts it and a body that opens it), 0405 (the click, whose button opens nothing)
- **Schema:** none. One optional value in the file the widgets read.

## Context

A reminder is an appointment you made with a routine (0186). It reaches you once, as a notification, and then it's gone. The
widget is the same appointment where you can see it coming, which 0186 D8 called the purer form of the idea: it never
interrupts anyone.

## Decision

**D1. It names the routine, when it's for, and how long it takes.** *TODAY 07:30*, *Morning Routine*, *6 blocks, about 8
minutes*. Small and medium. The medium one also draws the routine's blocks by their symbols, up to six, with the last one
counting the rest, and has a **Start**. The day is *Today*, *Tomorrow*, then its name, and a week ahead it's *Next Thursday*,
because today is a Thursday too. The time follows the phone's own clock. Nothing on it says whether you kept the last one.

**D2. It's the next reminder to come, and it stays up for an hour after its time.** When a reminder has just gone off is when
its Start is wanted. If another goes off within the hour, that one takes its place. One you set to a time that has just gone by
hasn't gone off, so the widget says when it next will. The rule is given the days and the time you picked, and since when they've
been that, and nothing else, so like the notification's (0186 D1) it can't learn whether you practised. It says the same for the
whole hour if you've already finished.

**D3. A tap goes to the routine, and Start plays it.** The widget opens the routine's page, as the notification does, and leaves
it alone if you're in it. With a shared song open over the page it's the song you're in, so the tap closes it and there's the
page. If you were editing it, nothing happens. **Start** is the ▶ on the routine's card in Practice: it plays over Home, and
closing it goes there. If that routine is already being played, nothing happens. Both ask first when something would be lost
(0387). With nothing set, a tap opens Practice, where the routines are, and changes nothing if that's what's on screen.

**D4. It doesn't promise what won't happen.** Without the plan, the bell is a lock, *Practising is part of the plan* stands in
for the length, there's no Start, and a tap meets the wall. The routine and its time are still named, because the reminder still
comes: a plan that ends doesn't switch one off (0186 D12). With notifications off for Red Moon the bell is crossed out, and the
time stays, since it's still when you said you'd play.

**D5. What arrives waits until what's open has been closed.** A song shared from another app ended the routine being played,
whether it was started from this widget or in Practice. iOS makes room for a message of the app's own by closing whatever is up,
and it doesn't ask. It dropped a sheet with something half written in it the same way. So what a shared file has to say, and the
preview of anything somebody sent, come up once there's no sheet and no cover over the page, one at a time. Home's own questions,
on the first launch or when there's a name to sign, go before them. The song is in the library meanwhile. On a page with nothing
over it they come up at once, as they did. A widget's tap works while something waits: what nobody can see shouldn't hold it back.

## Alternatives considered

- **Move on as soon as it goes off.** At 07:31 the widget would name this evening's routine, with this morning's in your hands.
- **Stay up until you've played it.** It would have to know whether you had, which 0186 D1 rules out, and a reminder that waits
  for you to give in is the nag that ADR refuses.
- **Write the next dates into the file.** They'd run out, and they'd be wrong after a flight. The days and the time never are.
- **Leave the time out when notifications are off,** as the card in Practice does. The card has *Practised 5 times* to say
  instead. This would have nothing, and the widget itself is a reminder that still works.
- **Have Start open the routine's page.** A button that says Start has to start.
- **Say *Added* over whatever is open,** which is what 0273 D3 describes. It would stand over an exercise while its time runs,
  and its **Open** would put a song over a routine that goes on underneath.

## Not decided here

- **Coming to the top of a Smart Stack at its time.** iOS lets a widget say when it matters.
- **A routine picked by hand** in place of the next one due.

## Consequences

- `PracticeReminderPlan` is built into the widgets too, so it has to stay free of the app's own types. The notification and the
  widget can't disagree about when a reminder is, because it's one rule.
- The file is written as Red Moon is left. A plan that ends while it's closed leaves the widget unlocked until Red Moon is next
  opened, and the gate behind the tap is the one that counts. Notifications switched on or off in the Settings app reach the bell
  once Red Moon has been opened and left again. The file is also where *since when* is noted. So a reminder set a few minutes
  ahead, which goes off with Red Moon still open, isn't kept up for its hour that first time.
- A routine started from outside is a cover of the root's, like a shared song: `RootNavigation.makeWay` closes it. A cover can't be
  swiped away, so `PlanGated` has *Not now* while it waits for the App Store to say who's on the plan, as it has on the wall.
- **Measured on iOS 26.5, for D5.** An alert the app's root asks for closes a sheet or a cover that's up. A sheet it asks for
  waits behind them, unseen. Of an alert and a sheet asked for at the same moment, neither showed. `WaitsItsTurn` looks for what's
  open rather than counting on any of that. If two of a kind arrive while something is open, only the last is shown: both songs
  are in the library, and a chord can be opened again from where it came.
- **Tried by Tomisin on their iPhone, 2026-12-25, all working:** the widget as its reminder goes off, Start with Red Moon closed,
  notifications off, a song shared while a routine plays, and a look at it in light, dark, tinted and clear.
- **Still to see:** that it moves on an hour after the reminder with Red Moon closed, since iOS decides when a widget is drawn.
  The build had been on their phone for less than an hour when they answered.
