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
