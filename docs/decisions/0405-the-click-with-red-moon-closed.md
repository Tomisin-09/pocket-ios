# ADR 0405 — The click with Red Moon closed

- **Status:** Accepted 2026-12-25 as a thing to build for 1.7. Tomisin saw it on the mock-up (*Red Moon plan widgets, Live
  Activity and watch*, screen 3) and said *"we can fit it into 1.7, while we're still waiting for the grooves"*. D3 to D8 are
  the builder's. **D4 to D8 were put to them on 2026-12-25, and they said *Fine* to each.** Built on
  `pocket-605-the-click-with-red-moon-closed`.
- **Date:** 2026-12-25
- **Amends:** ADR 0396 — **D5**: the Metronome's Control Center button is a switch now and opens nothing; the Tuner's still
  opens the tuner. **D4**: the Metronome widget's ▶ starts the click and opens nothing, and the rest of the widget does what D4
  says. **D2**: whether the click is going is also written as it changes, not only as the app is left. Its first alternative,
  *start the click without opening the app*, was left for later: this is later.
- **Amends:** ADR 0242 — a third way a sitting ends, for a click that never had a screen (D6 below). Its rule stands: the time
  the click sounded, from 30 seconds up.
- **Amends:** ADR 0303 — **D2**: a producer can ask to be told when another plays, and let go then (D4 below). While it plays, it
  keeps the lock screen from one that has only been opened (D7 below). Only this click asks.
- **Amends:** ADR 0323 — **D1**: its table gains a click with no screen, which ends and leaves a ▶ on the lock screen (D7
  below), and a sound iOS won't start is taken as one it has cut (D8 below).
- **Relates to:** 0043 (the metronome), 0132 (the click that drops out), 0325 (the click's own clock), 0388 (an engine is made
  when it's needed), 0402 (what the lock screen calls it)
- **Schema:** none. One optional value in the file the widgets read.

## Context

Somebody with a guitar on their knee wants a click. Red Moon's widget and its Control Center button both opened the app to
give them one, over whatever they were reading, because the click lived in the Metronome's screen: no screen, no click. And a
button that only ever starts can't be how you stop it.

## Decision

**D1. The widget's ▶ and the Control Center switch start the click where you are, and stop it.** The widget's button is ■
while it goes. The switch is lit, with *96 BPM* under its name, and says *Off* when it isn't. It starts as the widget has since
0396: the tempo, bar and feel it last played, over the band as it was left. Anywhere else on the widget still opens the
Metronome, clicking. Free, as the Metronome is.

**D2. iOS runs the button's intent in the app, and the app has a click that needs no screen.** The two intents are
`AudioPlaybackIntent`s, which is what tells iOS to start Red Moon in the background, with leave to make a sound, instead of
running them in the widget. They pull one wire (`ClickSwitch`), which the app connects to `LoneClick` as it launches. There are two
because Control Center's switches take a kind of intent iOS 17 doesn't have. Neither is offered to Shortcuts or Siri.

**D3. One Metronome.** While a Metronome is open, the button is that Metronome's: it does what the lock screen's button does,
playing and pausing, and never arms a take (0303 D3). Only with none open does a press make a click of its own.

**D4. One thing at a time.** A press pauses everything Red Moon is playing, as another app's sound would. The other way round,
the click with no screen ends when a song, a loop, an exercise or a take plays, when the tuner starts listening, and when a take
starts recording. Two pulses at once are no use to anyone, and there'd be no way on screen to stop the second. A song that's only
been opened isn't playing, so the click goes on. So it does under a sound that's over in a moment, a chord's **Hear** or a
puzzle's notes. While a take is being recorded a press does nothing: the click would be in it. An open Metronome recording its own
is the exception, because there the click is what the take is of.

**D5. If Red Moon was left at its Home, the Metronome comes up when you open it with the click going.** It takes the click over
without missing a beat, and from there it's an ordinary Metronome: Back ends it. Without this there'd be a click and nothing
on screen to stop it by. A click that starts with you at Home already, as the Action button's can, brings it up too.

It comes up once Home is all there is. The first-run questions go first, and so does whatever you opened Red Moon with: a song
shared from another app, from the moment its file starts being read; something somebody sent, and the question about it; the place
a widget or a reminder leads to. The Metronome follows when that has gone, however long it takes. The invitation to sign a name
and the App Store question wait until you're next back at Home, as they already do for a widget's tap.

If Red Moon was left on any other screen, that screen stays, and the Metronome doesn't come up by itself when you go Home from
there either, so a click can be taken from one place to another. It has the click whenever it's opened.

**D6. Its time counts as practice**, as the Metronome's does: from when it was started, wherever that was. A Metronome that takes
it over logs the whole of it once.

**D7. With no screen, a pause is a stop.** The lock screen has only a pause, so that's how most people will stop it there, and
headphones coming out and a call pause it too. Whichever it was, it ends: its time is logged there and then, and other apps' music
can come back. The lock screen goes on showing it, and ▶ there starts it again, until something else in Red Moon plays. Active
listening and Improvise already work this way (0303, 0323). Left paused, it would wait where nobody can see it, with its engine
running in silence and the phone kept awake for it, and if iOS closed Red Moon in the meantime its minutes would be gone.

While it goes, the lock screen stays the click's. A song that has only been opened doesn't take its place: ⏸ would reach a song
that isn't playing, and the click would go on.

**D8. If iOS won't start a sound, nothing says it has.** It can refuse, as it may during a call: Apple says a session that
records is refused then, and one that only plays may go either way. Until now any ▶ that plays a click, a song or a loop turned
to ■ over silence when it did, because nobody asked whether the engine had started. Now the button outside goes back to ▶, and
a Metronome or an exercise stays as it was. A song or a loop goes to paused, as if a call had come just after it started. The
same check covers a Metronome paused while its output changed, which can stop the engine without Red Moon noticing: **Resume**
starts it. In Settings, a click sound's row lights only if there's something to hear.

**D9. The buttons say what's true.** The app writes whether the click is going as it starts and stops, whatever did it: the
button, the lock screen, headphones coming out, a call. It writes the tempo as a ramp moves it, and an open Metronome that's
paused gives the tempo it would go on at. A click ended by closing Red Moon in the app switcher is put right as the app ends when
iOS says so, and at the next launch when it doesn't: until then the widget can show a ■ for a click that has stopped, and pressing
it puts that right too.

## Alternatives considered

- **Play the click in the widget's own process.** An extension can't play in the background, and is gone in seconds.
- **Leave the Metronome's screen made, out of sight, and drive that.** A screen that exists to hold a sound is what this undoes.
- **A button, not a toggle, on the widget.** iOS draws a toggle's other side as it's pressed. A button waits for the app to
  wake, start and answer, which is long enough to press it again.
- **Bring the Metronome up over any screen.** Somebody reading a tab with a click going would lose their place.
- **Let a song play over the click.** The song has a click of its own that follows it.
- **Keep it paused for a few minutes, then end it.** It would carry its clock on, at the cost of a timer and of its start being
  written down somewhere in case iOS closed the app first. A pause that ends it needs neither.
- **A small player along the bottom of every screen.** It would be the honest answer to *what's making that sound* everywhere,
  and it's a change to every screen. Not decided here.

## Consequences

- `LoneClick` is the second thing that can own the Metronome's engine, and the only one that outlives a screen. A new screen
  that shows a Metronome has to call `opened` and `closed`, or the button will start a second click under it. On an iPad there can
  be two, one opened from a song over the one from Home. The button is the newest one's, and then the other's.
- Home meets the click only while `HomeView.isQuiet`: no page, no cover, no file being read, no question about one. Anything new
  that opens over Home or arrives from outside has to count there, or the Metronome will come up on top of it.
- A press can launch Red Moon in the background, and iOS builds Home as it does, before the press is acted on. So what Home does
  as it appears can now happen with nobody there. The invitation to sign a name and the App Store question wait until Red Moon is
  in front; anything added to Home's arrival has to ask itself the same.
- `NowPlayingHub` hears about every play in the app, so it's where *something else is playing* is noticed. A producer that claims no
  lock screen (Hear, a preview) isn't seen, which D4 wants. A song tells it as it starts to play, and not when its screen next
  notices, which can wait while Red Moon is behind another app.
- `pauseAll()` is what to call before playing something over whatever is there. `perform(.pause)` is the lock screen's own, and
  reaches only the one on top, which can be a take that has run out with an exercise still clicking under it.
- What takes over from the click can be counting on the audio session with no claim of its own: a take being played back, **Hear**
  on a chord somebody sent, or a loop played a second time. So a click that gives way leaves the session on, and one that's stopped
  switches it off for other apps. A pause is a stop, a moment later, so a sound that starts at once, as **Hear** does, ends the
  click with `end(givingWay: true)` before it calls `pauseAll()`.
- Two short goes with a pause between them are two sittings, and each has to reach 30 seconds to be logged.
- **Tried by Tomisin on their iPhone, 2026-12-25, all working**, because the simulator doesn't hold an app to these rules: a
  press with Red Moon closed, and with it closed in the app switcher; with the phone locked, and just after a restart before
  it's been unlocked; the click still going after five minutes locked; a pause from the lock screen and from headphones, then ▶
  there, straight away and ten minutes later; during a call, a press, and ▶ on the Metronome, an exercise and a song, each of
  which is heard or says that it isn't; a press while a take is being recorded; Control Center, the Lock Screen and the Action
  button.
