# ADR 0409 — A reminder that's on is one iOS is holding

- **Status:** Accepted 2026-12-25 for 1.7. Tomisin asked for the fix that day. What the note says and when it asks (D2) is the
  builder's. Built on `pocket-610-the-first-reminder-rings`.
- **Date:** 2026-12-25
- **Amends:** ADR 0186 — **D3**: a reminder whose routine was deleted while notifications were off is taken back as soon as
  they're on again, not only at a launch. **D4**: iOS's side is behind a protocol, where there was a `Bool` that left it out.
  **D5**: what iOS dropped is handed over once it's allowed, and a question nobody answered counts as a no until somebody does,
  with a way to be asked again.
- **Amends:** ADR 0406 — **D4**: the widget's bell is crossed out for a question nobody answered, too.
- **Relates to:** 0163 (a reminder is set on its routine, which is where the note is)
- **Schema:** none.

## Context

The first time somebody switches on **Remind me**, iOS asks whether Red Moon may send notifications. Two things went wrong there,
and a third for anybody who turns notifications off later.

**The first reminder never rang, even when they tapped Allow.** Red Moon hands iOS the reminder as the switch goes on, which is
before anybody has answered. iOS drops it, and Allow doesn't bring it back. iOS 18 and 26 don't even report an error. iOS 27.3
does, to an app that asks for it, and Red Moon never had. Nothing put it right until its days or time were changed, or its
routine was next opened. A reminder set while notifications were off, and allowed later in the Settings app, went the same way.

**Left while iOS was asking, a reminder went on being promised.** Nobody had said no, and every screen looked only for a no. So
the routine's page, its card in Practice, Settings and the widget all said when it was next, and nothing rang.

**One switched off while notifications were off rang again.** iOS doesn't let go of a request then. It says nothing, and has it
back once notifications are on. So a reminder switched off in the meantime rang as before, while every screen said it was off.
One moved to another time rang at its old one, and one whose routine had been deleted rang until Red Moon was next started.

What iOS does, tried with a small app of its own on iOS 18.5 and 26.5, and in part on 27.3:

| | |
|---|---|
| A request added before anybody has answered | It isn't among the ones waiting, before or after Allow. No error, except on 27.3: *Source is not authorized* |
| A request added after a no | The same |
| Leaving the app with the question up | The question goes, and the answer comes back as not allowed. The status is still *never answered*. On 27.3 the first press of Home only closes the question |
| Asking again after that | The question comes up again, and Allow works |
| Asking again after a no | Nothing comes up |
| Notifications switched off in the Settings app, with some waiting (18.5) | None are waiting. Taking one away does nothing, and one handed over is lost. Switched on again, they're all back as they were |

## Decision

**D1. A reminder that's on is one iOS is holding, and it holds no other.** Red Moon looks at what iOS has waiting, days and times
and not only names. It hands over what's missing, and takes back what's been moved, switched off or deleted since. It does that
as soon as its question is answered with a yes, and each time it comes forward, a launch included. So a reminder lost before
this ships starts to ring once Red Moon has been opened. What's right already is left alone.

**D2. Nobody having answered isn't a yes.** A reminder that's on and was never allowed is treated as one that was refused. Its
page and Settings have the note at the top, and *Not being delivered* where the next time would be. Its card in Practice names no
time, and the widget's bell is crossed out. The way back is different, so the note's button is. After a no it's **Open Settings**.
Here it's **Allow notifications**, because iOS can still ask. While its question is up, the page stays as it is after a yes, next
time and all: the answer is a moment off, and a warning would come and go underneath.

**D3. One reading for the whole app.** `PracticeReminder` holds what iOS last said, and reads it again each time Red Moon comes
forward. Four screens and the widget's file each used to read it for themselves, as they opened. So the page you'd left for the
Settings app still said notifications were off when you came back to it.

**D4. A test can be iOS.** What Red Moon asks of iOS is a protocol, `ReminderCentre`. The real one keeps no notification centre, for
the reason 0186 D4 gives. The tests' one keeps a request only while it's allowed to, as iOS does, and gives none up while it
isn't. Until now every test left iOS out, so none of them could notice that a reminder never got there.

## Alternatives considered

- **Hand the reminder over again after the question, and leave it at that.** It mends the first reminder. It does nothing for the
  ones already lost, or for one allowed later in the Settings app.
- **Go by the names of what iOS has.** It finds a missing one. But a reminder moved while notifications were off has the name it
  always had, and would go on ringing at its old time.
- **Ask first, and switch the reminder on after a yes.** The switch would hang under iOS's question. And 0186 D5 keeps the days and
  the time after a no, because they're still when you meant to play.
- **Ask again by itself when you come back.** iOS allows it. But you walked away from that question once, and 0186 D5 asks only
  when you've just asked for something.
- **Offer the Settings app here too.** It's a longer way round to a question iOS can still put in front of you.

## Consequences

- iOS holds 64 requests for an app at most (0186 D4), and a reminder has one for each of its days. Somebody with more than that
  set would have some handed over again each time Red Moon comes forward. This is from reading, not trying.
- Once notifications are on again in the Settings app, one switched off meanwhile can still ring until Red Moon is next opened.
  Nothing of Red Moon's is running before then.
- One that iOS holds and Red Moon has nothing stored for is left while its routine is in the library. Nobody took it away: Red
  Moon may have started before its settings could be read. This is from reading too.
- `PracticeReminder` has to find a routine it wasn't given, to say its name and length, so the app makes it with the store.
