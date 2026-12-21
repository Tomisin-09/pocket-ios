import SwiftData
import SwiftUI

/// Find the note (ADR 0379 D4): a note's name, and the player taps where it is. On one string the string is
/// lit and a tap on it answers; the answer shows the place, the way to it, and every other place the note is,
/// ringed. Every place: each place found lights green and any other fret tapped is struck; the last place
/// found answers, and *Show the rest* gives up.
struct FindTheNotePage: View {
    let model: QuizRoundModel
    let question: FindTheNoteQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context

    private var name: String {
        QuizCopy.shortNote(question.pitchClass, in: question.options, preference: model.spelling)
    }

    var body: some View {
        QuizPage {
            QuizQuestionHeader(quiz: .findTheNote, isBack: isBack,
                               title: QuizCopy.findTitle(question, preference: model.spelling),
                               sub: QuizCopy.findSub(question))
            QuizNeckView(neck: question.neck, frets: QuizNeck.frets, metrics: .round, dots: dots,
                         hot: model.isAnswered ? nil : question.spot?.string,
                         tinted: question.options.area(on: question.neck), numbersAtMarkers: true,
                         onTap: { model.tap($0) })
                .padding(.horizontal, 16)
                .padding(.top, 20)
        } bottom: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.findHeadline(question, right: model.wasRight,
                                                               preference: model.spelling),
                               wasRight: model.wasRight, lines: lines, isLast: model.progress.isLast,
                               hasYours: model.hasYours, hearIt: { model.hearIt() },
                               hearYours: { model.hearYours() }, next: { model.next(in: context) })
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            } else if question.isEveryPlace {
                foundSoFar
            } else {
                QuizHint(text: QuizCopy.findHint(question))
            }
        }
    }

    /// Every place, while it's looked for: how many are found, and *Show the rest*.
    private var foundSoFar: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { foundCount; showTheRest }
            VStack(alignment: .leading, spacing: 10) { foundCount; showTheRest }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 28)
    }

    private var foundCount: some View {
        Text(QuizCopy.found(model.found.count, of: question.places.count))
            .font(.futura(.callout))
            .foregroundStyle(PocketColor.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityIdentifier(UITestHooks.quizFound)
    }

    private var showTheRest: some View {
        Button { model.showTheRest() } label: {
            Text(QuizCopy.showTheRest)
                .font(.futura(.callout))
                .foregroundStyle(PocketColor.textPrimary)
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(PocketColor.surfaceStandard))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .fixedSize()
        .accessibilityIdentifier(UITestHooks.quizShowTheRest)
    }

    private var lines: [QuizLine] {
        let neck = question.neck
        guard let answer = model.findAnswer(question), !question.isEveryPlace else {
            return [QuizLine(text: QuizCopy.placesLine(question.places, on: neck)),
                    QuizLine(text: QuizCopy.octaveLine(on: neck), tone: .secondary)]
        }
        return [QuizLine(text: QuizCopy.whereLine(answer, on: neck)),
                QuizLine(text: QuizCopy.routeLine(to: answer, on: neck), tone: .secondary),
                QuizLine(text: QuizCopy.everyOther(question, preference: model.spelling), tone: .secondary)]
    }

    private var dots: [NeckSpot: QuizNeckView.Dot] {
        question.isEveryPlace ? everyPlaceDots : oneStringDots
    }

    private var oneStringDots: [NeckSpot: QuizNeckView.Dot] {
        guard let answer = model.findAnswer(question) else { return [:] }
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        for place in question.everywhere {
            dots[place] = .init(style: .another, text: name, spoken: "\(name), another place")
        }
        dots.merge(QuizNeckView.landmarks(NeckRoute(to: answer, on: question.neck)?.landmarks ?? [],
                                          on: question.neck)) { $1 }
        if let tapped = model.tapped, tapped != answer { dots[tapped] = stray(tapped, spoken: "yours") }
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
        for tap in model.strays { dots[tap] = stray(tap, spoken: "not \(name)") }
        return dots
    }

    /// A fret tapped that wasn't the note: grey, struck, named by its sharp.
    private func stray(_ spot: NeckSpot, spoken: String) -> QuizNeckView.Dot {
        let tapped = NoteSpelling.sharps.name(pitchClass: (question.neck.midi(spot) ?? 0) % 12)
        return .init(style: .pick, text: tapped, struck: true, spoken: spoken)
    }
}
