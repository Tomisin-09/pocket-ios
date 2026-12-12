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
      stalling) was contradicted by a 36 ms longest wait.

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
