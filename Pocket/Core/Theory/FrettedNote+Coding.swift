import Foundation

// How a note on the neck is written in the piece JSON (ADR 0227 D9). `PieceLabel` writes the answer around it;
// split out for file length.

/// A note's keys: `string` and `fret` always, `bend`, `vibrato` and `leadIn` only when set, so an unmarked
/// note is written exactly as 0225 wrote it.
///
/// **A released bend keeps its size under `release`, not `bend`** (ADR 0288 D3), and a pre-bend adds
/// `preBend`. An older build drops keys it doesn't know, so it reads `7b9r7` as fret 7, the note it lands
/// on, and `7pb9` as `7b9`, the right pitch with the wrong motion. Writing a release under `bend` would have
/// had it name fret 9.
///
/// **A quarter-step bend is `quarterBend`, not a size of `bend`** (ADR 0420 D5), and a slide off the end is
/// `slideOff`. An older build drops both and keeps the fret, which is the note either one is named by.
extension FrettedNote: Codable {
    private enum CodingKeys: String, CodingKey {
        case string, fret, bend, release, preBend, quarterBend, vibrato, leadIn, slideOff
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        string = try container.decode(Int.self, forKey: .string)
        fret = try container.decode(Int.self, forKey: .fret)
        let bend = try container.decodeIfPresent(Int.self, forKey: .bend) ?? 0
        let release = try container.decodeIfPresent(Int.self, forKey: .release) ?? 0
        // `bend` first, the key every build reads, so this build and an older one agree on a note that has
        // both. Nothing writes both.
        if bend > 0, Self.bends.contains(bend) {
            self.bend = bend
        } else if release > 0, Self.bends.contains(release) {
            self.bend = release
            releases = true
        }
        let preBend = try container.decodeIfPresent(Bool.self, forKey: .preBend) ?? false
        preBent = preBend && self.bend > 0
        let quarterBend = try container.decodeIfPresent(Bool.self, forKey: .quarterBend) ?? false
        self.quarterBend = quarterBend && self.bend == 0
        vibrato = try container.decodeIfPresent(Bool.self, forKey: .vibrato) ?? false
        // A lead-in this build can't read, or one that can't be played into this fret, reads as none.
        let leadIn = (try? container.decodeIfPresent(LeadIn.self, forKey: .leadIn)) ?? nil
        self.leadIn = leadIn?.direction(into: fret) == nil ? nil : leadIn
        // A way off this build doesn't know, or one off an open string, reads as none.
        let slideOff = try container.decodeIfPresent(String.self, forKey: .slideOff)
        self.slideOff = canSlideOff ? slideOff.flatMap(SlideOff.init(rawValue:)) : nil
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(string, forKey: .string)
        try container.encode(fret, forKey: .fret)
        if bend != 0 {
            try container.encode(bend, forKey: releases ? .release : .bend)
            if preBent { try container.encode(preBent, forKey: .preBend) }
        } else if quarterBend {
            try container.encode(quarterBend, forKey: .quarterBend)
        }
        if vibrato { try container.encode(vibrato, forKey: .vibrato) }
        try container.encodeIfPresent(leadIn, forKey: .leadIn)
        try container.encodeIfPresent(slideOff?.rawValue, forKey: .slideOff)
    }
}

/// `{"from": 11, "join": "legato"}`, or `{"from": "below", "join": "slide"}` for a slide in from nowhere.
extension LeadIn: Codable {
    private enum CodingKeys: String, CodingKey {
        case from, join
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        guard let join = Join(rawValue: try container.decode(String.self, forKey: .join)) else {
            throw DecodingError.dataCorruptedError(forKey: .join, in: container, debugDescription: "Unknown join.")
        }
        self.join = join
        if let fret = try? container.decode(Int.self, forKey: .from) {
            from = .fret(fret)
        } else {
            switch try container.decode(String.self, forKey: .from) {
            case "below": from = .below
            case "above": from = .above
            default: throw DecodingError.dataCorruptedError(forKey: .from, in: container,
                                                            debugDescription: "Unknown start.")
            }
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch from {
        case .fret(let fret): try container.encode(fret, forKey: .from)
        case .below: try container.encode("below", forKey: .from)
        case .above: try container.encode("above", forKey: .from)
        }
        try container.encode(join.rawValue, forKey: .join)
    }
}
