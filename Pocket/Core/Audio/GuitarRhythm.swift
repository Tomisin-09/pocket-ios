import Foundation

/// What plays the chords (ADR 0362 D1): the keys or the guitar, one at a time. Pure.
enum ChordSound: String, CaseIterable, Identifiable, Codable, Sendable {
    case keys, guitar

    var id: String { rawValue }

    var label: String {
        switch self {
        case .keys: "Keys"
        case .guitar: "Guitar"
        }
    }
}

/// How the guitar plays (ADR 0362 D2): one of the keys' comp rhythms, each strike a down-strum, or one
/// of the app's strum patterns (ADR 0071). Folk is the default. Pure.
///
/// Boom-chick and Syncopated are built on the muted strum, and the page doesn't offer them: Tomisin heard
/// the muted strums and they don't sound right yet (D7). The guitar can play them, and its tests do.
enum GuitarRhythm: String, CaseIterable, Identifiable, Codable, Sendable {
    case onOne, twoFeel, charleston, push, mix
    case folk, downUp, reggae, boomChick, syncopated

    static let `default` = GuitarRhythm.folk
    static let comps: [GuitarRhythm] = [.onOne, .twoFeel, .charleston, .push, .mix]
    /// The strums the page offers: the app's patterns with no muted strum.
    static let strums: [GuitarRhythm] = [.folk, .downUp, .reggae]

    var id: String { rawValue }

    /// The comp rhythm this plays, as the keys would; `nil` for a strum.
    var comp: ChordRhythm? {
        switch self {
        case .onOne: .onOne
        case .twoFeel: .twoFeel
        case .charleston: .charleston
        case .push: .push
        case .mix: .mix
        case .folk, .downUp, .reggae, .boomChick, .syncopated: nil
        }
    }

    /// The strum pattern this plays, a bar of eighths in 4/4; `nil` for a comp rhythm.
    var pattern: StrumPattern? {
        switch self {
        case .onOne, .twoFeel, .charleston, .push, .mix: nil
        case .folk: .folk
        case .downUp: .downUpEighths
        case .reggae: .offbeatUps
        case .boomChick: .boomChick
        case .syncopated: .syncopatedMute
        }
    }

    /// The level its strokes play at. Reggae's only strokes are ups across the top three strings, each
    /// 6 dB under a down-strum's, so it is turned up 9 dB to sit about as loud as the other rhythms.
    var level: Float { self == .reggae ? Float(pow(10, 9.0 / 20)) : 1 }

    var label: String {
        switch self {
        case .folk: "Folk"
        case .downUp: "Down-up"
        case .reggae: "Reggae"
        case .boomChick: "Boom-chick"
        case .syncopated: "Syncopated"
        case .onOne, .twoFeel, .charleston, .push, .mix: comp?.label ?? ""
        }
    }

    /// A strum's bar written out: D down, U up, x muted, – a rest, > before an accented stroke.
    var strokes: String? {
        pattern.map { pattern in
            pattern.slots.map { slot in
                let stroke = switch slot.direction {
                case .down: "D"
                case .up: "U"
                case .mute: "x"
                case .rest: "–"
                }
                return slot.accented ? ">" + stroke : stroke
            }
            .joined(separator: " ")
        }
    }

    /// What the symbols in `strokes` mean, only those it uses: Boom-chick's is "D is down, x a muted strum".
    var legend: String? {
        guard let written = strokes else { return nil }
        let meanings: [(symbol: String, meaning: String)] = [
            ("D", "down"), ("U", "up"), ("–", "a rest"), ("x", "a muted strum"), (">", "an accent")
        ].filter { written.contains($0.symbol) }
        guard let first = meanings.first else { return nil }
        return (["\(first.symbol) is \(first.meaning)"] + meanings.dropFirst().map { "\($0.symbol) \($0.meaning)" })
            .joined(separator: ", ")
    }
}
