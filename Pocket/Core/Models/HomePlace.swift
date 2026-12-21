import Foundation

/// A screen Home leads to and the sidebar lists (ADR 0382 D3). Home's stack holds these as its path, so a
/// tile on the phone's Home and a row in the iPad's sidebar are one act: they write the same path.
///
/// Not here: **Home** itself, which is the stack with nothing on it, and the **Metronome**, which is a
/// full-screen cover rather than a place in the stack until its own slice decides otherwise (D7, slice 5).
enum HomePlace: String, Hashable, CaseIterable, Sendable {
    case practice, library, journal, toolkit, puzzles, settings
}

/// A row in the sidebar, top to bottom (ADR 0382 D3): Home, the three sections of Home's map, Settings.
enum SidebarRow: Hashable, Sendable {
    case home
    case place(HomePlace)
    case metronome

    /// Home's map, in the order ADR 0102 fixed: what you do, what you own, what you learn from. Home and
    /// Settings sit outside it, above and below.
    static let sections: [(title: String, rows: [SidebarRow])] = [
        ("Practice", [.place(.practice), .metronome]),
        ("Your stuff", [.place(.library), .place(.journal)]),
        ("Learn", [.place(.toolkit), .place(.puzzles)])
    ]
}
