import Foundation

/// What a guide says beside its tips (ADR 0418): its headings, and the lines under what it shows.
extension QuizCopy {
    /// The ⓘ that opens it.
    static func guide(to quiz: Quiz) -> String { "Guide to \(name(quiz))" }

    static let howToWorkItOut = "How to work it out"
    static let easyToMixUp = "Easy to mix up"
    /// Between the two.
    static let orElse = "or"
    static let whyItWorks = "Why it works"

    /// A title over a line, under a neck.
    struct Caption: Hashable, Sendable {
        let title: String
        let line: String
    }

    // MARK: - The neck

    static let rootOnThisString = "Root on this string"

    /// "Major 6th", "On the A string: 4 frets up. On the D string: 1 fret back."
    static func caption(_ shown: GuideInterval) -> Caption {
        let title = capitalised(interval(shown.interval)), places = shown.places
        guard !places.isEmpty else {
            return Caption(title: title, line: "Too far to reach from the \(string(shown.string, on: shown.neck)) "
                + "string. Put the root on a lower one.")
        }
        var lines = shown.sameString.map { ["Same string: \(moved($0.fret - shown.root.fret))."] } ?? []
        lines += places.map { place in
            "On the \(string(place.string, on: shown.neck)) string: \(moved(place.fret - shown.root.fret))."
        }
        let goesUpPastB = places.contains { place in
            place.string < shown.string && shown.neck.crossesTheOddStep(shown.string, place.string)
        }
        if goesUpPastB { lines.append("Crossing from G to B moves a shape up a fret.") }
        return Caption(title: title, line: lines.joined(separator: " "))
    }

    /// A note by every name it has: "C", "C♯ or D♭".
    static func bothNames(_ pitchClass: Int) -> String {
        let sharp = NoteSpelling.sharps.name(pitchClass: pitchClass)
        let flat = NoteSpelling.flats.name(pitchClass: pitchClass)
        return sharp == flat ? sharp : "\(sharp) or \(flat)"
    }

    /// Name the note: "The same fret has both names. 6 places, up to fret 12."
    static func placesCaption(_ shown: GuideNote) -> Caption {
        let isTwoNamed = NoteSpelling.sharps.name(pitchClass: shown.pitchClass)
            != NoteSpelling.flats.name(pitchClass: shown.pitchClass)
        return Caption(title: bothNames(shown.pitchClass),
                       line: (isTwoNamed ? "The same fret has both names. " : "")
                           + "\(shown.places.count)\(tie)places, up to fret\(tie)12.")
    }

    /// Find the note: "Low E 3, A 10, D 5, G open, G 12, B 8, high E 3. Each line is an octave."
    static func octavesCaption(_ shown: GuideNote) -> Caption {
        let places = shown.places.map { place in
            "\(string(place.string, on: shown.neck))\(tie)\(place.fret == 0 ? "open" : "\(place.fret)")"
        }
        return Caption(title: bothNames(shown.pitchClass),
                       line: "\(capitalised(places.joined(separator: ", "))). Each line is an octave.")
    }

    static func name(_ inversion: TriadQuestion.Inversion) -> String {
        switch inversion {
        case .root: "Root position"
        case .first: "1st inversion"
        case .second: "2nd inversion"
        }
    }

    /// "Am, 1st inversion", "Low to high: C, E and A. The 3rd is at the bottom and the root is on top."
    static func caption(_ triad: TriadQuestion, preference: NoteSpelling) -> Caption {
        let name = chordName(root: triad.root, minor: triad.isMinor, preference: preference)
        let notes = triad.tones.map { note(of: $0, root: triad.root, minor: triad.isMinor, preference: preference) }
        let place = switch triad.inversion {
        case .root: "The root is at the bottom."
        case .first: "The 3rd is at the bottom and the root is on top."
        case .second: "The 5th is at the bottom and the root is in the middle."
        }
        let inversion = triad.inversion == .root ? "root position" : Self.name(triad.inversion)
        return Caption(title: "\(name), \(inversion)", line: "Low to high: \(list(notes)). \(place)")
    }

    /// Stay in position: "G, 1st inversion", "From C, one note stays and two move, by up to 2 frets."
    static func caption(_ question: StayInPositionQuestion, place: Int, preference: NoteSpelling) -> Caption {
        let shapes = question.shapes(of: place), name = chord(place, of: question, preference: preference)
        let inversion = TriadQuestion.Inversion(rawValue: shapes.first?.inversion ?? 0) ?? .root
        let title = "\(name), \(inversion == .root ? "root position" : Self.name(inversion))"
        guard place > 0, let before = question.places(of: place - 1).first,
              let notes = question.places(of: place).first else {
            return Caption(title: title, line: "Where the hand starts.")
        }
        return Caption(title: title, line: "From \(chord(place - 1, of: question, preference: preference)), "
                        + moveLine(from: before, to: notes))
    }

    /// "one note stays and two move, by up to 2 frets."
    static func moveLine(from before: [NeckSpot], to after: [NeckSpot]) -> String {
        let moves = zip(before, after).map { abs($0.fret - $1.fret) }
        let furthest = frets(moves.max() ?? 0)
        switch moves.filter({ $0 == 0 }).count {
        case 0: return "every note moves, by up to \(furthest)."
        case 1: return "one note stays and two move, by up to \(furthest)."
        case 2: return "two notes stay and one moves \(furthest)."
        default: return "nothing moves."
        }
    }

    // MARK: - Chords

    /// "A7 is A, C♯, E and G", then where the tone tapped is: "The ♭7th is G, two frets below a root."
    static func caption(_ chord: WhichChordQuestion, tone: ChordTone?, preference: NoteSpelling) -> Caption {
        let title = "\(chordName(root: chord.root, quality: chord.quality, preference: preference)) is "
            + list(toneNames(chord, preference: preference))
        guard let tone else { return Caption(title: title, line: "Tap one of its notes to find it and hear it.") }
        let name = note(of: tone, root: chord.root, minor: ProgressionStep(0, chord.quality).isMinorFamily,
                        preference: preference)
        return Caption(title: title, line: "\(capitalised(spoken(tone))) is \(name), \(place(of: tone)).")
    }

    /// Where a tone is from the nearest root: "two frets below a root".
    static func place(of tone: ChordTone) -> String {
        switch tone {
        case .root: "the note it's named after"
        case .second: "two frets above a root"
        case .flatThird: "three frets above a root"
        case .third: "four frets above a root"
        case .fourth: "five frets above a root"
        case .fifth: "seven frets above a root"
        case .flatSeventh: "two frets below a root"
        case .seventh: "one fret below a root"
        }
    }

    /// Over Chord tones by ear's notes: "A7, then one of its notes".
    static func thenOneOfItsNotes(_ chord: WhichChordQuestion, preference: NoteSpelling) -> String {
        "\(chordName(root: chord.root, quality: chord.quality, preference: preference)), then one of its notes"
    }

    /// What a tone feels like over its chord.
    static func feel(of tone: ChordTone) -> String {
        switch tone {
        case .root: "Settled, like home"
        case .second: "Open, just above the root"
        case .flatThird: "Dark, the minor sound"
        case .third: "Bright, the major sound"
        case .fourth: "Leans down to the 3rd"
        case .fifth: "Steady and open"
        case .flatSeventh: "Bluesy, wants to move"
        case .seventh: "Tense, just under the root"
        }
    }

    static func onTheSameRoot(preference: NoteSpelling) -> String {
        "All on the same root, \(preference.name(pitchClass: QuizGuideShapes.root))"
    }

    /// What a kind of chord sounds like.
    static func feel(of kind: ChordGrip.Quality) -> String {
        switch kind {
        case .major: "Bright and settled."
        case .minor: "Darker, and just as settled."
        case .dom7: "Major with an edge. It wants another chord after it."
        case .maj7: "Major, but soft and hazy."
        case .min7: "Minor, but smoother."
        case .sus2: "The 2nd stands in for the 3rd, so it's neither major nor minor."
        case .sus4: "The 4th stands in for the 3rd, and wants to fall to it."
        default: ""
        }
    }

    // MARK: - Scales

    static let withAMajorThird = "With a major 3rd"
    static let withAMinorThird = "With a minor 3rd"

    /// What makes a mode of the scale it's nearest to: "Natural Minor, 6th up".
    static func howToMake(_ mode: GuitarScale) -> String {
        let start = MakeTheModeQuestion.start(of: mode), changes = MakeTheModeQuestion.changes(from: start, to: mode)
        let moves = changes.map { "\(ordinal($0.from.number)) \($0.shift > 0 ? "up" : "down")" }
        return "\(start.displayName), \(list(moves))"
    }

    /// From major, in order, what each mode changes on top of the one before it: "7th down", then "and the 3rd".
    static func addedFromMajor(_ mode: GuitarScale, after last: GuitarScale?) -> String {
        let before = last.map { MakeTheModeQuestion.changes(from: .major, to: $0) } ?? []
        let added = MakeTheModeQuestion.changes(from: .major, to: mode).filter { !before.contains($0) }
        let names = list(added.map { ordinal($0.from.number) })
        return before.isEmpty ? "\(names) down" : "and the \(names)"
    }

    /// "A Dorian", or before the note has moved, "A Natural Minor", over what changes.
    static func caption(_ question: MakeTheModeQuestion, hasMoved: Bool, preference: NoteSpelling) -> Caption {
        let root = noteName(ScaleDegree(number: 1, shift: 0), question, preference: preference)
        return Caption(title: "\(root) \((hasMoved ? question.mode : question.scale).displayName)",
                       line: changeLine(question, preference: preference))
    }

    static let stepsInFrets = "The numbers are the steps from the root, in frets"

    /// A scale's steps, in frets, from its root to the octave: "2 2 1 2 2 2 1".
    static func steps(of scale: GuitarScale) -> String {
        zip(scale.intervals, scale.intervals.dropFirst() + [12]).map { "\($1 - $0)" }.joined(separator: " ")
    }

    static func caption(_ shape: ScaleShape, on neck: QuizNeck, preference: NoteSpelling) -> Caption {
        let root = ScaleSpelling.rootName(shape.root, for: shape.scale, preference: preference)
        return Caption(title: "\(root) \(shape.scale.displayName)",
                       line: "Its most common shape, with the root on the \(QuizGuide.lowest(on: neck)) string.")
    }

    /// What a chord takes from its scale: "4th, 6th and root".
    static func everyOther(_ numeral: Numeral) -> String {
        list(ChordInScaleQuestion.degrees(of: numeral).map { ordinal($0.number) })
    }

    /// Over what Chords in the scale's guide shows: "The IV, D", and what it's made of.
    static func caption(_ question: ChordInScaleQuestion, preference: NoteSpelling) -> Caption {
        Caption(title: capitalised(named(question, preference: preference)),
                line: madeOf(question, preference: preference))
    }

    // MARK: - Progressions

    /// "In G major, the IV is C", over what the neck shows.
    static func caption(_ question: NumbersQuestion, preference: NoteSpelling) -> Caption {
        Caption(title: String(numbersLine(question, preference: preference).dropLast()),
                line: "Tap a chord to hear it after the I. The pattern on the neck is the same in every key.")
    }

    static let withThreeChords = "With three chords"
    static let withFourChords = "With four chords"
}
