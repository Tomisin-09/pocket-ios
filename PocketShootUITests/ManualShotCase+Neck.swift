import XCTest

/// Reading a puzzle's neck, for the shots that answer one: a round's questions are random, so a test works out what a dot is
/// from where it says it is, as a player does.
extension ManualShotCase {
    static let openStrings = ["low E": 40, "A": 45, "D": 50, "G": 55, "B": 59, "high E": 64]

    /// The note at the place a dot's label starts with, as a MIDI number: "A string, fret 3: name this note" is 48.
    func pitch(atPlaceIn label: String) -> Int? {
        let place = label.components(separatedBy: ": ")[0]
        guard let open = Self.openStrings[place.components(separatedBy: " string, ")[0]] else { return nil }
        let fret = place.hasSuffix(", open") ? 0 : place.components(separatedBy: "fret ").last.flatMap { Int($0) }
        return fret.map { open + $0 }
    }
}
