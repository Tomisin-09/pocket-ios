import Foundation

/// What the scale puzzles say (ADR 0404 D6): their titles, answers, rows and sheets.
extension QuizCopy {
    // MARK: - Which scale?

    static let whichScaleTitle = "Which scale?"
    static let overItsRoot = "Hear it · over its root"

    static func headline(_ scale: GuitarScale, right: Bool) -> String {
        right ? scale.displayName : "It's \(scale.displayName)"
    }

    /// A scale's degrees, and what sets a mode apart from the scale it's nearest to: "R 2 ♭3 4 5 6 ♭7. Natural
    /// Minor with the 6th a fret higher."
    static func degreesLine(_ scale: GuitarScale) -> String {
        let degrees = ScaleDegree.of(scale).map(\.mark).joined(separator: " ")
        return [degrees + ".", differsLine(scale)].compactMap { $0 }.joined(separator: " ")
    }

    /// "On A: R 2 ♭3 4 5 6 ♭7. Natural Minor with the 6th a fret higher."
    static func degreesLine(_ question: WhichScaleQuestion, preference: NoteSpelling) -> String {
        "On \(rootName(question, preference: preference)): \(degreesLine(question.scale))"
    }

    /// "Natural Minor with the 6th a fret higher."; `nil` for major and natural minor themselves.
    static func differsLine(_ scale: GuitarScale) -> String? {
        let start = MakeTheModeQuestion.start(of: scale)
        guard scale.intervals.count == start.intervals.count else { return nil }
        let changes = MakeTheModeQuestion.changes(from: start, to: scale)
        guard let first = changes.first else { return nil }
        let moved = list(changes.map { "the \(ordinal($0.from.number))" })
        return "\(start.displayName) with \(moved) a fret \(first.shift > 0 ? "higher" : "lower")."
    }

    /// Under the answer: "Tap a scale to hear it on A."
    static func tapAScale(_ question: WhichScaleQuestion, preference: NoteSpelling) -> String {
        "Tap a scale to hear it on \(rootName(question, preference: preference))."
    }

    private static func rootName(_ question: WhichScaleQuestion, preference: NoteSpelling) -> String {
        ScaleSpelling.rootName(question.root, for: question.scale, preference: preference)
    }

    // MARK: - Make the mode

    /// "Make it A Dorian".
    static func title(_ question: MakeTheModeQuestion, preference: NoteSpelling) -> String {
        "Make it \(scaleName(question.mode, question, preference: preference))"
    }

    /// "This is A Natural Minor. Tap the note that changes.", or from major, "Tap the three notes that change."
    static func sub(_ question: MakeTheModeQuestion, preference: NoteSpelling) -> String {
        let count = question.changes.count
        let toTap = count == 1 ? "the note that changes" : "the \(word(count)) notes that change"
        return "This is \(scaleName(question.scale, question, preference: preference)). Tap \(toTap)."
    }

    static let anyPlaceWillDo = "Any place that note is will do"

    /// "The 6th", or "It's the 6th". From major, "The 3rd, 6th and 7th".
    static func headline(_ question: MakeTheModeQuestion, right: Bool) -> String {
        (right ? "The " : "It's the ") + degreesThatMove(question)
    }

    /// "6th", "3rd, 6th and 7th".
    private static func degreesThatMove(_ question: MakeTheModeQuestion) -> String {
        list(question.changes.map { ordinal($0.from.number) })
    }

    /// "F goes up a fret to F♯, and Natural Minor becomes Dorian.", or where several move, "C♯, F♯ and G♯ each go down a
    /// fret, and Major becomes Natural Minor."
    static func changeLine(_ question: MakeTheModeQuestion, preference: NoteSpelling) -> String {
        let changes = question.changes
        guard let first = changes.first else { return "" }
        let name = { noteName($0, question, preference: preference) }
        let way = first.shift > 0 ? "up" : "down"
        let moves = changes.count == 1 ? "\(name(first.from)) goes \(way) a fret to \(name(first.to))"
            : "\(list(changes.map { name($0.from) })) each go \(way) a fret"
        return "\(moves), and \(question.scale.displayName) becomes \(question.mode.displayName)."
    }

    /// "Hear it plays A Natural Minor, then A Dorian."
    static func hearsBoth(_ question: MakeTheModeQuestion, preference: NoteSpelling) -> String {
        "Hear it plays \(scaleName(question.scale, question, preference: preference)), then "
            + "\(scaleName(question.mode, question, preference: preference))."
    }

    /// A degree's name in the question's key, the same for the scale and its mode.
    static func noteName(_ degree: ScaleDegree, _ question: MakeTheModeQuestion, preference: NoteSpelling) -> String {
        spelling(question, preference: preference)?.name(degree)
            ?? preference.name(pitchClass: (question.root + degree.semitones) % 12)
    }

    private static func scaleName(_ scale: GuitarScale, _ question: MakeTheModeQuestion,
                                  preference: NoteSpelling) -> String {
        "\(noteName(ScaleDegree(number: 1, shift: 0), question, preference: preference)) \(scale.displayName)"
    }

    private static func spelling(_ question: MakeTheModeQuestion, preference: NoteSpelling) -> ScaleSpelling? {
        .plain(root: question.root, for: [question.scale, question.mode], preference: preference)
    }

    // MARK: - Finish the scale

    static let finishTitle = "Finish the scale"

    /// "A Natural Minor. Three notes are missing."
    static func sub(_ question: FinishTheScaleQuestion, preference: NoteSpelling) -> String {
        "\(name(question, preference: preference)). Three notes are missing."
    }

    /// "A Natural Minor".
    static func name(_ question: FinishTheScaleQuestion, preference: NoteSpelling) -> String {
        "\(ScaleSpelling.rootName(question.root, for: question.scale, preference: preference)) "
            + question.scale.displayName
    }

    /// "All 3 found", or "Here are all 3".
    static func finishHeadline(right: Bool) -> String {
        let count = FinishTheScaleQuestion.howManyMissing
        return right ? "All \(count) found" : "Here are all \(count)"
    }

    /// A spot's note as the scale spells it, or, where it isn't one of the scale's, with sharps or flats as the scale's
    /// key has them (ADR 0123).
    static func noteName(_ spot: NeckSpot, _ question: FinishTheScaleQuestion, preference: NoteSpelling) -> String {
        noteName(spot, in: question.shape, on: question.neck, preference: preference)
    }

    static func noteName(_ spot: NeckSpot, in shape: ScaleShape, on neck: QuizNeck,
                         preference: NoteSpelling) -> String {
        let spelling = ScaleSpelling.plain(root: shape.root, for: [shape.scale], preference: preference)
        guard let spelling, let degree = shape.degree(of: spot, on: neck) else {
            return (NoteSpelling.forScale(shape.scale, root: shape.root) ?? preference)
                .name(pitchClass: (neck.midi(spot) ?? 0) % 12)
        }
        return spelling.name(degree)
    }

    // MARK: - Labels

    /// What a spot is to the root, as the scale has it: "♭3", and "♯4" in Lydian. A fret that isn't in the scale has the
    /// mark any neck in the app would give it.
    static func mark(_ spot: NeckSpot, in shape: ScaleShape, on neck: QuizNeck) -> String {
        shape.degree(of: spot, on: neck)?.mark ?? degree(((neck.midi(spot) ?? 0) - shape.root) % 12)
    }

    /// A mark as VoiceOver says it: "root", "♭3rd", "5th".
    static func spoken(mark: String) -> String {
        let number = mark.drop { "♭♯".contains($0) }
        return String(mark.prefix(mark.count - number.count)) + ordinal(Int(number) ?? 1)
    }

    /// *Labels*, in the words the exercises have for it.
    static let labelsHeading = "Labels"

    static func segment(_ labels: NeckLabels) -> (text: String, spoken: String) {
        switch labels {
        case .note: ("Note", "Each note's name")
        case .interval: ("Interval", "What each note is to the root")
        }
    }

    // MARK: - Rows and sheets

    static let scalesHeading = "Scales"
    static let modesHeading = "Modes"
    static let shapesHeading = "Shapes"
    static let startHeading = "Start from"
    /// Under Which scale?'s chips: with one, there'd be nothing to tell apart.
    static let twoAtLeast = "Two at least, so there's something to tell apart."

    /// *Start from*: the segment, and what VoiceOver says for it.
    static func segment(_ start: ModeStart) -> (text: String, spoken: String) {
        switch start {
        case .nearest: ("Nearest scale", "The scale nearest each mode")
        case .major: ("Major", "Major, for every mode")
        }
    }

    /// Under it, what that asks.
    static func startLine(_ start: ModeStart) -> String {
        switch start {
        case .nearest: "Major or Natural Minor, whichever is one note away."
        case .major: "One to four notes change. Tap each of them."
        }
    }

    /// *Shapes*: the segment, and what VoiceOver says for it.
    static func segment(_ shapes: ScaleShapes) -> (text: String, spoken: String) {
        switch shapes {
        case .mostCommon: ("Most common", "Each scale's most common shape")
        case .allFive: ("All five", "All five shapes of each scale")
        }
    }

    static func valueWord(_ shapes: ScaleShapes) -> String {
        shapes == .mostCommon ? "most common shape" : "all five shapes"
    }

    /// Which scale?'s value: up to four by name ("Major, minor, Dorian and Mixolydian"), or how many.
    static func whichScalesValue(_ set: ScaleSet) -> String {
        if set == .toHear { return "Major and all its modes" }
        guard set.scales.count <= 4 else { return "\(capitalised(word(set.scales.count))) scales" }
        return capitalised(list(set.scales.map(shortScale)))
    }

    /// Make the mode's: "Four modes, most common shape", "Dorian and Lydian from Major, all five shapes".
    static func value(modes: ScaleSet, from start: ModeStart, _ shapes: ScaleShapes) -> String {
        "\(these(modes, "modes"))\(start == .major ? " from Major" : ""), \(valueWord(shapes))"
    }

    /// Finish the scale's: "Four scales, most common shape".
    static func value(scales: ScaleSet, _ shapes: ScaleShapes) -> String {
        "\(these(scales, "scales")), \(valueWord(shapes))"
    }

    /// The pair of pentatonics by name was a line too long for a row on the smallest phones.
    private static func these(_ set: ScaleSet, _ noun: String) -> String {
        if set == ScaleSet([.minorPentatonic, .majorPentatonic]) { return "Both pentatonics" }
        if set.scales.count > 2 { return "\(capitalised(word(set.scales.count))) \(noun)" }
        return capitalised(list(set.scales.map(shortScale)))
    }

    /// A small count in words, as in "Three notes are missing".
    static func word(_ count: Int) -> String {
        let words = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
        return words.indices.contains(count) ? words[count] : "\(count)"
    }

    /// A scale inside a row's value: "minor", "Dorian", "minor pentatonic".
    private static func shortScale(_ scale: GuitarScale) -> String {
        switch scale {
        case .major: "major"
        case .naturalMinor: "minor"
        case .majorPentatonic: "major pentatonic"
        case .minorPentatonic: "minor pentatonic"
        default: scale.displayName
        }
    }

    static func ordinal(_ number: Int) -> String {
        ["root", "2nd", "3rd", "4th", "5th", "6th", "7th"][min(max(number, 1), 7) - 1]
    }

    // MARK: - The end screen

    /// "A Dorian" over "Scales · by ear"; "A Dorian · the 6th" over "Scales · from Natural Minor"; "A Natural
    /// Minor" over "Scales · B, D and F were missing".
    static func missedScale(_ question: QuizQuestion, group: String,
                            preference: NoteSpelling) -> (name: String, detail: String)? {
        switch question {
        case .whichScale(let asked):
            let root = ScaleSpelling.rootName(asked.root, for: asked.scale, preference: preference)
            return ("\(root) \(asked.scale.displayName)", "\(group) · by ear")
        case .makeTheMode(let asked):
            return ("\(scaleName(asked.mode, asked, preference: preference)) · the \(degreesThatMove(asked))",
                    "\(group) · from \(asked.scale.displayName)")
        case .finishTheScale(let asked):
            var names: [String] = []
            for spot in asked.missing {
                let name = noteName(spot, asked, preference: preference)
                if !names.contains(name) { names.append(name) }
            }
            let were = names.count == 1 ? "was" : "were"
            return (name(asked, preference: preference), "\(group) · \(list(names)) \(were) missing")
        case .chordsInTheScale(let asked): return missedChord(asked, group: group, preference: preference)
        default: return nil
        }
    }
}
