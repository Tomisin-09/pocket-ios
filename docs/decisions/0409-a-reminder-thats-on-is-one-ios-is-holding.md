# ADR 0409 — A reminder that's on is one iOS is holding

- **Status:** Accepted 2026-12-25 for 1.7. Tomisin asked for the fix that day. What the note says and when it asks (D2) is the
  builder's. Built on `pocket-610-the-first-reminder-rings`.
- **Date:** 2026-12-25
- **Amends:** ADR 0186 — **D4**: iOS's side is behind a protocol, where there was a `Bool` that left it out. **D5**: what iOS
  dropped is handed over once it's allowed, and a question nobody answered counts as a no until somebody does, with a way to be
  asked again.
- **Amends:** ADR 0406 — **D4**: the widget's bell is crossed out for a question nobody answered, too.
- **Relates to:** 0163 (a reminder is set on its routine, which is where the note is)
- **Schema:** none.

## Context

The first time somebody switches on **Remind me**, iOS asks whether Red Moon may send notifications. Two things went wrong there.

**The first reminder never rang, even when they tapped Allow.** Red Moon hands iOS the reminder as the switch goes on, which is
before anybody has answered. iOS takes it, reports no error, and drops it. Allow doesn't bring it back. Nothing put that right
until its days or time were changed, or its routine was next opened. A reminder set while notifications were off, and allowed
later in the Settings app, went the same way.

**Left while iOS was asking, a reminder went on being promised.** Nobody had said no, and every screen looked only for a no. So
the routine's page, its card in Practice, Settings and the widget all said when it was next, and nothing rang.

What iOS does, tried with a small app of its own on iOS 18.5 and 26.5:

| | |
|---|---|
| A request added before anybody has answered | No error, and it isn't among the ones waiting, before or after Allow |
| A request added after a no | The same |
| Leaving the app with the question up | The question goes, and the answer comes back as not allowed. The status is still *never answered* |
| Asking again after that | The question comes up again, and Allow works |
| Asking again after a no | Nothing comes up |

## Decision

**D1. A reminder that's on is one iOS is holding.** Red Moon looks at what iOS has waiting and hands over whatever's missing. It
does that as soon as its question is answered with a yes, and each time it comes forward, a launch included. So a reminder lost
before this ships starts to ring once Red Moon has been opened. What's already waiting is left alone.

**D2. Nobody having answered isn't a yes.** A reminder that's on and was never allowed is treated as one that was refused. Its
page and Settings have the note at the top, and *Not being delivered* where the next time would be. Its card in Practice names no
time, and the widget's bell is crossed out. The way back is different, so the note's button is. After a no it's **Open Settings**.
Here it's **Allow notifications**, because iOS can still ask. While its question is up, the page stays as it is after a yes, next
time and all: the answer is a moment off, and a warning would come and go underneath.

**D3. One reading for the whole app.** `PracticeReminder` holds what iOS last said, and reads it again each time Red Moon comes
forward. Four screens and the widget's file each used to read it for themselves, as they opened. So the page you'd left for the
Settings app still said notifications were off when you came back to it.

**D4. A test can be iOS.** What Red Moon asks of iOS is a protocol, `ReminderCentre`. The real one keeps no notification centre, for
the reason 0186 D4 gives. The tests' one keeps a request only while it's allowed to, as iOS does. Until now every test left iOS
out, so none of them could notice that a reminder never got there.

## Alternatives considered

- **Hand the reminder over again after the question, and leave it at that.** It mends the first reminder. It does nothing for the
  ones already lost, or for one allowed later in the Settings app.
- **Ask first, and switch the reminder on after a yes.** The switch would hang under iOS's question. And 0186 D5 keeps the days and
  the time after a no, because they're still when you meant to play.
- **Ask again by itself when you come back.** iOS allows it. But you walked away from that question once, and 0186 D5 asks only
  when you've just asked for something.
- **Offer the Settings app here too.** It's a longer way round to a question iOS can still put in front of you.

## Consequences

- iOS holds 64 requests for an app at most (0186 D4), and a reminder has one for each of its days. Somebody with more than that
  set would have some handed over again each time Red Moon comes forward. This is from reading, not trying.
- `PracticeReminder` has to find a routine it wasn't given, to say its name and length, so the app makes it with the store.
