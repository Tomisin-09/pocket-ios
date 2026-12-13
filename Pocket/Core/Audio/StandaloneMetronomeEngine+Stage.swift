import Foundation

/// The metronome's **playing view** (ADR 0363): what its title and its tempo line say, read from the click as
/// it is heard. Split out of `StandaloneMetronomeEngine` like `+Warning`: the core file sits at the 400-line
/// ceiling. The arithmetic is in the pure `MetronomeStage` and `MetronomeStageWords`.
extension StandaloneMetronomeEngine {

    /// One tick's reading (D8), published only when it changes: once a bar, as the chords' downbeat is heard.
    func hearStage(_ hearing: MetronomeScheduler.Hearing) {
        var next = stage
        next.hear(hearing.beat, chord: hearing.chord, countingIn: automatorCountingIn)
        next.keepReached(bpm: bpm, rampActive: isRampActive)
        if next != stage { stage = next }
    }

    /// The line under the title: *Paused*; *Counting in · 4/4*; the chords' bar, *Bar 5 of 12 · 4/4*; or the
    /// bars since the play began, *Bar 7 · 4/4*. `nil` while stopped.
    var stageTitle: String? {
        switch transport {
        case .stopped:
            return nil
        case .paused:
            return MetronomeStageWords.paused
        case .playing:
            let loopBar = chords?.settings.isOn == true ? stage.loopBar : nil
            return MetronomeStageWords.title(countingIn: automatorCountingIn, loopBar: loopBar,
                                             playBar: stage.playBar, meter: timeSignature.name)
        }
    }

    /// What the line under the tempo says of a ramp (D7), read from the ramp's own counter, the one that steps
    /// the tempo, so the words and the step agree. `nil` with no ramp to speak of.
    var stageRampLine: String? {
        let change = isRampActive && !automatorCountingIn
            ? activeRamp.pendingChange(elapsedBars: automatorBarsElapsed, elapsedSeconds: automatorSecondsElapsed)
            : nil
        return MetronomeStageWords.rampLine(countdown: automatorCountdown, change: change,
                                            ceiling: automatorNoLimit ? nil : automatorCeiling,
                                            reached: stage.reachedBPM)
    }
}
