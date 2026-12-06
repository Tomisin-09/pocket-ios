import Foundation

/// The editors' **Names** switch (ADR 0336 D7): whether an empty spot on the guitar neck carries its note
/// name. Built as the ADR proposed, for Tomisin to confirm: one switch for the three editors, on by
/// default. The default and the scope are one constant each, so either changes in a line.
extension AppSettings {

    /// Names on until the player turns them off, so Name the notes reads as it did on the dot grid.
    static let neckShowsNamesDefault = true

    /// Whether the three editors share the switch. Shared: turning names off in Name the notes turns them
    /// off in the tab writer and Draw your own too. `false` gives each editor its own, under its voice's id.
    static let neckNamesShared = true

    /// The key the switch is kept under, for the editor speaking with `voice`.
    static func neckShowsNamesKey(for voice: NeckEditorVoice) -> String {
        neckNamesShared ? Key.neckShowsNames : "\(Key.neckShowsNames).\(voice.id)"
    }

    /// Clear it, both ways it can be kept, beside `resetChordPickerPages` and for its reason: called once at
    /// launch under `-uiTesting` and nowhere else, so a test that turns names off doesn't leave the next
    /// test's neck without them.
    static func resetNeckNames(store: UserDefaults = .standard) {
        store.removeObject(forKey: Key.neckShowsNames)
        for voice in [NeckEditorVoice.naming, .writing, .drawing] {
            store.removeObject(forKey: "\(Key.neckShowsNames).\(voice.id)")
        }
    }

    /// Where Draw your own keeps the guide it opens on (ADR 0337 D6): the scales' canvas and the arpeggios'
    /// each keep their own, since each lists its own, so tracing a Minor 7 arpeggio doesn't turn the scales'
    /// Minor Pentatonic off. `""` is off.
    static func drawGuideKey(arpeggios: Bool) -> String {
        arpeggios ? Key.drawGuideArpeggio : Key.drawGuideScale
    }

    /// Clear the guides and their key, for the Names switch's reason: called once at launch under `-uiTesting`
    /// and nowhere else, so a test that picks a guide doesn't open every later test's Draw your own on it.
    static func resetDrawGuide(store: UserDefaults = .standard) {
        for key in [Key.drawGuideScale, Key.drawGuideArpeggio, Key.drawGuideRoot] {
            store.removeObject(forKey: key)
        }
    }
}
