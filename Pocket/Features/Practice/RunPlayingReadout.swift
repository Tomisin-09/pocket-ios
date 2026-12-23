import SwiftUI

/// A run's tempo while it plays or pauses: under the board, at the metronome's size (ADR 0371 D5), so the
/// number reads at a glance from the hands. Fixed in points, as the metronome's is (ADR 0353 D1); the caption
/// and the line under it scale with the text size. In two panes on an iPad it is larger (`RunReadoutSize`, ADR
/// 0382 D4).
struct RunTempoFigure: View {
    let text: String
    var tint: Color = PocketColor.textPrimary
    @Environment(\.runReadoutSize) private var size

    init(_ text: String, tint: Color = PocketColor.textPrimary) {
        self.text = text
        self.tint = tint
    }

    var body: some View {
        Text(text)
            .font(.system(size: size.figure, design: .monospaced))
            .foregroundStyle(tint)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .contentTransition(.numericText())
            .accessibilityIdentifier("Run tempo")
    }
}

/// The caption under the tempo: what the number counts (*BPM · Andante · 8ths*), *Counting in*, or the pass a loop
/// is on.
struct RunTempoWords: View {
    let text: String
    let style: Font.TextStyle
    let tint: Color
    @Environment(\.runReadoutSize) private var size

    init(_ text: String, style: Font.TextStyle = .caption, tint: Color = PocketColor.textSecondary) {
        self.text = text
        self.style = style
        self.tint = tint
    }

    var body: some View {
        Text(text)
            .font(.futura(style, scaledBy: size.words))
            .foregroundStyle(tint)
    }
}

/// Keeps the place of the line and the step marks under the tempo while a run counts in, on an iPad on its side
/// (ADR 0382 D4). There the readout stands in the middle of the room under the board, so without them the figure
/// would sit lower through the count-in and jump up as the climb begins. On a phone it hangs from the board above
/// it, and nothing is kept.
struct RunReadoutPlace: View {
    /// A run of one step has no marks (`RunStepMarks`).
    let hasMarks: Bool
    @Environment(\.runReadoutSize) private var size

    var body: some View {
        VStack(spacing: 2) {
            Text(" ").font(.futura(.subheadline, scaledBy: size.words)).padding(.top, 6)
            if hasMarks { Color.clear.frame(width: 1, height: 6 * size.words).padding(.top, 12) }
        }
        .hidden()
    }
}

/// The run's step marks (ADR 0371 D7): a short bar per step, filled to the step playing, in the staircase's
/// two weights. They share the width when a run has many steps, so the longest run still fits the SE.
struct RunStepMarksRow: View {
    let marks: RunStepMarks
    var tint: Color = PocketColor.practice
    @Environment(\.runReadoutSize) private var size

    var body: some View {
        HStack(spacing: 4 * size.words) {
            ForEach(0..<marks.count, id: \.self) { index in
                Capsule()
                    .fill(tint.opacity(marks.isFilled(index) ? 0.95 : 0.25))
                    .frame(maxWidth: 18 * size.words)
                    .frame(height: 6 * size.words)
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
