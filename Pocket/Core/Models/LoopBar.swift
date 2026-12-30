import Foundation

/// A bar's second chord (ADR 0372 D1): from `beat` to the end of the bar. `beat` counts from 0, so 2 is
/// beat 3, and is at least 1. `nil` for `chord` rests from there.
struct LoopSplit: Equatable, Hashable, Sendable {
    var beat: Int
    var chord: LoopChord?

    init(beat: Int, chord: LoopChord?) {
        self.beat = max(1, beat)
        self.chord = chord
    }
}

/// One bar of the band's chords (ADR 0372 D1): its chord from beat 1, and a second chord from a later beat,
/// or none. Either can be empty (`nil`), which rests. Pure, so the counting is tested without a clock.
struct LoopBar: Equatable, Hashable, Sendable {
    /// The chord from beat 1; `nil` rests.
    var chord: LoopChord?
    /// The second chord and the beat it starts on; `nil` for a bar of one chord.
    var split: LoopSplit?

    init(_ chord: LoopChord? = nil, split: LoopSplit? = nil) {
        self.chord = chord
        self.split = split
    }

    /// Where a split starts (D2): halfway, rounded up, counted from 0. Beat 3 in 4/4 and 3/4, beat 4 in 5/4
    /// and 6/8, beat 5 in 7/8, beat 2 in 2/4.
    static func splitBeat(beatsPerBar: Int) -> Int { max(1, (max(2, beatsPerBar) + 1) / 2) }

    /// The chord sounding on `beat` (from 0): the second from its beat on. A bar shorter than the split never
    /// reaches it, so the second chord doesn't play there (D2).
    func chord(atBeat beat: Int) -> LoopChord? {
        if let split, beat >= split.beat { return split.chord }
        return chord
    }

    /// The beats of a bar of `beatsPerBar` the chord sounding on `beat` lasts: up to the split, from it, or all of them. Split
    /// into the same chord twice, a bar is one chord.
    func span(ofChordAtBeat beat: Int, beatsPerBar: Int) -> Range<Int> {
        guard let split, split.beat < beatsPerBar, split.chord != chord else { return 0..<max(1, beatsPerBar) }
        return beat < split.beat ? 0..<split.beat : split.beat..<beatsPerBar
    }

    /// The bar's chords in order: one, or two when it's split.
    var chords: [LoopChord?] { split.map { [chord, $0.chord] } ?? [chord] }

    /// Whether anything plays in the bar.
    var hasChord: Bool { chords.contains { $0 != nil } }

    /// What the strip says: *G*, *G | C*, *– | C*; `nil` for an empty bar of one chord.
    var name: String? {
        guard let split else { return chord?.name }
        return "\(chord?.name ?? "–") | \(split.chord?.name ?? "–")"
    }

    /// What VoiceOver says: *G*, *G, then C from beat 3*, *no chord*.
    var spoken: String {
        let first = chord?.name ?? "no chord"
        guard let split else { return first }
        return "\(first), then \(split.chord?.name ?? "no chord") from beat \(split.beat + 1)"
    }

    /// The bar with each of its chords changed by `transform`, empty ones left empty.
    func mapChords(_ transform: (LoopChord) -> LoopChord) -> LoopBar {
        LoopBar(chord.map(transform), split: split.map { LoopSplit(beat: $0.beat, chord: $0.chord.map(transform)) })
    }
}

// MARK: - Kept as an app setting

extension LoopSplit: Codable {
    private enum CodingKeys: String, CodingKey { case beat, chord }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(beat: try container.decode(Int.self, forKey: .beat),
                  chord: try container.decodeIfPresent(LoopChord.self, forKey: .chord))
    }
}

extension LoopBar: Codable {
    private enum CodingKeys: String, CodingKey { case chord, split, letter }

    /// The bar as written since ADR 0372, `{chord, split}`, or as ADR 0358 kept it, a chord alone (D8), so
    /// chords and presets saved before still read.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if container.contains(.letter) {
            self.init(try LoopChord(from: decoder))
            return
        }
        self.init(try container.decodeIfPresent(LoopChord.self, forKey: .chord),
                  split: try container.decodeIfPresent(LoopSplit.self, forKey: .split))
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(chord, forKey: .chord)
        try container.encodeIfPresent(split, forKey: .split)
    }
}
