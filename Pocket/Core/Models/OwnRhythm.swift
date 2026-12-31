import Foundation

/// **Yours** (ADR 0431 D3): a bar of the player's own, an eighth at a time. The keys and the guitar play the same one, and each
/// meter keeps its own, by its beats. Pure.
struct OwnRhythm: Equatable, Sendable {

    /// What the chord does on an eighth. A tap moves it on to the next, and round.
    enum Slot: Int, CaseIterable, Sendable {
        case out, played, louder

        var next: Slot { Slot(rawValue: rawValue + 1) ?? .out }

        /// What VoiceOver says.
        var spoken: String {
            switch self {
            case .out: "left out"
            case .played: "played"
            case .louder: "louder"
            }
        }
    }

    /// The bars set so far, by their beats.
    private(set) var bars: [Int: [Slot]] = [:]

    /// The bar in a meter of `beats`: as set, or as it starts.
    func slots(beatsPerBar beats: Int) -> [Slot] { bars[beats] ?? Self.start(beatsPerBar: beats) }

    /// Whether the player has set one in this meter.
    func isSet(beatsPerBar beats: Int) -> Bool { bars[beats] != nil }

    /// The metronome counts 6/8, 7/8 and 12/8 in eighths, and the rest in quarters.
    static func slotsPerBeat(beatsPerBar beats: Int) -> Int {
        let noteValue = TimeSignature.presets.first { $0.beats == beats }?.noteValue ?? (beats > 5 ? 8 : 4)
        return noteValue == 8 ? 1 : 2
    }

    static func slotCount(beatsPerBar beats: Int) -> Int { beats * slotsPerBeat(beatsPerBar: beats) }

    /// Down, down-up, down, down-up, the first one louder; in eighths, all of them, louder on the meter's strong ones.
    static func start(beatsPerBar beats: Int) -> [Slot] {
        let isInEighths = slotsPerBeat(beatsPerBar: beats) == 1
        let meter = TimeSignature.presets.first { $0.beats == beats }
        return (0..<slotCount(beatsPerBar: beats)).map { slot in
            if isInEighths { return meter?.isAccented(beatInBar: slot) == true ? .louder : .played }
            return slot == 0 ? .louder : slot % 4 == 1 ? .out : .played
        }
    }

    /// A strum's slots as these are kept, which is all but its mutes and which way each goes.
    static func slots(of strum: StrumPattern) -> [Slot] {
        strum.slots.map { !$0.isStroke ? .out : $0.accented ? .louder : .played }
    }

    /// A tap on an eighth.
    mutating func tap(_ slot: Int, beatsPerBar beats: Int) {
        var slots = slots(beatsPerBar: beats)
        guard slots.indices.contains(slot) else { return }
        slots[slot] = slots[slot].next
        bars[beats] = slots
    }

    /// The whole bar at once. One of another length is left out.
    mutating func set(_ slots: [Slot], beatsPerBar beats: Int) {
        guard beats > 0, slots.count == Self.slotCount(beatsPerBar: beats) else { return }
        bars[beats] = slots
    }

    /// Down on the beat and up between, as a hand strums eighths. In eighths they alternate through the bar.
    func strikes(beatsPerBar beats: Int) -> [ChordStrike] {
        let perBeat = Self.slotsPerBeat(beatsPerBar: beats)
        return slots(beatsPerBar: beats).enumerated().compactMap { index, slot in
            slot == .out ? nil : ChordStrike(Double(index) / Double(perBeat), index % 2 == 0 ? .strumDown : .strumUp,
                                             loud: slot == .louder)
        }
    }

    /// A bar to begin from, in 4/4.
    enum Start: CaseIterable, Sendable {
        case everyBeat, threeThreeTwo, offTheBeat

        var label: String {
            switch self {
            case .everyBeat: "Every beat"
            case .threeThreeTwo: "3-3-2"
            case .offTheBeat: "Off the beat"
            }
        }

        var slots: [Slot] {
            (0..<OwnRhythm.slotCount(beatsPerBar: 4)).map { slot in
                let isPlayed = switch self {
                case .everyBeat: slot % 2 == 0
                case .threeThreeTwo: [0, 3, 6].contains(slot)
                case .offTheBeat: slot % 2 == 1
                }
                return isPlayed ? .played : .out
            }
        }
    }
}

// MARK: - Kept with the chords

extension OwnRhythm: Codable {

    /// Its bars as numbers, by their beats: `{"4": [2, 0, 1, 1, 1, 0, 1, 1]}`. One of the wrong length for its meter is left
    /// out, and a number that isn't a slot reads as left out, so a file from anywhere gives a bar that can be played.
    init(from decoder: Decoder) throws {
        let kept = try decoder.singleValueContainer().decode([Int: [Int]].self)
        bars = kept
            .filter { ReceivedPracticeLimits.beatsPerBar.contains($0) && $1.count == Self.slotCount(beatsPerBar: $0) }
            .mapValues { $0.map { Slot(rawValue: $0) ?? .out } }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(bars.mapValues { $0.map(\.rawValue) })
    }
}
