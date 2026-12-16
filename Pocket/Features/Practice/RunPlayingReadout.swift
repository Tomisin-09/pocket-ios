import SwiftUI

/// A run's tempo while it plays or pauses: under the board, at the metronome's size (ADR 0371 D5), so the
/// number reads at a glance from the hands. Fixed in points, as the metronome's is (ADR 0353 D1); the caption
/// and the line under it scale with the text size.
struct RunTempoFigure: View {
    let text: String
    var tint: Color = PocketColor.textPrimary

    init(_ text: String, tint: Color = PocketColor.textPrimary) {
        self.text = text
        self.tint = tint
    }

    var body: some View {
        Text(text)
            .font(TempoReadout.stopped.font)
            .foregroundStyle(tint)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .contentTransition(.numericText())
            .accessibilityIdentifier("Run tempo")
    }
}

/// The run's step marks (ADR 0371 D7): a short bar per step, filled to the step playing, in the staircase's
/// two weights. They share the width when a run has many steps, so the longest run still fits the SE.
struct RunStepMarksRow: View {
    let marks: RunStepMarks
    var tint: Color = PocketColor.practice

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<marks.count, id: \.self) { index in
                Capsule()
                    .fill(tint.opacity(marks.isFilled(index) ? 0.95 : 0.25))
                    .frame(maxWidth: 18)
                    .frame(height: 6)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: marks.filled)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(marks.spoken)
        .accessibilityIdentifier("Run step marks")
    }
}

/// An exercise run's step marks, read off its engine. Its own small view for `RunRampLine`'s reason: the
/// step is read from the ramp's counter, which the driver advances every ~20 ms.
struct RunEngineStepMarks: View {
    let engine: StandaloneMetronomeEngine
    var tint: Color = PocketColor.practice

    var body: some View {
        if let marks = engine.runStepMarks {
            RunStepMarksRow(marks: marks, tint: tint)
        }
    }
}
