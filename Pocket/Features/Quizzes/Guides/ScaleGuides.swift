import SwiftUI

/// Which scale?'s guide (ADR 0418): the seven, by the third they have, each climbing over an organ that holds its root.
/// The note that sets one apart is in the Toolkit's colour, and each lights as it's heard.
struct WhichScaleGuide: View {
    let player: QuizGuidePlayer
    @State private var chosen: GuitarScale?

    var body: some View {
        QuizGuideLabel(text: QuizCopy.withAMajorThird)
        ForEach(QuizGuideShapes.majorThird, id: \.self) { scale in row(scale) }
        QuizGuideLabel(text: QuizCopy.withAMinorThird)
        ForEach(QuizGuideShapes.minorThird, id: \.self) { scale in row(scale) }
    }

    private func row(_ scale: GuitarScale) -> some View {
        let isChosen = scale == chosen
        // Without its full stop: here it's a line under a name.
        let differs = QuizCopy.differsLine(scale).map { String($0.dropLast()) }
        let degrees = ScaleDegree.of(scale), plain = ScaleDegree.of(MakeTheModeQuestion.start(of: scale))
        return QuizGuideChoice(name: "scale.\(scale.rawValue)", isChosen: isChosen, alignment: .leading, height: 52,
                               spoken: ([scale.displayName, differs].compactMap { $0 }
                                   + [degrees.map(\.mark).joined(separator: " ")]).joined(separator: ". ")) {
            chosen = scale
            let phrase = QuizSound.scaleOverADrone(scale, root: QuizGuideShapes.root)
            player.play(phrase, steps: phrase.picks.map(\.time), last: 0.5)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                QuizGuideWords(name: scale.displayName, line: differs, isChosen: isChosen, alignment: .leading)
                QuizGuideGrid(columns: degrees.count) {
                    ForEach(Array(degrees.enumerated()), id: \.offset) { place, degree in
                        // The eighth note is the root again.
                        QuizGuideDegree(mark: degree.mark, isOdd: degree != plain[place],
                                        isLit: isChosen && player.lit.map { $0 % degrees.count } == place)
                    }
                }
            }
        }
    }
}

/// A scale's degree in a row of them: in the Toolkit's colour where the scale has it and plain major or minor doesn't, and
/// ink while it's heard.
private struct QuizGuideDegree: View {
    let mark: String
    let isOdd: Bool
    let isLit: Bool

    var body: some View {
        Text(mark)
            .font(.futura(.footnote, weight: .bold))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(isLit || isOdd ? PocketColor.background : PocketColor.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 26)
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(isLit ? PocketColor.ink : (isOdd ? PocketColor.toolkit : PocketColor.surfaceStandard)))
    }
}

/// Make the mode's guide (ADR 0418): a scale's shape, and what moves to make a mode of it. Picking a mode plays the scale
/// and then the mode over an organ that holds their root, and the notes move as the mode is heard. It starts from what the
/// puzzle does, and shows the other start too (ADR 0422 D1).
struct MakeTheModeGuide: View {
    let player: QuizGuidePlayer
    let instrument: Instrument
    let spelling: NoteSpelling
    /// The page's, whose *Why it works* names the major scale the mode shares its notes with.
    @Binding var mode: GuitarScale
    @Binding var start: ModeStart
    @State private var labels = NeckLabels.interval
    @State private var hasMoved = true

    var body: some View {
        let shown = question(mode)
        QuizGuideLabel(text: QuizCopy.startHeading)
        QuizSegments(options: ModeStart.allCases.map { each in
                         let words = QuizCopy.segment(each)
                         return .init(value: each, text: words.text, spoken: words.spoken)
                     },
                     selection: start, identifier: { UITestHooks.quizGuideChoice("start.\($0.rawValue)") },
                     choose: startFrom)
        QuizGuideGrid(columns: 2) {
            ForEach(start.offers.scales, id: \.self) { each in
                QuizGuideChoice(name: "scale.\(each.rawValue)", isChosen: each == mode, spoken: each.displayName) {
                    mode = each
                    hasMoved = false
                    // The second lasts, or the page could see it come and go at once, and the note would never move.
                    player.play(question(each).sound, steps: [0, QuizSound.modeStarts], last: 1)
                } label: {
                    QuizGuideWords(name: each.displayName, isChosen: each == mode)
                }
            }
        }
        .padding(.top, 4)
        QuizGuideNeck(neck: shown.neck, frets: QuizGuideShapes.modeFrets(on: instrument), dots: dots(shown))
        QuizGuideCaption(caption: QuizCopy.caption(shown, hasMoved: hasMoved, preference: spelling),
                         others: start.offers.scales.map {
                             QuizCopy.caption(question($0), hasMoved: true, preference: spelling)
                         })
        QuizSegments(options: [false, true].map { side in
                         let name = (side ? shown.mode : shown.scale).displayName
                         return .init(value: side, text: name, spoken: "Hear \(name)", plays: true)
                     },
                     selection: hasMoved, identifier: { UITestHooks.quizGuideChoice($0 ? "mode" : "from") },
                     choose: { side in
                         hasMoved = side
                         player.play(QuizSound.scaleOverADrone(side ? shown.mode : shown.scale, root: shown.root))
                     })
        .onChange(of: player.lit) { _, lit in if lit == 1 { hasMoved = true } }
        QuizGuideLabels(chosen: $labels)
    }

    private func question(_ mode: GuitarScale) -> MakeTheModeQuestion {
        QuizGuideShapes.mode(mode, from: start, instrument: instrument)
    }

    /// The other start, on the same mode where it makes that one. What was playing was the last one's.
    private func startFrom(_ new: ModeStart) {
        guard new != start else { return }
        player.hush()
        start = new
        hasMoved = true
        if !new.offers.contains(mode), let first = new.offers.scales.first { mode = first }
    }

    private func dots(_ shown: MakeTheModeQuestion) -> [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        let name = { (degree: ScaleDegree) in QuizCopy.noteName(degree, shown, preference: spelling) }
        let text = { (degree: ScaleDegree) in labels == .interval ? degree.mark : name(degree) }
        let says = { (degree: ScaleDegree) in labels == .interval ? QuizCopy.spoken(mark: degree.mark) : name(degree) }
        for spot in shown.notes {
            guard let degree = shown.shape.degree(of: spot, on: shown.neck) else { continue }
            let isRoot = degree.number == 1
            dots[spot] = .init(style: isRoot ? .focus : .note, square: isRoot, text: text(degree),
                               spoken: isRoot && labels == .note ? "\(says(degree)), the root" : says(degree))
        }
        for (place, change) in shown.moves {
            let from = says(change.from)
            guard hasMoved else {
                dots[place] = .init(style: .focus, text: text(change.from), spoken: "\(from), which moves")
                continue
            }
            dots[place] = .init(style: .left, text: text(change.from), spoken: "\(from), where it was")
            dots[NeckSpot(string: place.string, fret: place.fret + change.shift)] =
                .init(style: .answer, text: text(change.to), spoken: "\(says(change.to)), where it goes")
        }
        return dots
    }
}

/// *Labels* under a guide's neck: what each note is to the root, or its name (ADR 0422 D5).
private struct QuizGuideLabels: View {
    @Binding var chosen: NeckLabels

    var body: some View {
        QuizGuideLabel(text: QuizCopy.labelsHeading)
        QuizSegments(options: NeckLabels.allCases.map { each in
                         let words = QuizCopy.segment(each)
                         return .init(value: each, text: words.text, spoken: words.spoken)
                     },
                     selection: chosen, identifier: { UITestHooks.quizGuideChoice("labels.\($0.rawValue)") },
                     choose: { chosen = $0 })
    }
}

/// Finish the scale's guide (ADR 0418): each of its scales in its most common shape, heard from the bottom to the top over
/// an organ that holds its root, as its notes light.
struct FinishTheScaleGuide: View {
    let player: QuizGuidePlayer
    let instrument: Instrument
    let spelling: NoteSpelling
    @State private var scale = GuitarScale.naturalMinor
    @State private var labels = NeckLabels.interval

    var body: some View {
        let neck = QuizNeck.of(instrument), shape = QuizGuideShapes.shape(scale)
        QuizGuideLabel(text: QuizCopy.stepsInFrets)
        QuizGuideGrid(columns: 2) {
            ForEach(QuizGuideShapes.toFinish, id: \.self) { each in
                let steps = QuizCopy.steps(of: each), isChosen = each == scale
                QuizGuideChoice(name: "scale.\(each.rawValue)", isChosen: isChosen, alignment: .leading, height: 54,
                                spoken: "\(each.displayName), \(steps)") {
                    scale = each
                    let phrase = QuizSound.shape(QuizGuideShapes.shape(each).notes(on: neck),
                                                 root: QuizGuideShapes.root, on: neck)
                    player.play(phrase, steps: phrase.picks.map(\.time), last: 0.4)
                } label: {
                    QuizGuideWords(name: each.displayName, line: steps, isChosen: isChosen, alignment: .leading)
                }
            }
        }
        QuizGuideNeck(neck: neck, frets: QuizGuideShapes.shapeFrets(on: neck), dots: dots(shape, on: neck))
        QuizGuideCaption(caption: QuizCopy.caption(shape, on: neck, preference: spelling))
        QuizGuideLabels(chosen: $labels)
    }

    private func dots(_ shape: ScaleShape, on neck: QuizNeck) -> [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        for (place, spot) in shape.notes(on: neck).enumerated() {
            guard let degree = shape.degree(of: spot, on: neck) else { continue }
            let isRoot = degree.number == 1, isLit = player.lit == place
            let name = QuizCopy.noteName(spot, in: shape, on: neck, preference: spelling)
            let text = labels == .interval ? degree.mark : name
            dots[spot] = .init(style: isRoot ? .focus : .note, square: isRoot, text: text,
                               ring: isLit ? (isRoot ? .note : .focus) : nil,
                               spoken: labels == .interval ? QuizCopy.spoken(mark: text)
                                   : isRoot ? "\(name), the root" : name)
        }
        return dots
    }
}

/// Chords in the scale's guide (ADR 0436 D6): one shape of A major, and its six chords, each ringed inside it as it's tapped and
/// heard after the I.
struct ChordsInTheScaleGuide: View {
    let player: QuizGuidePlayer
    let instrument: Instrument
    let spelling: NoteSpelling
    @State private var numeral = Numeral.four
    @State private var labels = NeckLabels.interval

    var body: some View {
        let chords = QuizGuideShapes.chordsInTheScale(on: instrument)
        if let shown = chords.first(where: { $0.numeral == numeral }) ?? chords.first {
            QuizGuideNeck(neck: shown.neck, frets: shown.frets, dots: dots(shown))
            QuizGuideCaption(caption: QuizCopy.caption(shown, preference: spelling),
                             others: chords.map { QuizCopy.caption($0, preference: spelling) })
            QuizGuideGrid(columns: 3) {
                ForEach(chords, id: \.numeral) { each in choice(each) }
            }
            QuizGuideLabels(chosen: $labels)
        }
    }

    private func choice(_ each: ChordInScaleQuestion) -> some View {
        let number = QuizCopy.numeral(each.numeral), isChosen = each.numeral == numeral
        let chord = QuizCopy.chord(each.numeral, in: each, preference: spelling)
        return QuizGuideChoice(name: "number.\(number)", isChosen: isChosen, height: 50,
                               spoken: "\(number), \(chord)") {
            numeral = each.numeral
            player.play(each.sound)
        } label: {
            HStack(spacing: 8) {
                QuizGuideNumeral(step: each.numeral.step)
                QuizGuideWords(name: chord, isChosen: isChosen)
            }
        }
    }

    private func dots(_ shown: ChordInScaleQuestion) -> [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        let chord = shown.chord
        for spot in shown.notes {
            let isRoot = shown.shape.degree(of: spot, on: shown.neck)?.number == 1, isInChord = chord.contains(spot)
            let marked = labels == .interval ? ScaleNoteLabels.interval : .note
            let spoken = QuizCopy.spoken(spot, shown, marked, isAnswered: true, preference: spelling)
            dots[spot] = .init(style: isRoot ? .focus : .note, square: isRoot,
                               text: QuizCopy.text(spot, shown, marked, isAnswered: true, preference: spelling),
                               ring: isInChord ? .focus : nil, spoken: isInChord ? "\(spoken), in the chord" : spoken)
        }
        return dots
    }
}
