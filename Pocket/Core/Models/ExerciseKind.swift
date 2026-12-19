import Foundation

/// The runtime **renderer** an exercise plays on (ADR 0065) — the visual/interactive surface the
/// run screen shows over the shared metronome/ramp engine. A small, **closed** set: one case per
/// surface that actually exists in code. It is *derived* from the user-facing `ExerciseTemplate`
/// (`template.renderer`), never stored on its own — the template is the single persisted axis, and
/// several templates (Scales, Chords, …) legitimately share the `.metronome` renderer until their
/// own surface ships. Adding a renderer is a deliberate, ADR-worthy change, not an open extension.
enum ExerciseKind: String, CaseIterable, Identifiable, Codable {
    /// The universal underlay and the fallback: today's beat dots + the ramp staircase. Every
    /// template that has no bespoke surface yet renders here.
    case metronome
    /// An animated down / up / rest arrow lane, the current slot lit — driven by `StrumPattern`.
    case strumming
    /// An animated fretboard, the current note lit as it walks the board — driven by
    /// `FretboardDrill`. The shared surface for spider walks, scales, picking and legato runs
    /// (ADR 0065 build 2). Falls back to `.metronome` when a fretboard-template exercise carries no
    /// drill payload yet (T5).
    case fretboard
    /// A chord-changing surface: the current chord's diagram, large, with the next chord previewed,
    /// swapping on the beat — driven by `ChordProgression`. Falls back to `.metronome` when a chords
    /// exercise carries no progression payload yet (T5).
    case chords
    /// The strumming lane and the chord-changing surface together, sharing one beat clock — driven
    /// by `StrumChordSheet`. Falls back to `.metronome` when a strum-chords exercise carries no sheet
    /// payload yet (T5).
    case strumChords
    /// **The puzzles' surface** (ADR 0065 T3's reserved `flashcard` kind, taken up by ADR 0378 D8): questions
    /// answered with a tap, with no metronome, no tempo and no ramp. Driven by `QuizExerciseContent`.
    case flashcard

    var id: String { rawValue }
}
