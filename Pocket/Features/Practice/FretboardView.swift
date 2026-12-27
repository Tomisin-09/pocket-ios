import SwiftUI

/// The **live** fretboard over the shared metronome clock (ADR 0065 T3/T5): a thin skin over
/// `FretboardGrid` that asks where the run has got to (`RunWalk`), and the pure `FretboardDrill` which note
/// is active there.
///
/// **Shown throughout the count-in (static), the walk beginning where the count-in ends.** The board sits
/// fully plotted but with nothing lit during the count-in, so it doesn't vanish for the count and pop back
/// when the music starts — only the walk begins, one bar in. A run's note count isn't meter-bound (unlike a
/// strum pattern, always re-gridded to exactly one bar), so its cycle rarely divides evenly into the
/// count-in, and measuring from the click's first beat would start the walk mid-shape. Counted from the
/// first musical downbeat, note 0 (always the lowest-pitched note in the generated box, `CAGEDShape`) lands
/// exactly there, and so it does after a pause. While paused nothing lights.
struct FretboardView: View {
    let engine: StandaloneMetronomeEngine
    let drill: FretboardDrill
    var tint: Color = PocketColor.practice
    var labelMode: FretLabelMode = .none

    @State private var walk = RunWalk()
    /// The walking-highlight preference — **on by default** (ADR 0157), and forced off under the
    /// system Reduce Motion setting. Off shows a static, fully-plotted board.
    @AppStorage(AppSettings.Key.exerciseAnimates) private var animates = AppSettings.exerciseAnimatesDefault
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if animates && !reduceMotion {
                TimelineView(.animation) { context in
                    board(activeIndex: activeNote(at: context.date))
                }
            } else {
                board(activeIndex: nil)
            }
        }
        .onChange(of: engine.currentBeat, initial: true) { _, beat in walk.hear(beat) }
    }

    /// The grid, under the chord being played when the drill plays chords (ADR 0313): the run screen names
    /// the chord under the hand, and before the walk starts, the one it starts on.
    @ViewBuilder private func board(activeIndex: Int?) -> some View {
        let grid = FretboardGrid(drill: drill, activeIndex: activeIndex, tint: tint, labelMode: labelMode)
        if drill.chords == nil {
            grid
        } else {
            VStack(alignment: .leading, spacing: 12) {
                DrillChordLine(drill: drill, chord: drill.chordIndex(at: activeIndex))
                grid
            }
        }
    }

    /// The note sounding at `now`: the drill's, where the run has got to.
    private func activeNote(at now: Date) -> Int? {
        walk.position(at: now, in: engine, takesSwing: drill.takesSwing).flatMap(drill.activeNoteIndex(atBeat:))
    }
}

#Preview("Fretboard") {
    VStack(spacing: 24) {
        FretboardGrid(drill: .spiderWalk, activeIndex: 2)
        FretboardView(engine: StandaloneMetronomeEngine(), drill: .spiderWalk)
    }
    .padding()
    .background(PocketColor.background)
    .preferredColorScheme(.dark)
}
