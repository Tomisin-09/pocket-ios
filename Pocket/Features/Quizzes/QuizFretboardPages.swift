import SwiftUI

/// Name the note (ADR 0378 D2): a dot on the neck, and which note it is. The answer shows the note, and a
/// note to count from where there is one (D4).
struct NameTheNotePage: View {
    let model: QuizRoundModel
    let question: NameTheNoteQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context

    private var spelling: NoteSpelling { QuizCopy.spelling(for: question.range, preference: model.spelling) }
    private var right: Bool { model.wasRight }

    var body: some View {
        QuizPage {
            QuizQuestionHeader(quiz: .nameTheNote, isBack: isBack, title: QuizCopy.nameTheNoteTitle)
            QuizNeckView(neck: question.neck, frets: QuizNeck.frets,
                         metrics: .init(rowHeight: 34, dotSize: 24, labelWidth: 16, openWidth: 24),
                         dots: dots, tinted: question.range.frets, numbersAtMarkers: true)
                .padding(.horizontal, 16)
                .padding(.top, 20)
        } bottom: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.headline(question, right: right), wasRight: right,
                               lines: [QuizLine(text: QuizCopy.whereLine(question)),
                                       QuizLine(text: QuizCopy.howLine(question, spelling: spelling),
                                                tone: .secondary)],
                               isLast: model.progress.isLast, hasYours: false,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context) })
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            }
            QuizChipGrid(columns: question.choices.count > 7 ? 6 : question.choices.count) {
                ForEach(question.choices, id: \.self) { pitchClass in
                    let chip = QuizCopy.noteChip(pitchClass, range: question.range)
                    QuizChip(top: chip.name, bottom: chip.flat,
                             mark: .of(pitchClass, answered: model.isAnswered, right: question.pitchClass,
                                       picked: model.pick),
                             spoken: QuizCopy.note(pitchClass, range: question.range)) {
                        model.choose(pitchClass)
                    }
                    .accessibilityIdentifier(UITestHooks.quizChip(pitchClass))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    private var dots: [NeckSpot: QuizNeckView.Dot] {
        guard model.isAnswered else {
            return [question.spot: .init(style: .focus, text: "?", spoken: "name this note")]
        }
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        if let landmark {
            let name = spelling.name(pitchClass: (question.neck.midi(landmark) ?? 0) % 12)
            dots[landmark] = .init(style: .landmark, text: name, spoken: "a note to count from, \(name)")
        }
        let name = spelling.name(pitchClass: question.pitchClass)
        dots[question.spot] = .init(style: .answer, text: name, spoken: name)
        return dots
    }

    /// The note the answer counts from, shown on the neck.
    private var landmark: NeckSpot? {
        switch question.landmark {
        case .openString: nil
        case .octave(let open): open
        case .nextStringOpen(let open): open
        case .counted(let from, _): from
        }
    }
}

/// Two notes (D2): the root a square, the strings not in play crossed out, seven frets. *Which interval?* is
/// answered from four; *Put* and *Move* by tapping the answer string. A wrong tap shows what it was.
struct TwoNotesPage: View {
    let model: QuizRoundModel
    let question: TwoNotesQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context

    var body: some View {
        QuizPage {
            QuizQuestionHeader(quiz: .twoNotes, isBack: isBack, title: QuizCopy.title(question),
                               sub: QuizCopy.twoNotesSub)
            QuizNeckView(neck: question.neck,
                         frets: question.firstFret...(question.firstFret + TwoNotesQuestion.fretsShown - 1),
                         metrics: .init(rowHeight: 44, dotSize: 30, openWidth: 40), dots: dots,
                         muted: Set(question.neck.strings).subtracting(question.liveStrings),
                         hot: question.ask != .whichInterval && !model.isAnswered ? question.answerString : nil,
                         onTap: { model.tap($0) })
                .padding(.horizontal, 16)
                .padding(.top, 20)
        } bottom: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.headline(question, right: model.wasRight),
                               wasRight: model.wasRight, lines: lines,
                               isLast: model.progress.isLast, hasYours: model.hasYours,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context) })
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
        question.crossesTheGBStep ? [QuizLine(text: QuizCopy.gbStepLine, tone: .accent)] : []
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
/// answer marks each note's part, the root a square, and rings the lowest, which decides it.
struct TriadsPage: View {
    let model: QuizRoundModel
    let question: TriadQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context

    private var firstFret: Int { TwoNotesQuestion.window(around: question.notes.map(\.fret)) }

    var body: some View {
        QuizPage {
            QuizQuestionHeader(quiz: .triads, isBack: isBack, title: QuizCopy.triadsTitle)
            QuizBigName(name: QuizCopy.chordName(root: question.root, minor: question.isMinor,
                                                 preference: model.spelling))
            QuizNeckView(neck: question.neck, frets: firstFret...(firstFret + TwoNotesQuestion.fretsShown - 1),
                         metrics: .init(rowHeight: 40, dotSize: 30, openWidth: 40), dots: dots,
                         muted: Set(question.neck.strings).subtracting(question.notes.map(\.string)),
                         onTap: { model.tap($0) })
                .padding(.horizontal, 16)
                .padding(.top, 16)
        } bottom: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.headline(question.inversion, right: model.wasRight),
                               wasRight: model.wasRight, isLast: model.progress.isLast, hasYours: false,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context) },
                               extra: {
                                   QuizToneTiles(tiles: tiles, caption: QuizCopy.lowToHigh,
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

    private var tiles: [QuizToneTiles.Tile] {
        zip(question.tones.indices, question.tones).map { index, tone in
            QuizToneTiles.Tile(id: index, note: noteName(tone), mark: QuizCopy.mark(tone),
                               spoken: QuizCopy.spoken(tone), isAnswer: index == 0)
        }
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
