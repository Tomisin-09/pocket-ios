import Foundation

/// The chord picker's remembered page (ADR 0335 D3): *Add* opens on the page a chord was last picked from.
extension AppSettings {

    /// The key a neck's page is kept under. Guitar and bass apart, because they have different pages: a
    /// bass drill's *Bass shapes* means nothing to a guitar one, and a guitar's *Shells* nothing to bass.
    static func chordPickerPageKey(for instrument: Instrument) -> String {
        switch instrument {
        case .guitar: Key.chordPickerPageGuitar
        case .bass: Key.chordPickerPageBass
        }
    }

    /// Clear both, beside `resetReferencesLayout` and for its reason: called once at launch under
    /// `-uiTesting` and nowhere else, so a test that picks a shell doesn't leave the next test's *Add*
    /// opening on Shells.
    static func resetChordPickerPages(store: UserDefaults = .standard) {
        for instrument in Instrument.allCases {
            store.removeObject(forKey: chordPickerPageKey(for: instrument))
        }
    }
}
