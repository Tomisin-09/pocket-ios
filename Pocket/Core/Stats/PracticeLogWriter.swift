import Foundation
import SwiftData

/// The **one insert path** into the practice log (ADR 0117), mirroring `JournalWriter`: every seam
/// that finishes a unit-run comes through here, so the log can't grow a second way of being written
/// with slightly different rules.
///
/// Called from the run screens' natural-completion callbacks — the moment a ramp runs its full course
/// — which is one seam serving both a standalone run and a routine block, since a block *is* the same
/// run screen with a `RoutineRunContext`. Writing here rather than on the Done screen means a run
/// still logs when auto-advance skips that screen, when the block is ear-training (which has no Done
/// gate at all), and when the player backs out of it: the Done screen collects a self-rating and a
/// note, which are optional; the minutes are not.
///
/// A run that is **stopped by hand** logs nothing. That is deliberate — the log records completed
/// unit-runs, and an aborted run has no honest length or tempo to claim. The **Metronome screen**
/// is the exception (ADR 0242): it has no course to complete, so stopping is how it ends, and its
/// length is the time the click sounded. So is the **song player** (ADR 0322), for the time its audio
/// sounded, written as the screen closes.
///
/// **The "one seam" above holds for the *ramped* screens only.** Ear training (ADR 0104) and
/// improvising (ADR 0135) are a shared core view inside several different hosts, not one screen with
/// an optional context — so the seam is per-host, and putting the call in the routine host alone left
/// the four standalone hosts logging nothing at all until 2026-08-18. Those two modes now clock from
/// `RampLessRunLog` on the shared core; the routine block still logs at its own Done/planned-length
/// seam, because there **skip and exit must keep logging nothing**.
@MainActor
enum PracticeLogWriter {

    /// Runs shorter than this are dropped as noise rather than logged. A real ramp is at least tens of
    /// seconds; anything under a second is a completion that fired without a run behind it, and a log
    /// full of zero-length rows would inflate the session count while adding no minutes.
    nonisolated static let minimumSeconds: Double = 1

    /// The floor for a **metronome** run (ADR 0242) — thirty seconds, not one. The Metronome screen
    /// is also where you go to hear what a tempo sounds like, and a five-second listen must not mark
    /// a day as practised. Thirty seconds is long enough that the click was played *with*, and short
    /// enough that a real minute of practice is never lost to it. Every other kind keeps
    /// `minimumSeconds`: a ramp or a loop that ran at all was practice.
    nonisolated static let metronomeMinimumSeconds: Double = 30

    /// The shortest run of `kind` the log keeps. The song player's two kinds (ADR 0322) keep its floor,
    /// for the Metronome's reason: it is also where you go to check what a song or a loop sounds like.
    /// `SongPlayerTime` already holds a loop's run to it; this holds Exploring to it.
    nonisolated static func minimumSeconds(for kind: PracticeRunKind) -> Double {
        switch kind {
        case .metronome: metronomeMinimumSeconds
        case .songPlayerLoop, .exploring: SongPlayerTime.floorSeconds
        // A round only logs once it reaches its end screen (ADR 0378 D10), so it keeps the usual floor.
        case .exercise, .loop, .earLoop, .improvise, .song, .quiz, .other: minimumSeconds
        }
    }

    /// Append one completed unit-run. Returns whether a row was written, so a caller can tell "logged"
    /// from "too short to be real" without inspecting the store.
    ///
    /// Saves immediately: the log is append-only and one insert cheap, and a practice session is
    /// exactly the kind of thing that ends with the app being backgrounded before the next autosave.
    ///
    /// `songSourceID` and `unitLabel` (ADR 0241) say which song and what name, so the Practice log
    /// can list what you played. Every caller passes both that it has: a play-along its song, a
    /// loop-based run its loop's song, and every run the name it was shown under.
    @discardableResult
    static func log(kind: PracticeRunKind,
                    startedAt: Date,
                    endedAt: Date = .now,
                    unitUID: UUID?,
                    routineUID: UUID? = nil,
                    tempoBPM: Int? = nil,
                    tempoPercent: Int? = nil,
                    notesPerBeat: Int? = nil,
                    songSourceID: String? = nil,
                    unitLabel: String? = nil,
                    into context: ModelContext) -> Bool {
        let seconds = endedAt.timeIntervalSince(startedAt)
        guard seconds >= minimumSeconds(for: kind) else { return false }
        let run = PracticeRun(startedAt: startedAt,
                              durationSeconds: seconds,
                              kind: kind,
                              unitUID: unitUID,
                              routineUID: routineUID,
                              tempoBPM: tempoBPM,
                              tempoPercent: tempoPercent,
                              notesPerBeat: notesPerBeat,
                              songSourceID: songSourceID,
                              unitLabel: label(unitLabel))
        context.insert(run)
        context.saveOrLog()
        return true
    }

    /// A blank name is no name. The Practice log shows an unnamed loop as "Untitled loop", and storing
    /// `""` would freeze the blank instead of letting that fallback decide what it reads as.
    private static func label(_ name: String?) -> String? {
        guard let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
}
