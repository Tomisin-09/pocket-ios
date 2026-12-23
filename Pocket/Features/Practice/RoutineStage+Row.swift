import Foundation

/// What the routine player says about a block: in its list of blocks beside a run (`RoutineSetList`, ADR 0382
/// D4), and under *Up next* on the Done screen. The same words and icon as the block's row in the routine
/// (`RoutineItemRow`), and how long it runs.
extension RoutineStage {

    /// The unit's command and reach (an exercise), its song (a loop) or its artist (a song). A loop that runs in
    /// a mode of its own names the mode first. `nil` for a rest, and for a block with nothing to say.
    var detailLine: String? {
        switch payload {
        case .exercise(let exercise):
            let label = exercise.commandProgressLabel
            return label.isEmpty ? nil : label
        case .loop(let loop):
            return loop.song?.title
        case .earLoop(let loop):
            return Self.line(for: .ear, loop: loop)
        case .improviseLoop(let loop):
            return Self.line(for: .improvise, loop: loop)
        case .song(let song):
            return song.artist.isEmpty ? "Play-along" : song.artist
        case .rest:
            return nil
        }
    }

    private static func line(for mode: LoopRunMode, loop: Loop) -> String {
        loop.song.map { "\(mode.label) · \($0.title)" } ?? mode.label
    }

    /// The block's icon: the exercise's kind, the loop's mode, a song or a rest.
    var symbolName: String {
        switch payload {
        case .exercise(let exercise): exercise.template.iconName
        case .loop: "repeat"
        case .earLoop: LoopRunMode.ear.symbolName
        case .improviseLoop: LoopRunMode.improvise.symbolName
        case .song: "music.note"
        case .rest: "pause.fill"
        }
    }

    /// How long one run of the block takes, or `nil` when it has no end of its own. Priced as the block runs: a
    /// ramp fitted to the block's minutes (ADR 0129), a round of puzzles by its questions (ADR 0380 D6), and a
    /// block without a ramp by the minutes it was given.
    func seconds(rest: Int = AppSettings.routineRestSeconds) -> Double? {
        switch payload {
        case .exercise(let exercise):
            switch exercise.template {
            case .freeform:
                return plannedSeconds
            case .quiz:
                let questions = exercise.quizContent?.length ?? QuizRound.startingLength
                return Double(questions) * SessionEstimate.secondsPerPuzzleQuestion
            default:
                var ramp = exercise.ramp
                if let plannedMinutes {
                    ramp = SessionEstimate.fitted(ramp, toMinutes: plannedMinutes,
                                                  beatsPerBar: exercise.beatsPerBar, phrase: exercise.phrase)
                }
                return SessionEstimate.seconds(forRamp: ramp, beatsPerBar: exercise.beatsPerBar)
            }
        case .loop(let loop):
            var ramp = loop.ramp
            if let plannedMinutes {
                ramp = LoopEstimate.fitted(ramp, toMinutes: plannedMinutes, regionSeconds: loop.regionSeconds)
            }
            let seconds = LoopEstimate.seconds(forRamp: ramp, regionSeconds: loop.regionSeconds)
            return seconds > 0 ? seconds : nil
        case .earLoop, .improviseLoop:
            return plannedSeconds
        case .song(let song):
            return song.duration > 0 ? song.duration : nil
        case .rest:
            return Double(rest)
        }
    }

    private var plannedSeconds: Double? { plannedMinutes.map { Double($0) * 60 } }

    /// The block's length in words, all its runs counted: `1 min 40 s`, `3 × 1 min 40 s`, `×3` for a block that
    /// repeats and has no end of its own, and `nil` when there is nothing to say.
    func lengthLabel(rest: Int = AppSettings.routineRestSeconds) -> String? {
        let one = seconds(rest: rest).map(RunLength.plain(seconds:))
        guard reps > 1 else { return one }
        return one.map { "\(reps) × \($0)" } ?? "×\(reps)"
    }
}
