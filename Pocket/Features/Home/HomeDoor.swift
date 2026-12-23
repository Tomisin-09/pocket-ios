import SwiftUI

/// How a destination looks wherever Home's map is drawn: the tile on Home (ADR 0197) and the row in the
/// sidebar (ADR 0382 D3). One owner, so the two can't come to call a place by different names or colours.
struct HomeDoor {
    let title: String
    let icon: String
    let tint: Color
    let cardWash: Color
    let circleWash: Color

    static let practice = HomeDoor(title: "Practice", icon: "figure.run", tint: PocketColor.practice,
                                   cardWash: PocketColor.practiceCardWash,
                                   circleWash: PocketColor.practiceCircleWash)
    static let metronome = HomeDoor(title: "Metronome", icon: "metronome.fill", tint: PocketColor.metronome,
                                    cardWash: PocketColor.metronomeCardWash,
                                    circleWash: PocketColor.metronomeCircleWash)
    static let library = HomeDoor(title: "Song library", icon: "music.note.list", tint: PocketColor.library,
                                  cardWash: PocketColor.libraryCardWash,
                                  circleWash: PocketColor.libraryCircleWash)
    static let journal = HomeDoor(title: "Journal", icon: "book.closed.fill", tint: PocketColor.journal,
                                  cardWash: PocketColor.journalCardWash,
                                  circleWash: PocketColor.journalCircleWash)
    static let toolkit = HomeDoor(title: "Toolkit", icon: "books.vertical.fill", tint: PocketColor.toolkit,
                                  cardWash: PocketColor.toolkitCardWash,
                                  circleWash: PocketColor.toolkitCircleWash)
    static let puzzles = HomeDoor(title: "Puzzles", icon: "questionmark.app.fill", tint: PocketColor.toolkit,
                                  cardWash: PocketColor.toolkitCardWash,
                                  circleWash: PocketColor.toolkitCircleWash)
    /// Only the sidebar draws these two: Home has no tile for itself, and its Settings is the gear.
    static let home = HomeDoor(title: "Home", icon: "house.fill", tint: PocketColor.textPrimary,
                               cardWash: PocketColor.surfaceStandard, circleWash: PocketColor.surfaceStandard)
    static let settings = HomeDoor(title: "Settings", icon: "gearshape.fill", tint: PocketColor.textSecondary,
                                   cardWash: PocketColor.surfaceStandard,
                                   circleWash: PocketColor.surfaceStandard)
}

extension SidebarRow {
    var door: HomeDoor {
        switch self {
        case .home: .home
        case .place(.practice): .practice
        case .place(.metronome): .metronome
        case .place(.library): .library
        case .place(.journal): .journal
        case .place(.toolkit): .toolkit
        case .place(.puzzles): .puzzles
        case .place(.settings): .settings
        }
    }
}
