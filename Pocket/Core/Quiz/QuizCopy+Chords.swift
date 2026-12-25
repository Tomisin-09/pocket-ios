import Foundation

/// What Which chord? and Numbers in a key say (ADR 0379 D5, D6): their titles, chips, answers, rows and
/// sheets.
extension QuizCopy {
    // MARK: - Which chord?

    static let whichChordTitle = "Which chord?"
    static let kindsHeading = "Kinds"

    // MARK: - The kinds (ADR 0404 D5)

    /// Kinds the sheet picks with one tap, and what VoiceOver says for them.
    struct KindPick: Equatable, Sendable {
        let kinds: ChordKinds
        let text: String
        let spoken: String
    }

    static let kindPicks = [
        KindPick(kinds: .majorAndMinor, text: "Major, minor", spoken: "Major and minor"),
        KindPick(kinds: .sevenths, text: "Sevenths", spoken: "Sevenths"),
        KindPick(kinds: .suspended, text: "Suspended", spoken: "Suspended"),
        KindPick(kinds: .all, text: "All", spoken: "Every kind")
    ]

    /// The kinds as a row says them: a quick pick's words, up to three by name, or how many.
    static func label(_ kinds: ChordKinds) -> String {
        if kinds == .all { return "All seven kinds" }
        if kinds == .allFive { return "Major, minor and sevenths" }
        if let pick = kindPicks.first(where: { $0.kinds == kinds }) { return pick.spoken }
        guard kinds.qualities.count <= 3 else { return "\(kinds.qualities.count) kinds" }
        return capitalised(list(kinds.qualities.map(kindWord)))
    }

    /// What a suspended chord's 2nd or 4th does (ADR 0404 D5): "Asus4: the 4th stands in for the 3rd, and wants
    /// to fall to it." `nil` for the rest.
    static func suspendedLine(root: Int, quality: ChordGrip.Quality, preference: NoteSpelling) -> String? {
        let name = chordName(root: root, quality: quality, preference: preference)
        switch quality {
        case .sus2: return "\(name): the 2nd stands in for the 3rd, so it's neither major nor minor."
        case .sus4: return "\(name): the 4th stands in for the 3rd, and wants to fall to it."
        default: return nil
        }
    }

    /// The play button's caption: "Hear it · picked, then strummed".
    static func playCaption(_ plays: ChordPlays) -> String { "Hear it · \(playsWords(plays))" }

    static func playsWords(_ plays: ChordPlays) -> String {
        switch plays {
        case .strummed: "strummed"
        case .picked: "picked"
        case .both: "picked, then strummed"
        }
    }

    /// *How it plays*: the segment, and what VoiceOver says for it.
    static func segment(_ plays: ChordPlays) -> (text: String, spoken: String) {
        switch plays {
        case .strummed: ("Strummed", "Strummed")
        case .picked: ("Picked", "Picked")
        case .both: ("Both", "Picked, then strummed")
        }
    }

    /// A kind's chip: its name over its tones, "Minor" over "R ♭3 5".
    static func kindChip(_ kind: ChordGrip.Quality) -> (name: String, tones: String) {
        let tones = ChordTone.of(kind).map(mark).joined(separator: " ")
        switch kind {
        case .major: return ("Major", tones)
        case .minor: return ("Minor", tones)
        case .dom7: return ("7", tones)
        case .maj7: return ("maj7", tones)
        case .min7: return ("m7", tones)
        default: return (kind.nameSuffix, tones)
        }
    }

    /// A kind in words: "major", "minor", "dominant 7th", "major 7th", "minor 7th", "sus2", "sus4".
    static func kindWord(_ kind: ChordGrip.Quality) -> String {
        switch kind {
        case .major: "major"
        case .minor: "minor"
        case .dom7: "dominant 7th"
        case .maj7: "major 7th"
        case .min7: "minor 7th"
        default: kind.nameSuffix
        }
    }

    /// "Minor", or "It's a dominant 7th".
    static func headline(_ kind: ChordGrip.Quality, right: Bool) -> String {
        if right { return capitalised(kindWord(kind)) }
        return kind == .major || kind == .minor ? "It's \(kindWord(kind))" : "It's a \(kindWord(kind))"
    }

    /// The chord and its notes: "Am: A, C and E."
    static func chordLine(_ question: WhichChordQuestion, preference: NoteSpelling) -> String {
        let name = chordName(root: question.root, quality: question.quality, preference: preference)
        return "\(name): \(list(toneNames(question, preference: preference)))."
    }

    /// The chord's notes, root first, spelled from the root.
    static func toneNames(_ question: WhichChordQuestion, preference: NoteSpelling) -> [String] {
        let minor = ProgressionStep(0, question.quality).isMinorFamily
        return question.tones.map { note(of: $0, root: question.root, minor: minor, preference: preference) }
    }

    /// Under the tones: "Tap a kind to hear it on A."
    static func tapAKind(_ question: WhichChordQuestion, preference: NoteSpelling) -> String {
        let minor = ProgressionStep(0, question.quality).isMinorFamily
        return "Tap a kind to hear it on \(note(of: .root, root: question.root, minor: minor, preference: preference))."
    }

    // MARK: - Numbers in a key

    static func numbersTitle(_ question: NumbersQuestion) -> String {
        question.asksFor == .chord ? "Name the chord" : "Name the number"
    }

    /// A number as a chip or tile reads it: "I", "ii", "IV".
    static func numeral(_ numeral: Numeral) -> String { numeral.step.numeral }

    /// A number's chord in the key: "A", "F♯m".
    static func chord(_ numeral: Numeral, in question: NumbersQuestion, preference: NoteSpelling) -> String {
        question.progressionKey.chordName(of: numeral.step, preference: preference)
    }

    /// "A", or "It's A"; "IV", or "It's the IV".
    static func headline(_ question: NumbersQuestion, right: Bool, preference: NoteSpelling) -> String {
        switch question.asksFor {
        case .chord:
            let name = chord(question.numeral, in: question, preference: preference)
            return right ? name : "It's \(name)"
        case .number:
            let number = numeral(question.numeral)
            return right ? number : "It's the \(number)"
        }
    }

    /// "In E major, the IV is A."
    static func numbersLine(_ question: NumbersQuestion, preference: NoteSpelling) -> String {
        "\(inKey(question.progressionKey, preference: preference)), the \(numeral(question.numeral)) is "
            + "\(chord(question.numeral, in: question, preference: preference))."
    }

    /// Over the key's six chords: "The chords of E major".
    static func keyChordsCaption(_ question: NumbersQuestion, preference: NoteSpelling) -> String {
        "The chords of \(keyName(question.key, preference: preference))"
    }

    static let majorAndMinorNumbers = "I, IV and V are major; ii, iii and vi are minor."

    /// What VoiceOver says for one of the six: "IV, A: play it".
    static func keyChordSpoken(_ numeral: Numeral, in question: NumbersQuestion, preference: NoteSpelling) -> String {
        "\(Self.numeral(numeral)), \(chord(numeral, in: question, preference: preference)): play it"
    }

    static let numbersHeading = "Numbers"
    static let keysHeading = "Keys"

    static func label(_ numbers: NumberSet) -> String {
        switch numbers {
        case .oneFourFive: "I, IV and V"
        case .addTheSix: "Add the vi"
        case .allSix: "All six"
        }
    }

    /// *Keys*: the segment, and what VoiceOver says for it.
    static func segment(_ keys: NumberKeys) -> (text: String, spoken: String) {
        switch keys {
        case .common: ("Common keys", "Common keys: C, G, D, A, E and F")
        case .all: ("All twelve", "All twelve keys")
        }
    }

    /// *Ask for*: the segment, and what VoiceOver says for it.
    static func segment(_ asks: NumbersAsk) -> (text: String, spoken: String) {
        switch asks {
        case .both: ("Both ways", "Ask both ways")
        case .chord: ("The chord", "Give the number, ask for the chord")
        case .number: ("The number", "Give the chord, ask for the number")
        }
    }

    static func valueWord(_ keys: NumberKeys) -> String { keys == .all ? "all twelve keys" : "common keys" }
}
