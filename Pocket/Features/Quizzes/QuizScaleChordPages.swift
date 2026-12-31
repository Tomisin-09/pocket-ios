import SwiftUI

/// Chords in the scale (ADR 0436 D2, D4): a major scale's shape, and one of the key's chords inside it on three strings. The
/// player finds the chord's three notes, or says which chord the three ringed are, or, with only the chord showing, puts the rest
/// of the scale back on those strings. The answer is always the same picture: the chord, where it is in the scale.
struct ChordsInTheScalePage: View {
    let model: QuizRoundModel
    let question: ChordInScaleQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context

    /// Whether notes are looked for on the neck, as every kind but the number has it.
    private var isHunt: Bool { question.asksFor != .number }

    var body: some View {
        QuizPage(header: QuizQuestionHeader(quiz: .chordsInTheScale, isBack: isBack,
                                            title: QuizCopy.title(question, preference: model.spelling),
                                            sub: QuizCopy.sub(question, preference: model.spelling)),
                 waitsOnTheNeck: isHunt && !model.isAnswered) {
            neck.quizPagePadding(top: 20)
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.headline(question, right: model.wasRight, preference: model.spelling),
                               wasRight: model.wasRight,
                               lines: [QuizLine(text: QuizCopy.madeOf(question, preference: model.spelling))],
                               isLast: model.progress.isLast, hasYours: model.hasYours,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context, pageMoved: $0) })
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            } else if isHunt {
                QuizFoundRow(found: model.found.count, total: question.target.count) { model.showTheRest() }
            }
            if !isHunt { numbers }
        }
    }

    private var numbers: some View {
        let choices = question.choices(in: model.settings.scaleChordShapes)
        return QuizChipGrid(columns: choices.count > 4 ? 3 : choices.count) {
            ForEach(choices, id: \.self) { numeral in
                let number = QuizCopy.numeral(numeral)
                QuizChip(top: number, height: 54,
                         mark: .of(numeral, answered: model.isAnswered, right: question.numeral,
                                   picked: model.pickedNumeral),
                         colour: QuizProgressionLines.colour(numeral.step), spoken: number, plays: model.isAnswered) {
                    model.choose(numeral)
                }
                .accessibilityIdentifier(UITestHooks.quizNumberChip(number))
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 28)
    }

    // MARK: - The neck

    private var neck: some View {
        let light = question.light, isAsking = !model.isAnswered
        return QuizNeckView(neck: question.neck, frets: question.frets, metrics: .scale, dots: dots,
                            // Only the chord shows, and only its strings are to be filled in.
                            muted: isAsking && question.asksFor == .scale
                                ? Set(question.neck.strings).subtracting(light.strings) : [],
                            light: isAsking ? light : nil, onTap: { model.tap($0) },
                            answering: isAsking && isHunt
                                ? .init(aim: { light.contains($0) ? $0 : nil }, choose: { model.tap($0) }) : nil)
    }

    private var dots: [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        let chord = Set(question.chord), target = Set(question.target)
        let shows = model.isAnswered || question.asksFor != .scale ? question.notes : question.chord
        for spot in shows { dots[spot] = dot(spot) }
        for spot in target {
            if model.found.contains(spot) {
                dots[spot] = dot(spot, .answer, "found")
            } else if model.isAnswered {
                dots[spot] = dot(spot, .another, "not found")
            }
        }
        // To name it, or once the rest of the scale is around it, the chord is the three with a ring.
        if question.asksFor == .number || (question.asksFor == .scale && model.isAnswered) {
            for spot in chord {
                if model.isAnswered, question.asksFor == .number { dots[spot] = dot(spot, .answer) }
                dots[spot]?.ring = model.isAnswered ? .answer : .focus
                dots[spot]?.spoken += question.asksFor == .number ? ", ringed" : ", in the chord"
            }
        }
        for spot in model.strays {
            var stray = dot(spot, .pick, question.asksFor == .scale ? "not in the scale" : "not in the chord")
            stray.struck = true
            dots[spot] = stray
        }
        return dots
    }

    /// A fret, marked as *Labels* has it. The key's root is a square, in the root's colour until it's an answer.
    private func dot(_ spot: NeckSpot, _ style: QuizDotStyle? = nil, _ state: String? = nil) -> QuizNeckView.Dot {
        let isRoot = question.shape.degree(of: spot, on: question.neck)?.number == 1
        let labels = model.settings.scaleChordLabels
        let spoken = QuizCopy.spoken(spot, question, labels, isAnswered: model.isAnswered, preference: model.spelling)
        return .init(style: style ?? (isRoot ? .focus : .note), square: isRoot,
                     text: QuizCopy.text(spot, question, labels, isAnswered: model.isAnswered,
                                         preference: model.spelling),
                     spoken: state.map { "\(spoken), \($0)" } ?? spoken)
    }
}
