import SwiftUI

/// Which scale? (ADR 0404 D6): a scale climbs over an organ holding its root as it's asked (ADR 0418 D4), and which it
/// is. The answer gives its degrees, and what sets a mode apart from major or natural minor; then each scale's chip
/// plays that scale on the same root. On a short window the play button stays, since the answer isn't under it, and the
/// degrees say the root, in place of the line about the chips.
struct WhichScalePage: View {
    let model: QuizRoundModel
    let question: WhichScaleQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context
    @Environment(\.quizIsShort) private var isShort

    var body: some View {
        QuizPage(header: QuizQuestionHeader(quiz: .whichScale, isBack: isBack, title: QuizCopy.whichScaleTitle)) {
            if isShort || !model.isAnswered {
                QuizPlayButton(caption: QuizCopy.overItsRoot, spoken: "Hear the scale") { model.hearIt() }
                    .quizPagePadding(top: 48, bottom: 16)
            }
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.headline(question.scale, right: model.wasRight),
                               wasRight: model.wasRight,
                               lines: [QuizLine(text: isShort
                                   ? QuizCopy.degreesLine(question, preference: model.spelling)
                                   : QuizCopy.degreesLine(question.scale))],
                               after: isShort ? []
                                   : [QuizLine(text: QuizCopy.tapAScale(question, preference: model.spelling),
                                               tone: .secondary)],
                               isLast: model.progress.isLast, hasYours: model.hasYours,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context, pageMoved: $0) })
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            }
            QuizChipGrid(columns: 2) {
                ForEach(question.choices, id: \.self) { scale in
                    QuizChip(top: scale.displayName, height: 52,
                             mark: .of(scale, answered: model.isAnswered, right: question.scale,
                                       picked: model.pickedScale), plays: model.isAnswered) {
                        model.choose(scale)
                    }
                    .accessibilityIdentifier(UITestHooks.quizScaleChip(scale.rawValue))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }
}

/// Make the mode (ADR 0404 D6): a scale's shape with its notes named, and the player taps the one that moves to make
/// a mode of it. The answer turns the names into degrees and moves that note, everywhere the shape has it.
struct MakeTheModePage: View {
    let model: QuizRoundModel
    let question: MakeTheModeQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context

    /// The shape's own frets, and with the answer those its note moves to.
    private var frets: ClosedRange<Int> {
        let shown = question.notes + (model.isAnswered ? question.places.map(question.moved) : [])
        return .spanning(shown.map(\.fret))
    }

    var body: some View {
        QuizPage(header: QuizQuestionHeader(quiz: .makeTheMode, isBack: isBack,
                                            title: QuizCopy.title(question, preference: model.spelling),
                                            sub: QuizCopy.sub(question, preference: model.spelling)),
                 waitsOnTheNeck: !model.isAnswered) {
            QuizNeckView(neck: question.neck, frets: frets, metrics: .scale, dots: dots,
                         onTap: { model.tap($0) },
                         answering: model.isAnswered ? nil : .init(aim: { question.answers($0) ? $0 : nil },
                                                                   choose: { model.tap($0) }))
                .quizPagePadding(top: 20)
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.headline(question, right: model.wasRight), wasRight: model.wasRight,
                               lines: [QuizLine(text: QuizCopy.changeLine(question, preference: model.spelling)),
                                       QuizLine(text: QuizCopy.hearsBoth(question, preference: model.spelling),
                                                tone: .secondary)],
                               isLast: model.progress.isLast, hasYours: false,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context, pageMoved: $0) })
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            } else {
                QuizHint(text: QuizCopy.anyPlaceWillDo)
            }
        }
    }

    private var dots: [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        for spot in question.notes {
            guard let degree = question.shape.degree(of: spot, on: question.neck) else { continue }
            let name = QuizCopy.noteName(degree, question, preference: model.spelling)
            let isRoot = degree.number == 1
            dots[spot] = .init(style: isRoot ? .focus : .note, square: isRoot,
                               text: model.isAnswered ? degree.mark : name,
                               spoken: isRoot ? "\(name), the root" : name)
        }
        guard model.isAnswered else { return dots }
        let change = question.change
        let from = QuizCopy.noteName(change.from, question, preference: model.spelling)
        let to = QuizCopy.noteName(change.to, question, preference: model.spelling)
        if let tapped = model.tapped, !model.wasRight, var mine = dots[tapped] {
            mine.style = .pick
            mine.struck = true
            mine.spoken = "\(mine.spoken), yours"
            dots[tapped] = mine
        }
        for place in question.places {
            dots[place] = .init(style: .left, text: change.from.mark, spoken: "\(from), where it was")
            dots[question.moved(place)] = .init(style: .answer, text: change.to.mark, spoken: "\(to), where it goes")
        }
        return dots
    }
}

/// Finish the scale (ADR 0404 D6): a scale's shape with three notes missing, and the player taps where they go. Any
/// fret plays its note, so the shape can be listened to; one that isn't in the scale is struck.
struct FinishTheScalePage: View {
    let model: QuizRoundModel
    let question: FinishTheScaleQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context

    var body: some View {
        QuizPage(header: QuizQuestionHeader(quiz: .finishTheScale, isBack: isBack, title: QuizCopy.finishTitle,
                                            sub: QuizCopy.sub(question, preference: model.spelling)),
                 waitsOnTheNeck: !model.isAnswered) {
            QuizNeckView(neck: question.neck, frets: .spanning(question.notes.map(\.fret)), metrics: .scale, dots: dots,
                         onTap: { model.tap($0) },
                         answering: model.isAnswered ? nil : .init(aim: { $0 }, choose: { model.tap($0) }))
                .quizPagePadding(top: 20)
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.finishHeadline(right: model.wasRight), wasRight: model.wasRight,
                               lines: [QuizLine(text: QuizCopy.degreesLine(question.scale))],
                               isLast: model.progress.isLast, hasYours: false,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context, pageMoved: $0) })
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            } else {
                QuizFoundRow(found: model.found.count, total: question.missing.count) { model.showTheRest() }
            }
        }
    }

    private var dots: [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        for spot in question.given {
            let isRoot = question.shape.degree(of: spot, on: question.neck)?.number == 1
            dots[spot] = .init(style: isRoot ? .focus : .note, square: isRoot, text: name(spot),
                               spoken: isRoot ? "\(name(spot)), the root" : name(spot))
        }
        for spot in question.missing {
            if model.found.contains(spot) {
                dots[spot] = .init(style: .answer, text: name(spot), spoken: "\(name(spot)), found")
            } else if model.isAnswered {
                dots[spot] = .init(style: .another, text: name(spot), spoken: "\(name(spot)), not found")
            }
        }
        for tap in model.strays { dots[tap] = .stray(name(tap), spoken: "not in the scale") }
        return dots
    }

    private func name(_ spot: NeckSpot) -> String { QuizCopy.noteName(spot, question, preference: model.spelling) }
}

private extension QuizNeckView.Metrics {
    /// A scale's shape: four or five frets, so its notes are far enough apart to tap.
    static let scale = QuizNeckView.Metrics(rowHeight: 46, dotSize: 30, openWidth: 44)
}

private extension ClosedRange<Int> {
    /// From the lowest of these to the highest.
    static func spanning(_ frets: [Int]) -> Self {
        (frets.min() ?? QuizNeck.frets.lowerBound)...(frets.max() ?? QuizNeck.frets.upperBound)
    }
}
