import Foundation

/// Which kinds of chord a chord puzzle asks about (ADR 0378 D2): each on or off, the suspended two among them,
/// and never none (ADR 0404 D5).
struct ChordKinds: Equatable, Hashable, Sendable {
    /// In the order the sheets and the answers show them, each once.
    let qualities: [ChordGrip.Quality]

    /// Every kind the puzzles can ask about.
    static let asked: [ChordGrip.Quality] = [.major, .minor, .dom7, .maj7, .min7, .sus2, .sus4]

    /// `nil` when none of them is a kind the puzzles ask about.
    init?(_ qualities: some Sequence<ChordGrip.Quality>) {
        let picked = Set(qualities)
        let kept = Self.asked.filter(picked.contains)
        guard !kept.isEmpty else { return nil }
        self.qualities = kept
    }

    private init(checked qualities: [ChordGrip.Quality]) { self.qualities = qualities }

    static let majorAndMinor = ChordKinds(checked: [.major, .minor])
    static let sevenths = ChordKinds(checked: [.dom7, .maj7, .min7])
    static let suspended = ChordKinds(checked: [.sus2, .sus4])
    /// Major, minor and the three sevenths: where the two chord-tone puzzles start.
    static let allFive = ChordKinds(checked: [.major, .minor, .dom7, .maj7, .min7])
    static let all = ChordKinds(checked: asked)

    func contains(_ kind: ChordGrip.Quality) -> Bool { qualities.contains(kind) }

    /// The set with one kind turned on or off; `nil` where that would leave none.
    func flipping(_ kind: ChordGrip.Quality) -> ChordKinds? {
        ChordKinds(contains(kind) ? qualities.filter { $0 != kind } : qualities + [kind])
    }
}

/// Kept as the kinds' own raw values. The three sets an earlier build had keep the words it wrote for them, so
/// what it kept reads back and it can still read what this one writes.
extension ChordKinds: Codable {
    private static let words: [String: ChordKinds] = ["majorAndMinor": .majorAndMinor, "sevenths": .sevenths,
                                                      "allFive": .allFive]

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let qualities: [ChordGrip.Quality]
        if let word = try? container.decode(String.self) {
            qualities = Self.words[word]?.qualities ?? []
        } else {
            qualities = try container.decode([String].self).compactMap(ChordGrip.Quality.init(rawValue:))
        }
        guard let kinds = ChordKinds(qualities) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "No kind of chord a puzzle asks about"))
        }
        self = kinds
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        if let word = Self.words.first(where: { $0.value == self })?.key {
            try container.encode(word)
        } else {
            try container.encode(qualities.map(\.rawValue))
        }
    }
}
