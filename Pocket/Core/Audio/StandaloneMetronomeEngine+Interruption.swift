import AVFoundation

// MARK: - An interruption pauses the click (ADR 0323)
//
// A call, Siri, an alarm or another app's audio stops Red Moon's audio: the session is `.playback`,
// which doesn't mix. The system stops this engine without telling it, so until ADR 0323 the transport
// stayed `.playing` over silence: the Metronome's ■ stayed lit, an exercise run's ramp went on climbing
// with nothing heard, and the Metronome's practice-log count (ADR 0242, the time the click sounded) ran
// on for as long as the player was away. The output going away (headphones pulled out) pauses it too
// (D4), and any change of output reads its delay again (ADR 0363 D8). Split out of the core file for
// the 400-line budget; the observer, the flag it sets and the delay are stored there.

extension StandaloneMetronomeEngine {

    /// The engine has been stopped under the click: pause, exactly as the on-screen Pause does, so the
    /// session clock banks what sounded, a ramp holds its plateau, and Resume carries on from there.
    /// Nothing resumes by itself (ADR 0323 D2).
    func wasInterrupted() {
        sessionNeedsReassert = true
        pause()
    }

    /// Before a resume: bring back what's gone while the click was paused. An interruption deactivates the
    /// session and stops the engine; an output at another sample rate stops the engine and says nothing to
    /// anybody. `pause` never stops it, so without this a resume would light the transport over silence, or
    /// play the click on an engine that isn't running, which closes the app. A `start` reasserts the session
    /// already (`configureSession`). Returns whether the engine runs: with a call on it doesn't, and the
    /// click stays paused (ADR 0405 D8).
    func restartAudio() -> Bool {
        if sessionNeedsReassert { AudioPlumbing.ensurePlaybackSession(label: "metronome") }
        sessionNeedsReassert = !startEngineIfNeeded()
        return !sessionNeedsReassert
    }

    /// iOS wouldn't start the sound: there's a call on (ADR 0405 D8). The click stays stopped, gives back the
    /// session it had just claimed, and lets go of the run that was waiting on it.
    func wasRefused() {
        clearRun()
        AudioPlumbing.releaseSession(label: "metronome")
    }

    /// What ends with the click: a training run (ADR 0046), a strum pattern's preview (ADR 0071 R5) and a
    /// free-play climb (ADR 0048).
    func clearRun() {
        trainingRamp = nil
        strumSchedule = nil
        automatorRunning = false
        automatorCountingIn = false
    }

    // MARK: - The output's delay follows the output (ADR 0363 D8)

    /// Reads the output's delay as it is now, the hardware's latency and one I/O buffer, into
    /// `latencyFrames`: how far behind the render head the beat row's dot and the chord card are read, so
    /// they change on what is heard. A few milliseconds on the speaker; a fifth of a second or so over
    /// Bluetooth. Read at Start, on Resume and on every route change. Read only at Start, as it was until
    /// the phone pass of 0363, headphones put in mid-play left both ahead of the sound, and a resume on
    /// the speaker after they came out left both behind, until the next Start.
    func readOutputDelay() {
        let session = AVAudioSession.sharedInstance()
        latencyFrames = AVAudioFramePosition((session.outputLatency + session.ioBufferDuration)
                                             * clickVoice.clockSampleRate)
    }

    // Two tempo conveniences, here for the core file's line budget.

    /// Nudge the tempo by `delta` BPM (the −/+ steppers).
    func adjustBPM(by delta: Int) { setBPM(bpm + delta) }

    /// The Italian tempo marking for the current tempo (ADR 0043, slice 1).
    var tempoMarking: TempoMarking { TempoMarking.marking(forBPM: Double(bpm)) }
}
