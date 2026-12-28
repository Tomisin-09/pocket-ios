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

/// Make the mode's guide (ADR 0418): a scale's shape, and the note that moves to make a mode of it. Picking a mode plays
/// the scale and then the mode over an organ that holds their root, and the note moves as the mode is heard.
struct MakeTheModeGuide: View {
    let player: QuizGuidePlayer
    let instrument: Instrument
    let spelling: NoteSpelling
    /// The page's, whose *Why it works* names the major scale the mode shares its notes with.
    @Binding var mode: GuitarScale
    @State private var hasMoved = true

    var body: some View {
        let shown = QuizGuideShapes.mode(mode, instrument: instrument)
        QuizGuideGrid(columns: 2) {
            ForEach(ScaleSet.toMake.scales, id: \.self) { each in
                QuizGuideChoice(name: "scale.\(each.rawValue)", isChosen: each == mode, spoken: each.displayName) {
                    mode = each
                    hasMoved = false
                    // The second lasts, or the page could see it come and go at once, and the note would never move.
                    player.play(QuizGuideShapes.mode(each, instrument: instrument).sound,
                                steps: [0, QuizSound.modeStarts], last: 1)
                } label: {
                    QuizGuideWords(name: each.displayName, isChosen: each == mode)
                }
            }
        }
        QuizGuideNeck(neck: shown.neck, frets: QuizGuideShapes.modeFrets(on: instrument), dots: dots(shown))
        QuizGuideCaption(caption: QuizCopy.caption(shown, hasMoved: hasMoved, preference: spelling))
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
    }

    private func dots(_ shown: MakeTheModeQuestion) -> [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        let change = shown.change
        let from = QuizCopy.noteName(change.from, shown, preference: spelling)
        let to = QuizCopy.noteName(change.to, shown, preference: spelling)
        for spot in shown.notes {
            guard let degree = shown.shape.degree(of: spot, on: shown.neck) else { continue }
            let name = QuizCopy.noteName(degree, shown, preference: spelling), isRoot = degree.number == 1
            dots[spot] = .init(style: isRoot ? .focus : .note, square: isRoot, text: degree.mark,
                               spoken: isRoot ? "\(name), the root" : name)
        }
        for place in shown.places {
            guard hasMoved else {
                dots[place] = .init(style: .focus, text: change.from.mark, spoken: "\(from), which moves")
                continue
            }
            dots[place] = .init(style: .left, text: change.from.mark, spoken: "\(from), where it was")
            dots[shown.moved(place)] = .init(style: .answer, text: change.to.mark, spoken: "\(to), where it goes")
        }
        return dots
    }
}

/// Finish the scale's guide (ADR 0418): four scales, each in its most common shape, heard from the bottom to the top as
/// its notes light.
struct FinishTheScaleGuide: View {
    let player: QuizGuidePlayer
    let instrument: Instrument
    let spelling: NoteSpelling
    @State private var scale = GuitarScale.naturalMinor

    var body: some View {
        let neck = QuizNeck.of(instrument), shape = QuizGuideShapes.shape(scale)
        QuizGuideLabel(text: QuizCopy.stepsInFrets)
        QuizGuideGrid(columns: 2) {
            ForEach(QuizGuideShapes.toFinish, id: \.self) { each in
                let steps = QuizCopy.steps(of: each), isChosen = each == scale
                QuizGuideChoice(name: "scale.\(each.rawValue)", isChosen: isChosen, alignment: .leading, height: 54,
                                spoken: "\(each.displayName), \(steps)") {
                    scale = each
                    let notes = GuitarPhrase.line(QuizGuideShapes.shape(each).notes(on: neck).map(neck.played),
                                                  every: QuizSound.shapeGap)
                    player.play(notes, steps: notes.picks.map(\.time), last: 0.4)
                } label: {
                    QuizGuideWords(name: each.displayName, line: steps, isChosen: isChosen, alignment: .leading)
                }
            }
        }
        QuizGuideNeck(neck: neck, frets: QuizGuideShapes.shapeFrets(on: neck), dots: dots(shape, on: neck))
        QuizGuideCaption(caption: QuizCopy.caption(shape, on: neck, preference: spelling))
    }

    private func dots(_ shape: ScaleShape, on neck: QuizNeck) -> [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        for (place, spot) in shape.notes(on: neck).enumerated() {
            guard let degree = shape.degree(of: spot, on: neck) else { continue }
            let isRoot = degree.number == 1, isLit = player.lit == place
            dots[spot] = .init(style: isRoot ? .focus : .note, square: isRoot, text: degree.mark,
                               ring: isLit ? (isRoot ? .note : .focus) : nil, spoken: isRoot ? "the root" : degree.mark)
        }
        return dots
    }
}
