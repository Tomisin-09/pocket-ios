import Foundation

/// The drill's own notes under its run, as the player set them (ADR 0416): on or off, and the level. Kept with the
/// exercise, in its band. There is nothing to choose: they're the drill's, on the recorded guitar. Pure.
struct NotesSettings: Equatable, Sendable {

    /// Off until the player turns it on.
    var isOn = false
    /// Its level in the mix, 0 to 1.
    var level: Float = Self.defaultLevel

    static let defaultLevel: Float = 0.8
}
