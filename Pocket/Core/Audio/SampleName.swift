#if DEBUG
import Foundation

/// A recording's file name, read the way the recording brief writes it (ADR 0327).
///
/// The brief names every file it asks for: `kick_m_2.wav` is the second medium kick, `bb2_s.wav` the
/// soft B♭2, `mute_up_1.wav` the first muted up-strum, `keys_fs3_h.wav` the hard F♯3 on keys. The
/// 2026-12-05 brief added the clap and the shaker to the kit, and ADR 0425 its two toms. The name is the
/// only thing that says which note or drum a file is, so a wrong one puts a note out of tune or a hit on
/// the wrong drum. Reading it here, and saying when a name isn't one of the brief's, is how the audition
/// path checks that before a session's worth of files is built on it.
///
/// Pure Foundation: no audio, so the whole table is unit-tested.
struct SampleName: Equatable, Sendable {

    /// How hard the hit was played: the brief's `s`, `m` and `h`.
    enum Layer: String, CaseIterable, Comparable, Sendable {
        case soft = "s", medium = "m", hard = "h"

        static func < (lhs: Layer, rhs: Layer) -> Bool { lhs.rank < rhs.rank }

        private var rank: Int {
            switch self {
            case .soft: 0
            case .medium: 1
            case .hard: 2
            }
        }

        var label: String {
            switch self {
            case .soft: "soft"
            case .medium: "medium"
            case .hard: "hard"
            }
        }
    }

    /// What the file is.
    enum Kind: Equatable, Sendable {
        /// One of the brief's kit pieces, by its name in the brief (`hat_closed`).
        case drum(String)
        /// A single guitar note, as a MIDI note number (`g3` is 55).
        case note(Int)
        /// A single keys note, as a MIDI note number (`keys_c4` is 60). Its own kind, so a keys note
        /// and a guitar note at the same pitch are two sounds, not one.
        case keys(Int)
        /// A muted strum, `down` or `up`.
        case mute(String)
        /// Not a name the brief uses.
        case unknown
    }

    /// The kit pieces in the brief's order, which is the order the audition lists them in.
    static let drumOrder = ["kick", "kick_jazz", "snare", "xstick", "hat_closed", "hat_open", "hat_foot", "ride",
                            "ride_bell", "crash", "clap", "shaker", "tom_high", "tom_low"]

    /// The kit pieces the brief asks for, by the name its files carry. The kit has two kicks (ADR 0357):
    /// `kick` for the rock side's grooves and `kick_jazz` for swing, bossa and the jazz waltz.
    static let drumPieces: [String: String] = [
        "kick": "Kick",
        "kick_jazz": "Kick, jazz",
        "snare": "Snare",
        "xstick": "Cross-stick",
        "hat_closed": "Hi-hat, closed",
        "hat_open": "Hi-hat, open",
        "hat_foot": "Hi-hat, foot",
        "ride": "Ride",
        "ride_bell": "Ride bell",
        "crash": "Crash",
        "clap": "Clap",
        "shaker": "Shaker",
        "tom_high": "Tom, high",
        "tom_low": "Tom, low"
    ]

    /// The file name without its extension, lower-cased.
    let stem: String
    /// The file name without its extension, as it was written: an unknown name's title, so the heading
    /// can be matched to the file.
    private let writtenStem: String
    let kind: Kind
    /// `nil` for a muted strum (the brief records one level) and for an unknown name.
    let layer: Layer?
    /// The take number, for the names that carry one (drums and muted strums).
    let take: Int?

    init(fileName: String) {
        writtenStem = (fileName as NSString).deletingPathExtension
        let stem = writtenStem.lowercased()
        self.stem = stem
        let parts = stem.split(separator: "_", omittingEmptySubsequences: false).map(String.init)
        let parsed = Self.note(parts) ?? Self.keys(parts) ?? Self.drum(parts) ?? Self.mute(parts)
        kind = parsed?.kind ?? .unknown
        layer = parsed?.layer
        take = parsed?.take
    }

    /// What files of the same sound share: the drum, the note, the strum's direction, or for an
    /// unknown name the whole stem, so it stands alone.
    var piece: String {
        switch kind {
        case .drum(let name): name
        case .note(let midi): "note-\(midi)"
        case .keys(let midi): "keys-\(midi)"
        case .mute(let direction): "mute_\(direction)"
        case .unknown: stem
        }
    }

    /// The piece as a person reads it: *Hi-hat, closed*, *B♭2*, *Keys, F♯3*, *Muted strum, up*.
    var title: String {
        switch kind {
        case .drum(let name): Self.drumPieces[name] ?? name
        case .note(let midi): Self.noteName(midi)
        case .keys(let midi): "Keys, \(Self.noteName(midi))"
        case .mute(let direction): "Muted strum, \(direction)"
        case .unknown: writtenStem
        }
    }

    /// The note's frequency at A = 440, or `nil` for anything that isn't a note.
    var expectedFrequency: Double? {
        switch kind {
        case .note(let midi), .keys(let midi): 440 * pow(2, Double(midi - 69) / 12)
        case .drum, .mute, .unknown: nil
        }
    }

    var isBriefName: Bool { kind != .unknown }

    // MARK: - Parsing

    private struct Parsed {
        let kind: Kind
        let layer: Layer?
        let take: Int?
    }

    /// `g3_m`, `bb2_s`, `cs4_h`: a note, then its layer.
    private static func note(_ parts: [String]) -> Parsed? {
        guard parts.count == 2, let layer = Layer(rawValue: parts[1]),
              let midi = midiNumber(parts[0]) else { return nil }
        return Parsed(kind: .note(midi), layer: layer, take: nil)
    }

    /// `keys_c2_m`, `keys_fs3_h`: `keys`, a note, then its layer.
    private static func keys(_ parts: [String]) -> Parsed? {
        guard parts.count == 3, parts[0] == "keys", let layer = Layer(rawValue: parts[2]),
              let midi = midiNumber(parts[1]) else { return nil }
        return Parsed(kind: .keys(midi), layer: layer, take: nil)
    }

    /// `kick_m_1`, `hat_closed_s_3`: a kit piece, its layer, its take.
    private static func drum(_ parts: [String]) -> Parsed? {
        guard parts.count >= 3, let take = takeNumber(parts[parts.count - 1]),
              let layer = Layer(rawValue: parts[parts.count - 2]) else { return nil }
        let piece = parts[..<(parts.count - 2)].joined(separator: "_")
        guard drumPieces[piece] != nil else { return nil }
        return Parsed(kind: .drum(piece), layer: layer, take: take)
    }

    /// `mute_down_1`, `mute_up_2`.
    private static func mute(_ parts: [String]) -> Parsed? {
        guard parts.count == 3, parts[0] == "mute", ["down", "up"].contains(parts[1]),
              let take = takeNumber(parts[2]) else { return nil }
        return Parsed(kind: .mute(parts[1]), layer: nil, take: take)
    }

    private static func takeNumber(_ text: String) -> Int? {
        guard !text.isEmpty, text.allSatisfy(\.isASCII), let number = Int(text), number > 0 else { return nil }
        return number
    }

    /// The brief's note spelling: a letter, `b` for flat or `s` for sharp, an octave digit.
    /// Middle C is `c4` (MIDI 60).
    static func midiNumber(_ text: String) -> Int? {
        let characters = Array(text)
        guard (2...3).contains(characters.count),
              let letter = characters.first, let natural = naturals[letter],
              let octaveCharacter = characters.last, let octave = octaveCharacter.wholeNumberValue,
              octaveCharacter.isASCII else { return nil }
        var offset = 0
        if characters.count == 3 {
            switch characters[1] {
            case "b": offset = -1
            case "s": offset = 1
            default: return nil
            }
        }
        return (octave + 1) * 12 + natural + offset
    }

    private static let naturals: [Character: Int] = ["c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11]

    /// *G3*, *B♭2*, *C♯4*: flats for the black keys the brief spells with `b`, sharps for the rest.
    static func noteName(_ midi: Int) -> String {
        let names = ["C", "C♯", "D", "E♭", "E", "F", "F♯", "G", "A♭", "A", "B♭", "B"]
        let pitchClass = ((midi % 12) + 12) % 12
        return "\(names[pitchClass])\(midi / 12 - 1)"
    }
}
#endif
