import Foundation

/// The two haptics that follow a song (ADR 0441): a tap as it comes to each bar, and a tick as a finger drags over its markers and
/// bars. Both are off until the player asks for them, and **Haptics** stops both with the rest.
extension AppSettings {
    /// Named because `@AppStorage` has a default of its own, and the two have to agree.
    static let hapticsEachBarDefault = false
    static let hapticsWhileDraggingDefault = false

    static var hapticsWhileDragging: Bool { bool(Key.hapticsWhileDragging, default: hapticsWhileDraggingDefault) }
}
