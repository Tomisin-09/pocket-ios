import SwiftUI

/// Chords in the scale's settings (ADR 0436 D2–D4): how it asks, which of the key's chords, which shapes, and what the notes are
/// marked with.
extension QuizSettingsSheet {
    @ViewBuilder var chordsInTheScale: some View {
        let asks = settings.scaleChordsAsk
        heading(QuizCopy.askForHeading)
        QuizPickChips(options: ChordInScaleQuestion.AsksFor.allCases.map { way in
                          let words = QuizCopy.chip(way)
                          return .init(value: way, text: words.top, detail: words.bottom, spoken: QuizCopy.spoken(way),
                                       staysOn: asks.ways == [way])
                      },
                      picked: Set(asks.ways), whyItStays: "The last one picked stays on.",
                      identifier: { UITestHooks.quizAskFor($0.rawValue) }, flip: { way in
                          if let next = asks.flipping(way) { update { $0.scaleChordsAsk = next } }
                      })
        heading(QuizCopy.numbersHeading)
        list(NumberSet.allCases, chosen: settings.scaleChordNumbers, label: QuizCopy.label) {
            $0.scaleChordNumbers = $1
        }
        shapes(\.scaleChordShapes)
        if let line = QuizCopy.neverAskedLine(ChordInScaleQuestion.neverAsked(
            settings.scaleChordNumbers, settings.scaleChordShapes, on: instrument)) {
            note(line)
        }
        heading(QuizCopy.labelsHeading)
        segments(ScaleNoteLabels.allCases, chosen: settings.scaleChordLabels, words: QuizCopy.segment) {
            $0.scaleChordLabels = $1
        }
    }
}
