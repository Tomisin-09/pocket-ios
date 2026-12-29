# Audio gotchas — a pre-flight checklist

Lessons from building sound that has to keep time on a phone, most of them from the drone audition
(ADR 0352, 2026-12-09). **Most of these only show on a phone, with the screen off.** The simulator
renders in small, steady slices and never sleeps, so it passes code that breaks in a pocket. Run this
checklist before writing anything that schedules, renders or measures audio. Each item names the ADR
that paid for it.

## Before building: hear it on the phone

- [ ] **Put a new sound on a Debug-only screen and play it on the phone before building a screen
      around it.** The drone audition found two faults that no simulator run showed: a stutter with
      the screen off, and changes that took minutes after the phone had slept. Both were fixed before
      the metronome depended on them. → ADR 0352, ADR 0327 (the same approach for recordings)
- [ ] **Have the screen measure itself.** Readings on screen, such as the largest render slice, the
      longest timer wait, late events and the I/O buffer, turned "it stutters" into a cause. Read
      the readings before naming a cause: the first explanation of the stutter (the fill timer
      stalling) was contradicted by a 36 ms longest wait. A late strum on unlocking was the
      opposite case: the waits the probe read (`FillProbe`, Debug) were the cause. → ADR 0362 D8

## Scheduling: queue ahead, or render on the audio thread

- [ ] **A locked phone asks for 4096 frames at a time: 85 ms at 48 kHz** (Apple QA1606), against
      about 10 to 20 ms awake. The I/O buffer duration does not change; the slice does. Anything
      queued only 100 ms ahead has about one slice of room.
- [ ] **A sustained sound queued ahead like the click runs dry with the screen off.** The first drone
      queued its buffers 100 ms ahead and stuttered on the speaker (356 gaps in one play). Render it
      on the audio thread instead (`AVAudioSourceNode`), so it is made as the phone asks for it.
      → ADR 0352 D5
- [ ] **A sound that must land on its beat needs three slices of look-ahead with the screen off.** A
      change placed after what has been rendered plus a slice (the margin below) is fine for a drone's
      fade, but a chord placed there is heard late. The scheduler meets a beat when it enters the
      look-ahead, which, with the render head moving 85 ms at a time, can be 15 ms before it. The keys
      lagged on about every third bar with the screen locked until the look-ahead grew to three of the
      latest slices and a little (267 ms asleep, 100 ms awake). Test it on the timeline with a phone
      that locks partway, not one that starts locked. → ADR 0358 D7, `MetronomeScheduler.horizonFrames`
- [ ] **With the screen off, a fill can wait a third of a second, and it still can as the phone
      wakes.** The scheduler's fills, every 10 ms awake (37 ms at most), waited 300 to 370 ms at times
      asleep, and once 1.5 s on waking into the screenshot editor. A look-ahead that fell back to
      100 ms the moment the slice shrank left a strum 90 ms late on unlocking. So asleep the look-ahead
      is three slices and half a second (768 ms at 44.1 kHz), kept for 3 s after the phone wakes. Test
      it with a phone that sleeps and wakes, with the fills waiting as the phone made them wait. The
      waits come with Low Power Mode: with it on, charging or not, 236 to 370 ms; with it off, 34 ms
      at most as the phone woke. So pass it in Low Power Mode, and once with another app in front: with
      Photos in front, the fills were held up and a strum came in 20 ms late on the awake look-ahead.
      → ADR 0362 D8, `LookAheadSlice`
- [ ] **A screen shows what is heard, never what the fill has passed.** The fill meets a downbeat up
      to the look-ahead before it sounds (768 ms asleep, above), so a bar or a chord read from the fill's
      state changes on screen that much early. Note each downbeat as the fill passes it, and read the
      last at or before the render head less the output latency, where the beat row's dot is read.
      Passed on the phone, 2026-12-13. → ADR 0363 D8, `ChordSchedule.downbeat(heardAt:)`,
      `MetronomeScheduler.Hearing`
- [ ] **The output latency belongs to the route, so read it again whenever the route changes.** Read
      once at Start, headphones connected mid-play left the dot and the chord card about a fifth of a
      second ahead of the sound, and a resume on the speaker after they came out left both behind. Read
      it at Start, on Resume and on every `routeChangeNotification`, whatever its reason. Found on the
      phone. → ADR 0363 D8, `StandaloneMetronomeEngine.readOutputDelay()`
- [ ] **Size margins from the latest slice, never the largest seen.** A margin that remembered the
      85 ms sleep slice stayed wider than the click's look-ahead after the phone woke, so no downbeat
      could take a change. → ADR 0352 D5, `DroneFeed.reach`
- [ ] **Put a second voice on the click's clock.** Convert with the click node's own time
      (`playerTime(forNodeTime:)` less the node time), measured once a play. Through the mixer's
      sample-rate converter a source node lags a player node by a constant 9 samples at 48 kHz, with
      no drift. → ADR 0352 D5

## The audio thread

- [ ] **No allocation, no blocking lock, no retain or release** in a render block. Only *try* a lock
      (`withLockIfAvailableUnchecked`), keep the last state when it's busy, and read samples through
      raw pointers. No Swift arrays in the render path: a fixed struct of slots (`DroneRenderer.Slots`).
- [ ] **Keep everything the audio thread may still read alive until it has moved past it.** Hand
      over versioned states, and free a state's memory only once the audio thread reports a later
      version (`DroneFeed.handedOver`).
- [ ] **Every AVFoundation callback must be written `@Sendable`**: tap blocks, completion handlers,
      render blocks. A closure written in a `@MainActor` type otherwise takes main-actor isolation,
      and its executor check traps when AVFAudio calls it off the main thread. CI's older Xcode
      catches cases the local one hides. The drone's render block is built in a `nonisolated static`
      function for the same reason (`DroneVoice.makeNode`).

## Making sound

- [ ] **A Debug build runs plain Swift loops about twenty times slower.** Synthesising a six-second
      loop took 1.2 s in Debug, too slow for a tap to be heard at the next downbeat; vectorised with
      Accelerate it took 31 to 77 ms. Time it in a Debug build, which is what's tested on the phone.
      → ADR 0352
- [ ] **A loop with no seam is whole cycles.** Count every partial in cycles per loop, not hertz,
      with its phase in integers; choose the loop's length per pitch so the root lands in tune
      (within 0.01 cent). A pure fifth (3:2) never beats; a tempered one wavers audibly under a drone.
      → ADR 0352 D2
- [ ] **Derive headroom from the click's loudest peak, don't write it as a number**, so retuning the
      click can't eat it unnoticed. → ADR 0352 D4, ADR 0140 §5
- [ ] **A sample library's notes aren't one level.** Meta Steel Guitar's medium notes run from G2's
      −15.3 to E5's −32.6 LUFS, the high notes the quietest. A strum hides that, but a note played
      alone doesn't, so measure every recording before playing one alone. → ADR 0378 D6
- [ ] **A player node's volume isn't a switch.** Set to 0 while nothing sounds, it isn't taken in until the next sound,
      which then fades from the old volume over its first 20 ms or so: 0.45, 0.39, 0.34 … 0.02 of a tone at 0.5, on iOS
      26.5 and 18.5. A click is loudest at its start, so one turned off that way is heard once more, a sixth
      quieter. To silence what's queued, don't queue it. → ADR 0423 D2, `MetronomeTimeline.clickIsOff`
- [ ] **Measure a short phrase by its loudest 400 ms, not its integrated loudness.** Integrated
      loudness averages every gated block, so two notes read 4 LU over the second alone only because
      they have two attacks. The loudest moment is what's heard as a level jumping. → ADR 0378 D6

## Owning an engine

- [ ] **Make an engine when its screen opens, never in a view's `init` or a stored default.** SwiftUI makes a
      `NavigationLink`'s destination along with the row it's in, and runs a sheet's closure again with every change to
      the screen under it. The Library made an engine for every song on screen, and all of them again after each save.
      Hold it with `@MadeOnce` (`Pocket/UI/MadeOnce.swift`), and let `EnginesMadeOnOpeningTests` say so. The lint fails on
      a `@State` holding one of the types it knows: add a new type to it. → ADR 0388
- [ ] **An engine thrown away as headphones connect can take the app with it.** One let go a tenth of a second before it
      was told its hardware had changed is the likeliest cause of a crash on 2026-12-24. Every spare engine is another
      chance, so make none you won't use, and on closing ask first: `$click?.stop()`. → ADR 0388
- [ ] **Ask whether the engine runs before saying that something plays.** `AVAudioPlayerNode.play()` on one that doesn't
      does nothing and says nothing (tried on iOS 18.5, 26.5 and 27.3), and the node stays silent when the engine does
      start. What raises, which closes the app and can't be caught in Swift, is playing a node that has no engine, or one
      left unconnected in an engine that runs. iOS can refuse to start an engine, so any ▶ could turn to ■ over silence.
      During a call, Apple's page on `setActive` says it refuses a session that records, and that one that only plays may
      go either way. Go through `AudioPlumbing.startIfNeeded`, and when it says no leave the button as it was.
      `AudioPlumbing.refusesSound` stands in for the refusal in a test. → ADR 0405 D8
- [ ] **What stops to make way for another sound leaves the session on.** `setActive(false)` stops whatever is playing
      by then, and a take being played back has no claim on the session of its own. → ADR 0405 D4
- [ ] **A widget's button that plays starts the whole app, in the background.** iOS makes the scene and SwiftUI builds
      Home, about two seconds before the intent is performed, with `scenePhase` at `.background` from the start. So
      whatever Home does as it appears, like asking a question, has to wait for `.active`. → ADR 0405

## Testing

- [ ] **Offline manual rendering has a race:** an event scheduled on a player node that is already
      running is sometimes picked up a render late (31 runs in 40 one evening). Queue test events
      before `play()`. → ADR 0352, *Verification*
- [ ] **A real-time test on the simulator plays through the Mac's default output.** With Bluetooth
      AirPods as the output, a test that waits on a node's render head saw nothing render (0 beats
      queued). Check the output device before suspecting the change. → memory
      `mac-bluetooth-output-fails-realtime-audio-tests`
- [ ] **A red run naming only audio-engine classes, with no assertion lines,** is the simulator's
      audio deadlock, not the change: rerun those classes alone. → memory
      `local-pocketlogic-audio-hal-deadlock`
