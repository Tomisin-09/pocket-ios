import SwiftUI

/// The **live strum-and-chords surface** (ADR 0065): the chord-changing view stacked over the
/// strumming lane, both counted from **one first beat**, the first musical downbeat
/// (`MetronomeStage.originBeat`), so a chord's hold and the strum pattern's wrap measure from the same zero
/// rather than the engine's absolute `currentBeat`, which counts through the count-in. The surface is shown
/// *throughout* the count-in, sitting static until that beat, so it doesn't disappear during the count and
/// pop back in when the music starts.
///
/// The two surfaces stay **independent** past that shared beat: the chord progression advances on
/// its own `lengthInBeats`, the strum pattern wraps on its own — there is no reset that restarts the
/// groove on a chord change. That would need impure, stateful bookkeeping neither pure timing model
/// carries today; instead a sheet whose groove length divides evenly into its per-chord hold (like
/// the shipped `.popGroove`) simply *reads* as locked, by construction, without the surfaces knowing
/// about each other.
///
/// Only the strum lane is gated by the `exerciseAnimates` preference (and Reduce Motion) — mirroring
/// `StrummingLaneView`. The chord surface is never gated, mirroring `ChordChangeView`: a per-bar
/// change is content, not flashing decoration.
struct StrumChordsView: View {
    let engine: StandaloneMetronomeEngine
    let sheet: StrumChordSheet
    var tint: Color = PocketColor.practice

    /// Where the run has got to, for the strum lane, which moves within a beat. The chords go by whole beats,
    /// counted from the same first downbeat.
    @State private var walk = RunWalk()
    @AppStorage(AppSettings.Key.exerciseAnimates) private var animates = AppSettings.exerciseAnimatesDefault
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.runShapeSize) private var size

    /// The active chord index, or `nil` before the first downbeat and while nothing plays.
    private var activeChordIndex: Int? {
        engine.drillBeat.flatMap { sheet.chordProgression.activeIndex(atBeat: Double($0)) }
    }

    var body: some View {
        VStack(spacing: RunShapeSize.laneSpacing) {
            ChordNowAndNext(progression: sheet.chordProgression, activeIndex: activeChordIndex, withLane: true,
                            tint: tint)
            strumSurface
        }
        .onChange(of: engine.currentBeat, initial: true) { _, beat in walk.hear(beat) }
        .accessibilityElement(children: .contain)
    }

    // MARK: - Strum surface

    @ViewBuilder
    private var strumSurface: some View {
        let scale = size.laneScale(withChords: true)
        if animates && !reduceMotion {
            TimelineView(.animation) { context in
                StrumLane(pattern: sheet.strumPattern, activeIndex: activeSlot(at: context.date), tint: tint,
                          scale: scale)
            }
        } else {
            StrumLane(pattern: sheet.strumPattern, activeIndex: nil, tint: tint, scale: scale)
        }
    }

    /// The strum pattern's slot sounding at `now`, where the run has got to.
    private func activeSlot(at now: Date) -> Int? {
        walk.position(at: now, in: engine).flatMap(sheet.strumPattern.activeSlotIndex(atBeat:))
    }
}

#Preview("Strum & chords") {
    StrumChordsView(engine: StandaloneMetronomeEngine(), sheet: .popGroove)
        .padding()
        .background(PocketColor.background)
        .preferredColorScheme(.dark)
}
