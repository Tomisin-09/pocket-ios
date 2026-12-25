import SwiftUI

/// Which chord? (ADR 0379 D5): a chord plays as it's asked, and which kind it is. The answer shows its shape
/// and its tones, each tone playing the chord and then itself, and each kind's chip plays that kind on the same
/// root. The shapes are the guitar's for everyone, as the chord-tone puzzles' are.
struct WhichChordPage: View {
    let model: QuizRoundModel
    let question: WhichChordQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context
    @Environment(\.quizIsShort) private var isShort

    var body: some View {
        QuizPage(header: QuizQuestionHeader(quiz: .whichChord, isBack: isBack, title: QuizCopy.whichChordTitle)) {
            if model.isAnswered {
                QuizNeckView(neck: .guitar,
                             frets: question.firstFret...(question.firstFret + TwoNotesQuestion.fretsShown - 1),
                             metrics: .init(rowHeight: 30, dotSize: 26, labelWidth: 16, openWidth: 40),
                             dots: dots, muted: Set(question.frets.indices.filter { question.frets[$0] == nil }),
                             onTap: { model.tap($0) })
                    .quizPagePadding(top: 14)
            } else {
                QuizPlayButton(caption: QuizCopy.playCaption(question.plays), spoken: "Hear the chord") {
                    model.hearIt()
                }
                .quizPagePadding(top: 72, bottom: 24)
            }
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.headline(question.quality, right: model.wasRight),
                               wasRight: model.wasRight,
                               lines: lines,
                               after: isShort ? []
                                   : [QuizLine(text: QuizCopy.tapAKind(question, preference: model.spelling),
                                               tone: .secondary)],
                               isLast: model.progress.isLast, hasYours: model.hasYours,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context, pageMoved: $0) },
                               extra: { QuizToneTiles(tiles: tiles, play: { model.hearTile($0) }) })
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
            QuizChipGrid(columns: question.choices.count == 3 || question.choices.count > 4 ? 3 : 2) {
                ForEach(question.choices, id: \.self) { kind in
                    let chip = QuizCopy.kindChip(kind)
                    QuizChip(top: chip.name, bottom: chip.tones, height: 56,
                             mark: .of(kind, answered: model.isAnswered, right: question.quality,
                                       picked: model.pickedKind),
                             spoken: QuizCopy.capitalised(QuizCopy.kindWord(kind)), plays: model.isAnswered) {
                        model.choose(kind)
                    }
                    .accessibilityIdentifier(UITestHooks.quizKindChip(kind.rawValue))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    /// The chord's tones, and what a suspended one's 2nd or 4th does. On a short window the tiles alone say its tones,
    /// and nothing says to tap a kind: they can be below the card there, and each has its play mark.
    private var lines: [QuizLine] {
        [isShort ? nil : QuizCopy.chordLine(question, preference: model.spelling),
         QuizCopy.suspendedLine(root: question.root, quality: question.quality, preference: model.spelling)]
            .compactMap { $0 }.map { QuizLine(text: $0) }
    }

    private var tiles: [QuizToneTiles.Tile] {
        let names = QuizCopy.toneNames(question, preference: model.spelling)
        return question.tones.enumerated().map { index, tone in
            QuizToneTiles.Tile(id: index, note: names[index], mark: QuizCopy.mark(tone),
                               spoken: QuizCopy.spoken(tone), isFaded: !question.tonesInShape.contains(tone))
        }
    }

    private var dots: [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        for string in question.frets.indices {
            guard let fret = question.frets[string], let tone = question.tone(onString: string) else { continue }
            let isRoot = tone == .root
            dots[NeckSpot(string: string, fret: fret)] = .init(style: isRoot ? .focus : .note, square: isRoot,
                                                               text: QuizCopy.mark(tone),
                                                               spoken: QuizCopy.spoken(tone))
        }
        return dots
    }
}

/// Numbers in a key (ADR 0379 D6): a major key and a number, and its chord; or a chord, and its number. The
/// answer shows the key's six chords, each played when tapped, and the chips play theirs: the key's I, then
/// the chord.
struct NumbersPage: View {
    let model: QuizRoundModel
    let question: NumbersQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context

    private var asksForChord: Bool { question.asksFor == .chord }

    var body: some View {
        QuizPage(header: QuizQuestionHeader(quiz: .numbersInAKey, isBack: isBack,
                                            title: QuizCopy.numbersTitle(question),
                                            sub: QuizCopy.inKey(question.progressionKey, preference: model.spelling))) {
            shown
                .quizPagePadding(top: 36, bottom: 24)
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.headline(question, right: model.wasRight,
                                                           preference: model.spelling),
                               wasRight: model.wasRight,
                               lines: [QuizLine(text: QuizCopy.numbersLine(question, preference: model.spelling))],
                               after: [QuizLine(text: QuizCopy.majorAndMinorNumbers, tone: .secondary)],
                               isLast: model.progress.isLast, hasYours: model.hasYours,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context, pageMoved: $0) },
                               extra: {
                                   let caption = QuizCopy.keyChordsCaption(question, preference: model.spelling)
                                   QuizToneTiles(tiles: keyChords, caption: caption,
                                                 play: { model.hearTile($0) }, hint: "Plays the chord")
                               })
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
            QuizChipGrid(columns: question.choices.count == 4 ? 4 : 3) {
                ForEach(question.choices, id: \.self) { numeral in chip(numeral) }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    /// What's shown: the number on its colour, or the chord.
    private var shown: some View {
        let text = asksForChord ? QuizCopy.numeral(question.numeral)
            : QuizCopy.chord(question.numeral, in: question, preference: model.spelling)
        return Text(text)
            .font(.futura(.largeTitle, weight: .bold))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(asksForChord ? PocketColor.chordInk : PocketColor.textPrimary)
            .padding(.horizontal, 20)
            .frame(minWidth: 112, minHeight: 92)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(asksForChord ? QuizProgressionLines.colour(question.numeral.step) : PocketColor.surfaceStandard))
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier(UITestHooks.quizNumbersShown)
    }

    private func chip(_ numeral: Numeral) -> some View {
        let chord = QuizCopy.chord(numeral, in: question, preference: model.spelling)
        let number = QuizCopy.numeral(numeral)
        return QuizChip(top: asksForChord ? chord : number, height: 54,
                        mark: .of(numeral, answered: model.isAnswered, right: question.numeral,
                                  picked: model.pickedNumeral),
                        colour: asksForChord ? nil : QuizProgressionLines.colour(numeral.step),
                        spoken: asksForChord ? chord : number, plays: model.isAnswered) {
            model.choose(numeral)
        }
        .accessibilityIdentifier(UITestHooks.quizNumberChip(number))
    }

    private var keyChords: [QuizToneTiles.Tile] {
        NumbersQuestion.keyChords.enumerated().map { index, numeral in
            QuizToneTiles.Tile(id: index, note: QuizCopy.chord(numeral, in: question, preference: model.spelling),
                               mark: QuizCopy.numeral(numeral),
                               spoken: QuizCopy.keyChordSpoken(numeral, in: question, preference: model.spelling),
                               isAnswer: numeral == question.numeral)
        }
    }
}
