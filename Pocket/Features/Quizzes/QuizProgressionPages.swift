import SwiftUI

/// Fill the gaps (ADR 0378 D2): a progression plays with chords hidden, and the player fills them from the
/// chips, then checks. With none hidden it's listening only, and *Next* goes on; with all hidden the player
/// starts by finding home.
struct FillTheGapsPage: View {
    let model: QuizRoundModel
    let question: FillQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context

    private var allHidden: Bool { question.hidden.count == question.steps.count }

    private var title: String {
        guard question.isListening else { return QuizCopy.fillTitle }
        return QuizCopy.description(ofTemplate: question.template) ?? QuizCopy.listenTitle
    }

    var body: some View {
        QuizPage(header: QuizQuestionHeader(quiz: .fillTheGaps, isBack: isBack, title: title,
                                            sub: allHidden && !model.isAnswered ? QuizCopy.findHomeFirst
                                                : QuizCopy.inKey(question.key, preference: model.spelling))) {
            QuizPlayButton(caption: QuizCopy.chordsCaption(question.steps.count), spoken: "Hear the progression") {
                model.hearIt()
            }
            .quizPagePadding(top: 20, bottom: 18)
            QuizChordSlots(slots: slots, lit: model.lit)
                .quizPagePadding(top: 0, bottom: 14)
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.headline(question.steps, right: model.wasRight),
                               wasRight: model.wasRight,
                               lines: QuizProgressionLines.lines(question.steps, in: question.key,
                                                                 template: question.template,
                                                                 preference: model.spelling),
                               isLast: model.progress.isLast, hasYours: model.hasYours,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context, pageMoved: $0) })
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            } else if question.isListening {
                QuizWideButton(title: model.progress.isLast ? QuizCopy.seeTheRound : QuizCopy.next) {
                    model.next(in: context)
                }
                .accessibilityIdentifier(UITestHooks.quizNext)
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            } else {
                chips
            }
        }
    }

    private var chips: some View {
        let chips = question.chips.chips
        return VStack(spacing: 10) {
            QuizChipGrid(columns: chips.count == 6 ? 3 : min(4, chips.count)) {
                ForEach(chips, id: \.self) { chip in
                    QuizChip(top: chip.step.numeral, height: 52, colour: QuizProgressionLines.colour(chip.step),
                             spoken: QuizProgressionLines.spoken(chip.step)) {
                        model.fill(with: chip)
                    }
                    .accessibilityIdentifier(UITestHooks.quizFillChip(chip.step.numeral))
                }
            }
            QuizWideButton(title: QuizCopy.check, isEnabled: model.canCheck) { model.check() }
                .accessibilityIdentifier(UITestHooks.quizCheck)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 28)
    }

    private var slots: [QuizChordSlots.Slot] {
        question.steps.indices.map { place in
            let step = question.steps[place]
            let name = question.key.chordName(of: step, preference: model.spelling)
            guard question.hidden.contains(place), !model.isAnswered else {
                let fill = model.fills[place]
                let wrong = fill.flatMap { $0 == question.answer(at: place) ? nil : $0.step }
                let picked = wrong.map { pick in
                    "\(pick.numeral) · \(question.key.chordName(of: pick, preference: model.spelling))"
                }
                let spoken = "Chord \(place + 1): \(step.numeral), \(name)" + (picked.map { ", your pick \($0)" } ?? "")
                return .init(id: place, text: step.numeral, colour: QuizProgressionLines.colour(step), under: name,
                             picked: picked, spoken: spoken) { model.strum(place: place) }
            }
            let fill = model.fills[place]
            let colour = fill.map { QuizProgressionLines.colour($0.step) }
            return .init(id: place, text: fill?.step.numeral ?? "?", colour: colour,
                         isActive: model.activeGap == place,
                         spoken: "Chord \(place + 1): \(fill.map { $0.step.numeral } ?? "hidden")") {
                model.select(gap: place)
            }
        }
    }
}

/// Which progression? (D2): a progression plays, and which of four it is. Its chords show once it's
/// answered; before then each can be heard on its own.
struct WhichProgressionPage: View {
    let model: QuizRoundModel
    let question: WhichQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context

    var body: some View {
        QuizPage(header: QuizQuestionHeader(quiz: .whichProgression, isBack: isBack, title: QuizCopy.whichTitle)) {
            QuizPlayButton(caption: QuizCopy.chordsCaption(question.steps.count), spoken: "Hear the progression") {
                model.hearIt()
            }
            .quizPagePadding(top: 24, bottom: 18)
            QuizChordSlots(slots: slots, lit: model.lit)
                .quizPagePadding(top: 0, bottom: 14)
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.headline(question.steps, right: model.wasRight),
                               wasRight: model.wasRight,
                               lines: QuizProgressionLines.lines(question.steps, in: question.key,
                                                                 template: answerTemplate,
                                                                 preference: model.spelling),
                               isLast: model.progress.isLast, hasYours: model.hasYours,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context, pageMoved: $0) })
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            }
            QuizChipGrid(columns: 2) {
                ForEach(question.options.indices, id: \.self) { index in
                    option(index)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    private var answerTemplate: String? {
        question.templates.indices.contains(question.answer) ? question.templates[question.answer] : nil
    }

    private func option(_ index: Int) -> some View {
        let steps = question.options[index]
        let name = question.templates.indices.contains(index)
            ? QuizCopy.description(ofTemplate: question.templates[index]) : nil
        let mark = QuizChip.Mark.of(index, answered: model.isAnswered, right: question.answer, picked: model.pick)
        return Button { model.choose(index) } label: {
            QuizProgressionOption(steps: steps, name: name, mark: mark)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(([steps.map(\.numeral).joined(separator: ", ")] + [name].compactMap { $0 })
            .joined(separator: ", "))
        .accessibilityValue(mark == .answer ? "The answer" : (mark == .wrongPick ? "Your pick" : ""))
        .accessibilityIdentifier(UITestHooks.quizChip(index))
    }

    private var slots: [QuizChordSlots.Slot] {
        question.steps.indices.map { place in
            let step = question.steps[place]
            guard model.isAnswered else {
                return .init(id: place, text: "", spoken: "Chord \(place + 1): hear it") { model.strum(place: place) }
            }
            let name = question.key.chordName(of: step, preference: model.spelling)
            return .init(id: place, text: step.numeral, colour: QuizProgressionLines.colour(step), under: name,
                         spoken: "Chord \(place + 1): \(step.numeral), \(name)") { model.strum(place: place) }
        }
    }
}

/// One of Which progression?'s four: its chords as small coloured numerals, and its name where it has one.
private struct QuizProgressionOption: View {
    let steps: [ProgressionStep]
    let name: String?
    let mark: QuizChip.Mark

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.quizIsShort) private var isShort

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                ForEach(steps.indices, id: \.self) { place in
                    Text(steps[place].numeral)
                        .font(.custom("Futura-Bold", fixedSize: 13))
                        .lineLimit(1)
                        // Two flats among the four are wider than half a short window's answers, and on the smallest
                        // phone any four are.
                        .minimumScaleFactor(0.6)
                        .strikethrough(isPassedOver)
                        .foregroundStyle(isPassedOver ? PocketColor.textSecondary : PocketColor.chordInk)
                        .padding(.horizontal, isShort ? 3 : 5)
                        .frame(minWidth: isShort ? 26 : 30, minHeight: 26)
                        .background(RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(isPassedOver ? PocketColor.surfaceStandard
                                               : QuizProgressionLines.colour(steps[place])))
                }
            }
            if let name {
                Text(name)
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                    .strikethrough(isPassedOver)
                    .multilineTextAlignment(.center)
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                    .minimumScaleFactor(0.7)
            }
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, minHeight: 64)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(ground))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(mark == .answer ? PocketColor.confirmText : Color.clear, lineWidth: 2)
        }
        .contentShape(Rectangle())
    }

    /// The wrong one you picked: its chords lose their colours, and all of it has a line through it.
    private var isPassedOver: Bool { mark == .wrongPick }

    private var ground: Color {
        switch mark {
        case .answer: PocketColor.confirm.opacity(0.18)
        case .wrongPick: PocketColor.surfaceSubtle
        default: PocketColor.surfaceStandard
        }
    }
}

/// What both progression quizzes say and show: the chords by name in the key, the progression's own name
/// where it's a common one, and each chord's colour (ADR 0308 D7), its numeral beside it.
enum QuizProgressionLines {
    static func lines(_ steps: [ProgressionStep], in key: ProgressionKey, template: String?,
                      preference: NoteSpelling) -> [QuizLine] {
        let named = QuizCopy.description(ofTemplate: template).map { [QuizLine(text: $0, tone: .secondary)] } ?? []
        return [QuizLine(text: QuizCopy.chordsLine(steps, in: key, preference: preference))] + named
    }

    static func colour(_ step: ProgressionStep) -> Color { PocketColor.chord(degree: step.letterStep + 1) }

    static func spoken(_ step: ProgressionStep) -> String { step.numeral }
}
