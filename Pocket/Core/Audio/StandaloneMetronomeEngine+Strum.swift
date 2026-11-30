import Foundation

/// Strum-pattern **audio preview** support for the metronome engine (ADR 0071 R5): when armed with a
/// `StrumSchedule`, the driver's tick loop plays the pattern's down/up/accent/mute rhythm as clicks
/// (rests silent) instead of the meter's default accents. Phase 1 is a *rhythm* reference — the click
/// voice has no pitch, so it conveys **when and how hard** you strum, not the chord tone (ADR 0070: an
/// audition, never a graded backing track). Split out of `StandaloneMetronomeEngine` to keep it lean.
extension StandaloneMetronomeEngine {

    /// A resolved strum pattern for the scheduler: the per-slot click levels (`nil` = a silent rest)
    /// and the sub-tick grid (`slotsPerBeat`). Built from a pure `StrumPattern.clickIntensities`, so
    /// the only audio-specific step here is mapping intensity → `ClickLevel`.
    struct StrumSchedule {
        let levels: [ClickLevel?]
        let ticksPerBeat: Int
    }

    /// The live sub-tick grid: an armed strum pattern's slot resolution, else the subdivision's.
    /// One expression, read by the driver's scheduling loop and by the withdrawal's bar arithmetic,
    /// so the two can never disagree about how many ticks make a beat.
    var currentTicksPerBeat: Int {
        strumSchedule?.ticksPerBeat ?? max(1, subdivision.ticksPerBeat)
    }

    /// Arm (or clear) a strum-pattern preview before `start()`. `nil` restores the normal metronome.
    /// The pattern's cycle is one bar of slots; the scheduler wraps it for the preview's duration.
    func setStrumPattern(_ pattern: StrumPattern?) {
        guard let pattern, pattern.slotCount > 0 else { strumSchedule = nil; return }
        let levels = pattern.clickIntensities.map { $0.map(Self.clickLevel) }
        strumSchedule = StrumSchedule(levels: levels, ticksPerBeat: max(1, pattern.slotsPerBeat))
    }

    // The click decision a strum pattern feeds — the pattern's slot, the meter while counting in — is
    // `MetronomeTimeline.level(forTick:ticksPerBeat:)` (ADR 0325), reached through `+Timeline`.

    /// Map a pure strum intensity to the engine's click voice — accent → accent, a normal stroke →
    /// the beat click, a mute → the quieter subdivision "chuck".
    private static func clickLevel(_ intensity: StrumClickLevel) -> ClickLevel {
        switch intensity {
        case .accent: return .accent
        case .stroke: return .beat
        case .mute: return .subdivision
        }
    }
}
