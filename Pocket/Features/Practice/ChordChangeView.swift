import SwiftUI

/// The **live chord-changing surface** over the shared metronome clock (ADR 0065): the current
/// chord's diagram, large, with the next chord previewed small beside it, swapping on the beat as
/// the click runs. Unlike the fretboard/strum walking highlights this carries no flashing motion —
/// a chord held for a whole bar is the *content*, not decoration — so it isn't gated by the animate
/// preference; it simply reads which chord is active from the pure `ChordProgression` timing.
///
/// The engine publishes integer beats, which is all a per-bar change needs: reading
/// `engine.currentBeat` in `body` re-renders each beat, and the pure `activeIndex(atBeat:)` decides
/// the chord.
///
/// **Count-in is decoupled from the progression.** The engine's `currentBeat` counts *through* the
/// count-in (it doesn't reset at the first musical beat), so measuring the progression from the
/// absolute beat would let a 4-beat count-in eat the first chord's bar. It is counted from the first
/// musical downbeat instead (`StandaloneMetronomeEngine.drillBeat`), so chord 1 always gets its full hold starting
/// on beat 1, after a pause as after a count-in. The surface is shown *throughout* the count-in (chord 1
/// static, "Get ready"), so it never disappears during the count and pops back in.
struct ChordChangeView: View {
    let engine: StandaloneMetronomeEngine
    let progression: ChordProgression
    var tint: Color = PocketColor.practice

    /// The active change index, or `nil` before the first downbeat and while nothing plays.
    private var activeIndex: Int? {
        engine.drillBeat.flatMap { progression.activeIndex(atBeat: Double($0)) }
    }

    var body: some View {
        ChordNowAndNext(progression: progression, activeIndex: activeIndex, tint: tint)
    }
}

/// The chord playing, large, and the next one small beside it. `ChordChangeView`'s whole surface and the upper
/// half of `StrumChordsView`'s, which keep the time: this only draws which change is active.
struct ChordNowAndNext: View {
    let progression: ChordProgression
    /// The change playing, or `nil` before the run's first downbeat, when the first stands waiting.
    let activeIndex: Int?
    /// Whether a strumming lane shares the card, and its height, on an iPad on its side.
    var withLane = false
    var tint: Color = PocketColor.practice
    @Environment(\.runShapeSize) private var size

    var body: some View {
        let index = activeIndex ?? 0
        let current = progression.change(at: index)?.voicing
        let next = progression.nextIndex(after: index).flatMap { progression.change(at: $0)?.voicing }
        let isRunning = activeIndex != nil
        let height = size.isInPanes ? size.chordsHeight(withLane: withLane) : nil
        let widths = size.playingChordWidths(rowHeight: height)

        HStack(alignment: .top, spacing: 24) {
            if let current {
                ChordDiagramView(voicing: current, isActive: isRunning, tint: tint)
                    .frame(maxWidth: widths.now)
                    .animation(.easeInOut(duration: 0.15), value: current)
            }
            if let next {
                VStack(spacing: 6) {
                    Text(isRunning ? "Next" : "Get ready")
                        .font(.futura(.caption, weight: .semibold))
                        .foregroundStyle(PocketColor.textSecondary)
                    ChordDiagramView(voicing: next, isActive: false, tint: tint)
                        .frame(maxWidth: widths.next)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .animation(.easeInOut(duration: 0.15), value: index)
    }
}

#Preview("Chord change") {
    ChordChangeView(engine: StandaloneMetronomeEngine(), progression: .gMajorPop)
        .padding()
        .background(PocketColor.background)
        .preferredColorScheme(.dark)
}
