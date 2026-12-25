import SwiftUI

/// Find the note (ADR 0379 D4): a note's name, and the player taps where it is. The neck shows the frets set, and
/// lights where the answer can be (ADR 0404 D2). On one string the answer shows the place, the way to it, and every
/// other place the neck shows the note, ringed. Every place: each place found lights green and any other fret
/// tapped is struck; the last place found answers, and *Show the rest* gives up.
struct FindTheNotePage: View {
    let model: QuizRoundModel
    let question: FindTheNoteQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context

    private var name: String {
        QuizCopy.shortNote(question.pitchClass, in: question.options, preference: model.spelling)
    }

    private var route: NeckRoute? { model.findAnswer(question).flatMap { NeckRoute(to: $0, on: question.neck) } }

    /// The frets set, and with the answer those its way starts from, where they're near.
    private var frets: ClosedRange<Int> {
        let shown = question.options.fretsShown(on: question.neck)
        return route?.frets(widening: shown) ?? shown
    }

    var body: some View {
        QuizPage(header: QuizQuestionHeader(quiz: .findTheNote, isBack: isBack,
                                            title: QuizCopy.findTitle(question, preference: model.spelling),
                                            sub: QuizCopy.findSub(question)), waitsOnTheNeck: !model.isAnswered) {
            QuizNeckView(neck: question.neck, frets: frets, metrics: .fitted(frets), dots: dots,
                         light: model.isAnswered ? nil : question.light, onTap: { model.tap($0) },
                         answering: model.isAnswered ? nil : .init(aim: aim, choose: { model.tap($0) }))
                .quizPagePadding(top: 20)
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.findHeadline(question, right: model.wasRight,
                                                               preference: model.spelling),
                               wasRight: model.wasRight, lines: lines, isLast: model.progress.isLast,
                               hasYours: model.hasYours, hearIt: { model.hearIt() },
                               hearYours: { model.hearYours() }, next: { model.next(in: context) })
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            } else if question.isEveryPlace {
                QuizFoundRow(found: model.found.count, total: question.places.count) { model.showTheRest() }
            } else {
                QuizHint(text: QuizCopy.findHint(question))
            }
        }
    }

    /// On one string a finger anywhere on the neck means that fret of it. A fret that isn't one of those asked
    /// answers nothing: a tap there plays it.
    private func aim(_ touched: NeckSpot) -> NeckSpot? {
        let meant = question.spot.map { NeckSpot(string: $0.string, fret: touched.fret) } ?? touched
        return question.answers(meant) ? meant : nil
    }

    private var lines: [QuizLine] {
        let neck = question.neck
        guard let answer = model.findAnswer(question), !question.isEveryPlace else {
            return [QuizLine(text: QuizCopy.placesLine(question.places, on: neck)),
                    QuizLine(text: QuizCopy.octaveLine(on: neck), tone: .secondary)]
        }
        let others = QuizCopy.others(question.others(than: answer, within: frets).count, question,
                                     onEveryFret: frets == QuizNeck.frets, preference: model.spelling)
        return [QuizLine(text: QuizCopy.whereLine(answer, on: neck)),
                QuizLine(text: QuizCopy.routeLine(to: answer, on: neck), tone: .secondary)]
            + (others.map { [QuizLine(text: $0, tone: .secondary)] } ?? [])
    }

    private var dots: [NeckSpot: QuizNeckView.Dot] {
        question.isEveryPlace ? everyPlaceDots : oneStringDots
    }

    private var oneStringDots: [NeckSpot: QuizNeckView.Dot] {
        guard let answer = model.findAnswer(question) else { return [:] }
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        for place in question.others(than: answer, within: frets) {
            dots[place] = .init(style: .another, text: name, spoken: "\(name), another place")
        }
        dots.merge(QuizNeckView.landmarks(route?.landmarks ?? [], on: question.neck)) { $1 }
        if let tapped = model.tapped, tapped != answer {
            dots[tapped] = .stray(tapped, on: question.neck, spoken: "yours")
        }
        dots[answer] = .init(style: .answer, text: name, spoken: name)
        return dots
    }

    private var everyPlaceDots: [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        for place in question.places {
            if model.found.contains(place) {
                dots[place] = .init(style: .answer, text: name, spoken: "\(name), found")
            } else if model.isAnswered {
                dots[place] = .init(style: .another, text: name, spoken: "\(name), not found")
            }
        }
        for tap in model.strays { dots[tap] = .stray(tap, on: question.neck, spoken: "not \(name)") }
        return dots
    }
}

extension QuizNeckView.Dot {
    /// A fret tapped that wasn't the note: grey, struck, named by its sharp.
    static func stray(_ spot: NeckSpot, on neck: QuizNeck, spoken: String) -> Self {
        let tapped = NoteSpelling.sharps.name(pitchClass: (neck.midi(spot) ?? 0) % 12)
        return .init(style: .pick, text: tapped, struck: true, spoken: spoken)
    }
}
