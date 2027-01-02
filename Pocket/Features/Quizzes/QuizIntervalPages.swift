import SwiftUI

/// Hear the gap (ADR 0378 D2): two notes play, and which interval they are. The answer shows how far apart
/// they are, and the shape from a root on the A string, on the player's own neck (D12): small in the answer's card,
/// or, on a short window, where the play button was. Each interval's chip then plays it from the same first note, to
/// compare by ear (ADR 0417 D4).
struct HearTheGapPage: View {
    let model: QuizRoundModel
    let question: GapQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context
    @Environment(\.quizIsShort) private var isShort

    private var neck: QuizNeck { .of(model.instrument) }
    private var fewChoices: Bool { question.choices.count <= 4 }

    var body: some View {
        QuizPage(header: QuizQuestionHeader(quiz: .hearTheGap, isBack: isBack, title: QuizCopy.gapTitle,
                                            sub: isShort && model.isAnswered ? QuizCopy.shapeCaption : nil)) {
            if isShort && model.isAnswered {
                QuizNeckView(neck: neck, frets: QuizNeck.frets, metrics: .fitted(QuizNeck.frets), dots: shape)
                    .quizPagePadding(top: 20)
            } else if !model.isAnswered {
                QuizPlayButton(caption: QuizCopy.playCaption(question.direction), spoken: "Hear the interval") {
                    model.hearIt()
                }
                .quizPagePadding(top: 48, bottom: 16)
            }
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.gapHeadline(question.interval, right: model.wasRight),
                               wasRight: model.wasRight,
                               lines: [QuizLine(text: QuizCopy.fretsApart(question.interval))],
                               after: [QuizLine(text: QuizCopy.shapeLine(question, on: neck), tone: .secondary)],
                               isLast: model.progress.isLast, hasYours: model.hasYours,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context, pageMoved: $0) }, extra: { if !isShort { smallShape } })
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
            QuizChipGrid(columns: fewChoices ? 2 : 3) {
                ForEach(question.choices, id: \.self) { interval in
                    QuizChip(top: QuizCopy.capitalised(QuizCopy.interval(interval)), height: fewChoices ? 56 : 44,
                             mark: .of(interval, answered: model.isAnswered, right: question.interval,
                                       picked: model.pick), plays: model.isAnswered) {
                        model.choose(interval)
                    }
                    .accessibilityIdentifier(UITestHooks.quizChip(interval))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    private var smallShape: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(QuizCopy.shapeCaption)
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
            QuizNeckView(neck: neck, frets: QuizNeck.frets, metrics: .mini, dots: shape)
        }
        .padding(.top, 4)
    }

    /// The answer's shape: the root, and the interval along its string and on the next one up.
    private var shape: [NeckSpot: QuizNeckView.Dot] {
        let drawn = question.shape(on: neck)
        let mark = QuizCopy.degree(question.interval)
        let name = QuizCopy.interval(question.interval)
        var dots: [NeckSpot: QuizNeckView.Dot] = [
            drawn.nextString: .init(style: .answer, text: mark, spoken: "its \(name), on the next string")
        ]
        if let same = drawn.sameString {
            dots[same] = .init(style: .answer, text: mark, spoken: "its \(name), on the same string")
        }
        dots[drawn.root] = .init(style: .focus, square: true, text: "R", spoken: "the root")
        return dots
    }
}

/// Chord tones and Chord tones by ear (D2): a chord's shape with one note ringed, its name above it, and
/// which tone of the chord the ringed note is. By ear, the chord plays and then the note, and the neck
/// shows with the answer. The shapes are the guitar's for everyone (D12).
struct ChordTonesPage: View {
    let model: QuizRoundModel
    let question: ChordToneQuestion
    let byEar: Bool
    let isBack: Bool

    @Environment(\.modelContext) private var context

    private var minor: Bool { ProgressionStep(0, question.quality).isMinorFamily }

    var body: some View {
        QuizPage(header: QuizQuestionHeader(quiz: byEar ? .chordTonesByEar : .chordTones, isBack: isBack,
                                            title: QuizCopy.chordTonesTitle,
                                            chord: QuizCopy.chordName(root: question.root, quality: question.quality,
                                                                      preference: model.spelling)),
                 looks: model) {
            if byEar && !model.isAnswered {
                QuizPlayButton(caption: QuizCopy.byEarCaption, spoken: "Hear the chord, then one of its notes") {
                    model.hearIt()
                }
                .quizPagePadding(top: 28, bottom: 8)
            } else {
                QuizLookedAtNeck(model: model, neck: QuizNeckView(neck: .guitar,
                             frets: question.firstFret...(question.firstFret + TwoNotesQuestion.fretsShown - 1),
                             metrics: .init(rowHeight: 32, dotSize: 26, labelWidth: 16, openWidth: 40),
                             dots: dots, muted: muted, onTap: { model.tap($0) }))
                    .quizPagePadding(top: 16)
            }
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.headline(question.tone, right: model.wasRight),
                               wasRight: model.wasRight, lines: lines, isLast: model.progress.isLast, hasYours: false,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context, pageMoved: $0) },
                               extra: { QuizToneTiles(tiles: tiles, play: { model.hearTile($0) }) })
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
            QuizChipGrid(columns: question.choices.count) {
                ForEach(question.choices, id: \.self) { tone in
                    QuizChip(top: QuizCopy.chip(tone),
                             mark: .of(tone, answered: model.isAnswered, right: question.tone,
                                       picked: model.pickedTone),
                             spoken: QuizCopy.capitalised(QuizCopy.spoken(tone))) {
                        model.choose(tone)
                    }
                    .accessibilityIdentifier(UITestHooks.quizChip(tone.semitones))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 28)
        }
    }

    /// What a suspended chord's 2nd or 4th does, and that it comes back after another look.
    private var lines: [QuizLine] {
        let suspended = QuizCopy.suspendedLine(root: question.root, quality: question.quality,
                                               preference: model.spelling).map { [QuizLine(text: $0)] } ?? []
        return suspended + (model.lookedAgain ? [QuizLine(text: QuizCopy.lookedAgain, tone: .secondary)] : [])
    }

    private var muted: Set<Int> {
        Set(question.frets.indices.filter { question.frets[$0] == nil })
    }

    private func tone(on string: Int) -> ChordTone? {
        guard question.frets.indices.contains(string), let fret = question.frets[string],
              let midi = QuizNeck.guitar.midi(NeckSpot(string: string, fret: fret)) else { return nil }
        return ChordTone(semitonesAboveRoot: midi - question.root)
    }

    private var tiles: [QuizToneTiles.Tile] {
        question.choices.enumerated().map { index, tone in
            QuizToneTiles.Tile(id: index,
                               note: QuizCopy.note(of: tone, root: question.root, minor: minor,
                                                   preference: model.spelling),
                               mark: QuizCopy.mark(tone), spoken: QuizCopy.spoken(tone),
                               isAnswer: tone == question.tone, isFaded: !question.tonesInShape.contains(tone))
        }
    }

    private var dots: [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        for string in question.frets.indices {
            guard let fret = question.frets[string], let tone = tone(on: string) else { continue }
            let spot = NeckSpot(string: string, fret: fret)
            let ringed = string == question.ringed
            let isRoot = tone == .root
            switch (model.isAnswered, ringed) {
            case (false, true):
                dots[spot] = .init(style: .focus, text: "?", ring: .focus, spoken: "ringed")
            case (false, false):
                dots[spot] = .init(style: .note, spoken: "a note of the chord")
            case (true, true):
                dots[spot] = .init(style: .answer, square: isRoot, text: QuizCopy.mark(tone), ring: .answer,
                                   spoken: "ringed, \(QuizCopy.spoken(tone))")
            case (true, false):
                dots[spot] = .init(style: isRoot ? .focus : .note, square: isRoot, text: QuizCopy.mark(tone),
                                   spoken: QuizCopy.spoken(tone))
            }
        }
        return dots
    }
}
