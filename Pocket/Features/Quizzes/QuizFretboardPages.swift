import SwiftUI

/// Name the note (ADR 0378 D2): a dot on the neck, and which note it is. The neck shows the frets the options
/// ask (ADR 0404 D2). The answer shows the note and the way to it from a note the player knows, outlined on the
/// neck (ADR 0379 D2), which widens for one just past those frets.
struct NameTheNotePage: View {
    let model: QuizRoundModel
    let question: NameTheNoteQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context

    private var right: Bool { model.wasRight }
    private var options: NoteOptions { question.options }

    private var frets: ClosedRange<Int> {
        let shown = options.fretsShown(on: question.neck)
        return model.isAnswered ? question.route?.frets(widening: shown) ?? shown : shown
    }

    var body: some View {
        QuizPage(header: QuizQuestionHeader(quiz: .nameTheNote, isBack: isBack, title: QuizCopy.nameTheNoteTitle),
                 looks: model) {
            QuizLookedAtNeck(model: model, neck: .init(neck: question.neck, frets: frets,
                                                       metrics: .fitted(frets, rowHeight: 38), dots: dots))
                .quizPagePadding(top: 20)
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.headline(question, right: right, preference: model.spelling),
                               wasRight: right, lines: lines, isLast: model.progress.isLast, hasYours: false,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context, pageMoved: $0) })
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            }
            QuizChipGrid(columns: question.choices.count > 7 ? 6 : question.choices.count) {
                ForEach(question.choices, id: \.self) { pitchClass in
                    let chip = QuizCopy.noteChip(pitchClass, in: options, preference: model.spelling)
                    QuizChip(top: chip.name, bottom: chip.flat,
                             mark: .of(pitchClass, answered: model.isAnswered, right: question.pitchClass,
                                       picked: model.pick),
                             spoken: QuizCopy.note(pitchClass, in: options, preference: model.spelling)) {
                        model.choose(pitchClass)
                    }
                    .accessibilityIdentifier(UITestHooks.quizChip(pitchClass))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    private var lines: [QuizLine] {
        var lines = [QuizLine(text: QuizCopy.whereLine(question)),
                     QuizLine(text: QuizCopy.routeLine(to: question.spot, on: question.neck), tone: .secondary)]
        if model.lookedAgain { lines.append(QuizLine(text: QuizCopy.lookedAgain, tone: .secondary)) }
        if model.wasSlow { lines.append(QuizLine(text: QuizCopy.slowAnswer, tone: .secondary)) }
        return lines
    }

    private var dots: [NeckSpot: QuizNeckView.Dot] {
        guard model.isAnswered else {
            return [question.spot: .init(style: .focus, text: "?", spoken: "name this note")]
        }
        var dots = QuizNeckView.landmarks(question.route?.landmarks ?? [], on: question.neck)
        dots[question.spot] = .init(style: .answer,
                                    text: QuizCopy.shortNote(question.pitchClass, in: options,
                                                             preference: model.spelling),
                                    spoken: QuizCopy.note(question.pitchClass, in: options, preference: model.spelling))
        return dots
    }
}

/// Two notes (D2): the root a square, the strings not in play crossed out, seven frets. *Which interval?* is
/// answered from four; *Put* and *Move* by tapping the answer string. A wrong tap shows what it was.
struct TwoNotesPage: View {
    let model: QuizRoundModel
    let question: TwoNotesQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context

    private var frets: ClosedRange<Int> {
        question.firstFret...(question.firstFret + TwoNotesQuestion.fretsShown - 1)
    }

    /// *Put* and *Move*, until they're answered.
    private var waitsOnTheNeck: Bool { question.ask != .whichInterval && !model.isAnswered }

    var body: some View {
        QuizPage(header: QuizQuestionHeader(quiz: .twoNotes, isBack: isBack, title: QuizCopy.title(question),
                                            sub: QuizCopy.twoNotesSub), waitsOnTheNeck: waitsOnTheNeck,
                 looks: model) {
            QuizLookedAtNeck(model: model, neck: QuizNeckView(neck: question.neck, frets: frets,
                         metrics: .init(rowHeight: QuizNeckView.Metrics.tallestRow, dotSize: 30, openWidth: 40),
                         dots: dots, muted: Set(question.neck.strings).subtracting(question.liveStrings),
                         light: waitsOnTheNeck
                             ? QuizNeckLight(strings: [question.answerString], frets: Set(frets)) : nil,
                         onTap: { model.tap($0) },
                         answering: waitsOnTheNeck
                             ? .init(aim: question.meant(by:), choose: { model.tap($0) }) : nil))
                .quizPagePadding(top: 20)
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.headline(question, right: model.wasRight),
                               wasRight: model.wasRight, lines: lines,
                               isLast: model.progress.isLast, hasYours: model.hasYours,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context, pageMoved: $0) })
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            }
            if question.ask == .whichInterval {
                QuizChipGrid(columns: 2) {
                    ForEach(question.choices, id: \.self) { interval in
                        QuizChip(top: QuizCopy.capitalised(QuizCopy.interval(interval)), height: 56,
                                 mark: .of(interval, answered: model.isAnswered, right: question.interval,
                                           picked: model.pick)) {
                            model.choose(interval)
                        }
                        .accessibilityIdentifier(UITestHooks.quizChip(interval))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            } else if !model.isAnswered {
                QuizHint(text: QuizCopy.hint(question))
            }
        }
    }

    /// Why the shape moves a fret, where it crosses the G and B (D4).
    private var lines: [QuizLine] {
        (question.crossesTheGBStep ? [QuizLine(text: QuizCopy.gbStepLine(question), tone: .accent)] : [])
            + (model.lookedAgain ? [QuizLine(text: QuizCopy.lookedAgain, tone: .secondary)] : [])
    }

    private var dots: [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        if !model.isAnswered {
            if let shown = question.shown {
                let spoken = question.ask == .move ? "its \(QuizCopy.interval(question.from ?? 0))" : "the other note"
                dots[shown] = .init(style: .note, spoken: spoken)
            }
        } else {
            if let start = question.start, let from = question.from {
                dots[start] = .init(style: .pick, text: QuizCopy.degree(from),
                                    spoken: "its \(QuizCopy.interval(from)), where it started")
            }
            if let tapped = model.tapped, !model.wasRight {
                dots[tapped] = .init(style: .pick, text: QuizCopy.degree(question.interval(of: tapped) ?? 0),
                                     struck: true, spoken: "yours")
            }
            let interval = question.interval
            let spoken = interval == 0 ? "the same note" : "its \(QuizCopy.interval(interval))"
            dots[question.target] = .init(style: .answer, text: QuizCopy.degree(interval), spoken: spoken)
        }
        dots[question.root] = .init(style: .focus, square: true, text: "R", spoken: "the root")
        return dots
    }
}

/// Triads (D2): three notes on three strings, the chord's name above them, and which inversion it is. The
/// answer marks each note's part, the root a square, and rings the lowest, which decides it. The other way round
/// it's `FindTheTriadPage`.
struct TriadsPage: View {
    let model: QuizRoundModel
    let question: TriadQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context

    private var firstFret: Int { TwoNotesQuestion.window(around: question.notes.map(\.fret)) }

    var body: some View {
        QuizPage(header: QuizQuestionHeader(quiz: .triads, isBack: isBack, title: QuizCopy.triadsTitle,
                                            chord: QuizCopy.chordName(root: question.root, minor: question.isMinor,
                                                                      preference: model.spelling)),
                 looks: model) {
            QuizLookedAtNeck(model: model, neck: QuizNeckView(
                         neck: question.neck, frets: firstFret...(firstFret + TwoNotesQuestion.fretsShown - 1),
                         metrics: .init(rowHeight: 40, dotSize: 30, openWidth: 40), dots: dots,
                         muted: Set(question.neck.strings).subtracting(question.notes.map(\.string)),
                         onTap: { model.tap($0) }))
                .quizPagePadding(top: 16)
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.headline(question.inversion, right: model.wasRight),
                               wasRight: model.wasRight,
                               lines: model.lookedAgain
                                   ? [QuizLine(text: QuizCopy.lookedAgain, tone: .secondary)] : [],
                               isLast: model.progress.isLast, hasYours: false,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context, pageMoved: $0) },
                               extra: {
                                   QuizToneTiles(tiles: question.tiles(preference: model.spelling),
                                                 caption: QuizCopy.lowToHigh,
                                                 play: { model.hearTile($0) })
                               })
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
            QuizChipGrid(columns: 3) {
                ForEach(question.choices, id: \.self) { inversion in
                    let chip = QuizCopy.chip(inversion)
                    QuizChip(top: chip.top, bottom: chip.bottom, height: 56,
                             mark: .of(inversion, answered: model.isAnswered, right: question.inversion,
                                       picked: model.pickedInversion)) {
                        model.choose(inversion)
                    }
                    .accessibilityIdentifier(UITestHooks.quizChip(inversion.rawValue))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    private func noteName(_ tone: ChordTone) -> String {
        QuizCopy.note(of: tone, root: question.root, minor: question.isMinor, preference: model.spelling)
    }

    private var dots: [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        for (index, spot) in question.notes.enumerated() {
            let lowest = index == 0 ? ", lowest" : ""
            guard model.isAnswered, question.tones.indices.contains(index) else {
                dots[spot] = .init(style: .note, spoken: "a note of the chord\(lowest)")
                continue
            }
            let tone = question.tones[index]
            dots[spot] = .init(style: tone == .root ? .focus : .note, square: tone == .root,
                               text: QuizCopy.mark(tone), ring: index == 0 ? .answer : nil,
                               spoken: "\(noteName(tone)), \(QuizCopy.spoken(tone))\(lowest)")
        }
        return dots
    }
}
