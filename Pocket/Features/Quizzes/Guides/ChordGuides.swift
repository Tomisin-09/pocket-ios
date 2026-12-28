import SwiftUI

/// Hear the gap's guide (ADR 0418): all twelve intervals from one note, up, down or together, then the ones that are
/// easy to take for one another.
struct HearTheGapGuide: View {
    let player: QuizGuidePlayer
    @State private var direction = GapQuestion.Direction.ascending
    @State private var chosen: Int?

    private static let ways: [(direction: GapQuestion.Direction, plays: GapPlays)] = [
        (.ascending, .ascending), (.descending, .descending), (.together, .together)
    ]

    var body: some View {
        QuizSegments(options: Self.ways.map { way in
                         let words = QuizCopy.segment(way.plays)
                         return .init(value: way.direction, text: words.text, spoken: words.spoken)
                     },
                     selection: direction, identifier: { UITestHooks.quizGuideChoice($0.rawValue) },
                     choose: { way in
                         direction = way
                         if let chosen { player.play(QuizGuideShapes.gap(chosen, way)) }
                     })
        QuizGuideGrid(columns: 3) {
            ForEach(Array(IntervalSet.range), id: \.self) { interval in
                let isChosen = interval == chosen
                QuizGuideChoice(name: "\(interval)", isChosen: isChosen,
                                spoken: "\(name(interval)), \(QuizCopy.frets(interval))") { hear(interval) } label: {
                    QuizGuideWords(name: name(interval), line: QuizCopy.frets(interval), isChosen: isChosen)
                }
            }
        }
        QuizGuideHeading(text: QuizCopy.easyToMixUp)
        ForEach(QuizGuideShapes.closeGaps, id: \.self) { pair in
            QuizGuidePair(pair: pair, name: name, hear: hear)
        }
    }

    private func name(_ interval: Int) -> String { QuizCopy.capitalised(QuizCopy.interval(interval)) }

    private func hear(_ interval: Int) {
        chosen = interval
        player.play(QuizGuideShapes.gap(interval, direction))
    }
}

/// The seven kinds of chord to pick from, over a chord and its notes.
private struct ChordKindGrid: View {
    let chosen: ChordGrip.Quality
    let choose: (ChordGrip.Quality) -> Void

    var body: some View {
        QuizGuideGrid(columns: 4) {
            ForEach(ChordKinds.asked, id: \.self) { kind in
                QuizGuideChoice(name: "kind.\(kind.rawValue)", isChosen: kind == chosen,
                                spoken: QuizCopy.capitalised(QuizCopy.kindWord(kind))) { choose(kind) } label: {
                    QuizGuideWords(name: QuizCopy.kindChip(kind).name, isChosen: kind == chosen)
                }
            }
        }
    }
}

/// Chord tones' guide (ADR 0418): a chord of each kind on A, and any of its notes to find in the shape and hear.
struct ChordTonesGuide: View {
    let player: QuizGuidePlayer
    let spelling: NoteSpelling
    @State private var kind = ChordGrip.Quality.dom7
    @State private var tone: ChordTone? = .flatSeventh

    var body: some View {
        let chord = QuizGuideShapes.chord(kind)
        ChordKindGrid(chosen: kind) { next in
            kind = next
            tone = nil
            player.play(QuizGuideShapes.chord(next).sound)
        }
        QuizGuideNeck(neck: .guitar, frets: 0...5, dots: dots(chord),
                      muted: Set(chord.frets.indices.filter { chord.frets[$0] == nil }))
        QuizGuideCaption(caption: QuizCopy.caption(chord, tone: tone, preference: spelling),
                         others: ([nil] + chord.tones.map(Optional.some)).map { tone in
                             QuizCopy.caption(chord, tone: tone, preference: spelling)
                         })
        QuizGuideGrid(columns: 4) {
            ForEach(chord.tones, id: \.self) { each in
                QuizGuideChoice(name: "tone.\(each.semitones)", isChosen: each == tone,
                                spoken: QuizCopy.capitalised(QuizCopy.spoken(each))) {
                    tone = each
                    player.play(chord.sound(of: each) ?? chord.sound)
                } label: {
                    QuizGuideWords(name: QuizCopy.chip(each), isChosen: each == tone)
                }
            }
        }
    }

    private func dots(_ chord: WhichChordQuestion) -> [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        for (string, fret) in chord.frets.enumerated() {
            guard let fret, let each = chord.tone(onString: string) else { continue }
            let isRoot = each == .root
            dots[NeckSpot(string: string, fret: fret)] = .init(style: isRoot ? .focus : .note, square: isRoot,
                                                               text: QuizCopy.mark(each),
                                                               ring: each == tone ? .focus : nil,
                                                               spoken: QuizCopy.spoken(each))
        }
        return dots
    }
}

/// Chord tones by ear's guide (ADR 0418): the same chords heard instead of seen, and what each of their notes feels like.
struct ChordTonesByEarGuide: View {
    let player: QuizGuidePlayer
    let spelling: NoteSpelling
    @State private var kind = ChordGrip.Quality.dom7
    @State private var tone: ChordTone?

    var body: some View {
        let chord = QuizGuideShapes.chord(kind)
        ChordKindGrid(chosen: kind) { next in
            kind = next
            tone = nil
            player.play(QuizGuideShapes.chord(next).sound)
        }
        QuizGuideLabel(text: QuizCopy.thenOneOfItsNotes(chord, preference: spelling))
        QuizGuideGrid(columns: 2) {
            ForEach(chord.tones, id: \.self) { each in
                let isChosen = each == tone, feel = QuizCopy.feel(of: each)
                QuizGuideChoice(name: "tone.\(each.semitones)", isChosen: isChosen, alignment: .leading, height: 54,
                                spoken: "\(QuizCopy.capitalised(QuizCopy.spoken(each))). \(feel)") {
                    tone = each
                    player.play(chord.sound(of: each) ?? chord.sound)
                } label: {
                    QuizGuideWords(name: QuizCopy.chip(each), line: feel, isChosen: isChosen, alignment: .leading)
                }
            }
        }
    }
}

/// Which chord?'s guide (ADR 0418): all seven kinds on one root, strummed or picked, then the ones that are easy to take
/// for one another.
struct WhichChordGuide: View {
    let player: QuizGuidePlayer
    let spelling: NoteSpelling
    @State private var plays = ChordPlays.strummed
    @State private var chosen: ChordGrip.Quality?

    var body: some View {
        QuizSegments(options: [ChordPlays.strummed, .picked].map { way in
                         let words = QuizCopy.segment(way)
                         return .init(value: way, text: words.text, spoken: words.spoken)
                     },
                     selection: plays, identifier: { UITestHooks.quizGuideChoice($0.rawValue) },
                     choose: { way in
                         plays = way
                         if let chosen { player.play(QuizGuideShapes.chord(chosen, plays: way).sound) }
                     })
        QuizGuideLabel(text: QuizCopy.onTheSameRoot(preference: spelling))
        ForEach(ChordKinds.asked, id: \.self) { kind in row(kind) }
        QuizGuideHeading(text: QuizCopy.easyToMixUp)
        ForEach(QuizGuideShapes.closeKinds, id: \.self) { pair in
            QuizGuidePair(pair: pair, name: { QuizCopy.kindChip($0).name }, hear: hear)
        }
    }

    private func row(_ kind: ChordGrip.Quality) -> some View {
        let words = QuizCopy.kindChip(kind), feel = QuizCopy.feel(of: kind), isChosen = kind == chosen
        let spoken = "\(QuizCopy.capitalised(QuizCopy.kindWord(kind))). \(feel)"
        return QuizGuideChoice(name: "kind.\(kind.rawValue)", isChosen: isChosen, alignment: .leading, height: 52,
                               spoken: spoken) { hear(kind) } label: {
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 10) {
                    Text(words.name)
                        .font(.futura(.subheadline, weight: .bold))
                        .foregroundStyle(isChosen ? PocketColor.toolkit : PocketColor.textPrimary)
                    Spacer(minLength: 0)
                    Text(words.tones)
                        .font(.futura(.footnote))
                        .foregroundStyle(QuizGuideWords.lineColour(isChosen))
                }
                .lineLimit(1)
                Text(feel)
                    .font(.futura(.footnote))
                    .foregroundStyle(QuizGuideWords.lineColour(isChosen))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.leading)
        }
    }

    private func hear(_ kind: ChordGrip.Quality) {
        chosen = kind
        player.play(QuizGuideShapes.chord(kind, plays: plays).sound)
    }
}
