import Foundation

/// Count the notes' preferences (ADR 0225): whether the tap rows show the song's beats, how many notes Name
/// the notes plays for one tap (ADR 0227 D2), and whether it plays them round and round (ADR 0373).
///
/// Its own file because `AppSettings.swift` sits on SwiftLint's 400-line cap. The **key stays in
/// `AppSettings.Key`**, one alphabet of every key the app has written.
extension AppSettings {

    /// **Off.** Notes lead and beats are optional: the count and where the dots land carry the screen,
    /// and the grid they'd be drawn against can be wrong (one tempo per song, ADR 0154).
    ///
    /// Named rather than written as a literal at each `@AppStorage`, because the value an `@AppStorage`
    /// declares is what SwiftUI uses for an unset key and it does **not** consult the accessor below.
    static let countShowsBeatsDefault = false

    /// Whether Count the notes draws beat lines and a per-beat split. Remembered across loops and launches.
    static var countShowsBeats: Bool { bool(Key.countShowsBeats, default: countShowsBeatsDefault) }

    /// How many notes a tap in Name the notes plays, ending on the one being named, remembered across
    /// loops and launches. **Three**: the note and the two before it, enough to hear how the line arrived
    /// at it; one is the note alone, as the sheet first played it, and 0 is *Up to the note*
    /// (`NamingStrip.upToTheNote`, ADR 0300). Named for the reason `countShowsBeatsDefault` is, and
    /// clamped where it's used (`NamingStrip.phrase`).
    static let namingPhraseNotesDefault = 3

    /// **Off.** Repeat in Name the notes (ADR 0373 D1) plays the note being named round and round once it's
    /// switched on, and stays on between visits, as *Hear 3 notes* stays as set. Named for the reason
    /// `countShowsBeatsDefault` is.
    static let namingRepeatDefault = false

    /// Switch Repeat back off, beside `resetNeckNames` and for its reason: called once at launch under
    /// `-uiTesting` and nowhere else, so a test that turns it on doesn't open every later test's naming
    /// sheet repeating.
    static func resetNamingRepeat(store: UserDefaults = .standard) {
        store.removeObject(forKey: Key.namingRepeat)
    }
}
