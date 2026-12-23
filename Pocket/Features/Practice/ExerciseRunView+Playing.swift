import SwiftUI

/// `ExerciseRunView` while a run plays or is paused: the chord card, the board and the tempo under it (ADR 0371 D5,
/// as amended). Out of the view's file for its length.
extension ExerciseRunView {

    /// Playing or paused: the chord card, the board, then the tempo under it. In two panes the board keeps the card
    /// it had before Start, and the tempo stands in the middle of the room left under it (ADR 0382 D4).
    func liveReadout(in panes: RunPanes?) -> some View {
        // A drill with no board has no card: the beat dots and the tempo stand together in the middle of the pane.
        let hasShape = shapeTitle != nil
        return VStack(spacing: panes == nil ? 18 : RunPanes.spacing) {
            VStack(spacing: 18) {
                // The chord the band plays now and the next, above the board as row 6 drew it (ADR 0369 D5).
                if let chords = engine.chords, chords.settings.isOn {
                    RunChordCardView(engine: engine, chords: chords)
                }
                ExerciseTemplateSurface(engine: engine, exercise: exercise, labelMode: labelMode)
                    .modifier(RunShapeCardFrame(engine: engine, title: panes == nil ? nil : shapeTitle,
                                                keepsNote: exercise.kind == .fretboard,
                                                isUnderChordCard: hasChordCard))
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { measure.above = $0 }
            liveTempo(in: panes)
                .frame(minHeight: hasShape ? panes?.lowerHeight : nil)
        }
        .frame(minHeight: hasShape ? nil : panes?.lowerHeight)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
    }

    /// The band's chords play with this run, so their card stands over the board (ADR 0369 D5).
    var hasChordCard: Bool { engine.chords?.settings.isOn ?? false }

    /// The tempo under the board at the metronome's size, its caption, the line and the step marks (ADR 0371).
    /// The count-in's countdown holds the same place at the same size, so nothing moves when the climb begins.
    @ViewBuilder private func liveTempo(in panes: RunPanes?) -> some View {
        if let countdown = engine.automatorCountdown {
            // Count-in before the climb engages (ADR 0052) — the beat dots keep flashing above.
            VStack(spacing: 2) {
                RunTempoFigure("\(countdown)", tint: PocketColor.practice)
                RunTempoWords("Counting in")
                if panes != nil { RunReadoutPlace(hasMarks: routine.plateaus.count > 1) }
            }
        } else {
            VStack(spacing: 2) {
                RunTempoFigure("\(engine.bpm)")
                RunTempoWords(liveTempoCaption)
                // What the ramp does next, and the tempo-change warning in its window (ADR 0371 D2, ADR
                // 0131). Its own view so the per-tick read doesn't re-render the drill surface.
                RunRampLine(engine: engine)
                    .padding(.top, 6)
                // How far through the run, while it plays; paused, the staircase under this says it (D1, D7). In
                // two panes the staircase shows beside it, and the marks stay: Pause moves nothing here.
                if !showsStairs || panes != nil {
                    RunEngineStepMarks(engine: engine)
                        .padding(.top, 12)
                }
            }
        }
    }
}
