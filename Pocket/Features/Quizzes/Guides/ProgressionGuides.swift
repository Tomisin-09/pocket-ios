import SwiftUI

/// Numbers in a key's guide (ADR 0418): a key's six chords by their roots on the neck, and each to hear after the I.
struct NumbersGuide: View {
    let player: QuizGuidePlayer
    let instrument: Instrument
    let spelling: NoteSpelling
    @State private var key = 7
    @State private var numeral = Numeral.four

    var body: some View {
        let shown = GuideKey(key: key, instrument: instrument), question = shown.question(numeral)
        QuizSegments(options: NumberKeys.common.tonics.map { tonic in
                         let name = ProgressionKey(tonic: tonic).tonicName(preference: spelling)
                         return .init(value: tonic, text: name, spoken: "\(name) major")
                     },
                     selection: key, identifier: { UITestHooks.quizGuideChoice("key.\($0)") },
                     choose: { tonic in show(key: tonic, .one) })
        QuizGuideNeck(neck: shown.neck, dots: dots(shown))
        QuizGuideCaption(caption: QuizCopy.caption(question, preference: spelling))
        QuizGuideGrid(columns: 3) {
            ForEach(NumbersQuestion.keyChords, id: \.self) { each in
                let chord = QuizCopy.chord(each, in: question, preference: spelling), isChosen = each == numeral
                QuizGuideChoice(name: "number.\(QuizCopy.numeral(each))", isChosen: isChosen, height: 50,
                                spoken: "\(QuizCopy.numeral(each)), \(chord)") { show(key: key, each) } label: {
                    HStack(spacing: 8) {
                        QuizGuideNumeral(step: each.step)
                        QuizGuideWords(name: chord, isChosen: isChosen)
                    }
                }
            }
        }
    }

    private func show(key: Int, _ numeral: Numeral) {
        self.key = key
        self.numeral = numeral
        player.play(GuideKey(key: key, instrument: instrument).question(numeral).sound)
    }

    private func dots(_ shown: GuideKey) -> [NeckSpot: QuizNeckView.Dot] {
        Dictionary(uniqueKeysWithValues: NumbersQuestion.keyChords.map { each in
            let chord = QuizCopy.chord(each, in: shown.question(each), preference: spelling)
            return (shown.root(of: each), .init(style: .note, text: QuizCopy.numeral(each),
                                                ring: each == numeral ? .focus : nil,
                                                colour: QuizProgressionLines.colour(each.step),
                                                spoken: "\(QuizCopy.numeral(each)), \(chord)"))
        })
    }
}

/// Fill the gaps' guide (ADR 0418): the moves that come up in it, two chords at a time, and how each feels.
struct FillTheGapsGuide: View {
    let player: QuizGuidePlayer
    @State private var chosen: GuideMove?

    var body: some View {
        ForEach(GuideMove.groups, id: \.name) { group in
            QuizGuideLabel(text: group.name)
            QuizGuideGrid(columns: 2) {
                ForEach(group.moves, id: \.self) { move in choice(move) }
            }
        }
    }

    private func choice(_ move: GuideMove) -> some View {
        let from = QuizCopy.numeral(move.from), to = QuizCopy.numeral(move.to), isChosen = move == chosen
        return QuizGuideChoice(name: "move.\(from).\(to)", isChosen: isChosen, alignment: .leading, height: 54,
                               spoken: "\(from) to \(to). \(move.feels)") {
            chosen = move
            player.play(move.sound, steps: [0, GuitarPhrase.chordSeconds], last: 1.1)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 7) {
                    QuizGuideNumeral(step: move.from.step, isLit: isChosen && player.lit == 0)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(QuizGuideWords.lineColour(isChosen))
                    QuizGuideNumeral(step: move.to.step, isLit: isChosen && player.lit == 1)
                }
                Text(move.feels)
                    .font(.futura(.footnote))
                    .foregroundStyle(QuizGuideWords.lineColour(isChosen))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 2)
        }
    }
}

/// Which progression?'s guide (ADR 0418): all eight, by how many chords they have, since its four answers always have the
/// same number.
struct WhichProgressionGuide: View {
    let player: QuizGuidePlayer
    let spelling: NoteSpelling
    @State private var chosen: Int?

    var body: some View {
        QuizGuideLabel(text: QuizCopy.withThreeChords)
        rows(of: 3)
        QuizGuideLabel(text: QuizCopy.withFourChords)
        rows(of: 4)
    }

    private func rows(of count: Int) -> some View {
        let all = GuideProgression.all
        return ForEach(all.indices.filter { all[$0].steps.count == count }, id: \.self) { index in
            row(all[index], index)
        }
    }

    private func row(_ progression: GuideProgression, _ index: Int) -> some View {
        let isChosen = index == chosen, steps = progression.steps
        let chords = steps.map { progression.key.chordName(of: $0, preference: spelling) }.joined(separator: " ")
        return QuizGuideChoice(name: "progression.\(index)", isChosen: isChosen, alignment: .leading, height: 52,
                               spoken: ([steps.map(\.numeral).joined(separator: ", "), chords, progression.name]
                                   .compactMap { $0 }).joined(separator: ". ")) {
            chosen = index
            player.play(progression.sound,
                        steps: steps.indices.map { Double($0) * GuitarPhrase.chordSeconds }, last: 1.1)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) {
                        // Their own width: sharing the row out evenly cut ♭VII to "♭…".
                        numerals(steps, isChosen: isChosen).fixedSize()
                        names(chords, isChosen: isChosen).frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        numerals(steps, isChosen: isChosen)
                        names(chords, isChosen: isChosen)
                    }
                }
                if let name = progression.name { names(name, isChosen: isChosen) }
            }
            .padding(.vertical, 2)
        }
    }

    private func numerals(_ steps: [ProgressionStep], isChosen: Bool) -> some View {
        HStack(spacing: 7) {
            ForEach(steps.indices, id: \.self) { place in
                QuizGuideNumeral(step: steps[place], isLit: isChosen && player.lit == place)
            }
        }
    }

    private func names(_ text: String, isChosen: Bool) -> some View {
        Text(text)
            .font(.futura(.footnote))
            .foregroundStyle(QuizGuideWords.lineColour(isChosen))
            .multilineTextAlignment(.leading)
    }
}
