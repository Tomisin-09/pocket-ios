import Foundation

/// The strings a puzzle asks on (ADR 0434 D1), kept in its settings and its questions by the raw values a Triads run
/// already stores.
extension TriadStrings: Codable {
    /// The sets of three strings a neck has: all of them on a guitar, and only the A, D and G on a bass (ADR 0378 D12).
    static func on(_ neck: QuizNeck) -> [TriadStrings] {
        allCases.filter { set in
            set.strings.allSatisfy { neck.spot(playedAt: NeckSpot(string: $0, fret: 0)) != nil }
        }
    }

    /// The three strings as this neck numbers them, low to high; none where it hasn't got them.
    func strings(on neck: QuizNeck) -> [Int] {
        strings.compactMap { neck.spot(playedAt: NeckSpot(string: $0, fret: 0))?.string }
    }

    /// The set these notes are on, as the neck numbers its strings.
    static func of(_ notes: [NeckSpot], on neck: QuizNeck) -> TriadStrings? {
        on(neck).first { $0.strings(on: neck) == notes.map(\.string) }
    }
}

extension TriadShape {
    /// The shape's notes on a puzzle's neck, low string to high.
    func notes(on neck: QuizNeck) -> [NeckSpot] {
        zip(strings, frets).compactMap { neck.spot(playedAt: NeckSpot(string: $0, fret: $1)) }
    }
}

/// The strings Triads asks on (ADR 0434 D1): any of the three sets, and never none.
struct TriadStringSets: Equatable, Hashable, Sendable {
    /// From the highest strings down, each once.
    let sets: [TriadStrings]

    /// `nil` when it holds none.
    init?(_ sets: some Sequence<TriadStrings>) {
        let picked = Set(sets)
        guard !picked.isEmpty else { return nil }
        self.init(checked: TriadStrings.allCases.filter(picked.contains))
    }

    private init(checked sets: [TriadStrings]) { self.sets = sets }

    static let all = TriadStringSets(checked: TriadStrings.allCases)

    func contains(_ set: TriadStrings) -> Bool { sets.contains(set) }

    /// With one set turned on or off; `nil` where that would leave none.
    func flipping(_ set: TriadStrings) -> TriadStringSets? {
        TriadStringSets(contains(set) ? sets.filter { $0 != set } : sets + [set])
    }

    /// Those a neck has, or all it has where it has none of them: a bass has one, whatever's picked on the guitar.
    func on(_ neck: QuizNeck) -> [TriadStrings] {
        let has = TriadStrings.on(neck), picked = has.filter(contains)
        return picked.isEmpty ? has : picked
    }
}

/// Kept as the sets' own raw values, those this build doesn't know left out.
extension TriadStringSets: Codable {
    init(from decoder: Decoder) throws {
        let kept = try decoder.singleValueContainer().decode([String].self).compactMap(TriadStrings.init(rawValue:))
        guard let sets = TriadStringSets(kept) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "No strings this build knows"))
        }
        self = sets
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(sets.map(\.rawValue))
    }
}

/// Which way Triads asks (ADR 0434 D1): the shape shows and the player names its inversion, or the inversion is named and
/// the player finds the shape, or both mixed.
enum TriadsAsk: String, CaseIterable, Codable, Sendable {
    case both, name, find

    /// The ways a question may ask.
    var ways: [TriadQuestion.AsksFor] {
        switch self {
        case .both: [.name, .find]
        case .name: [.name]
        case .find: [.find]
        }
    }
}
