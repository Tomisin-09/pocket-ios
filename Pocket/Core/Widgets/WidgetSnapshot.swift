import Foundation

/// **What the widgets know** (ADR 0396 D2, after 0186 D9): the song practised last, what the Metronome last
/// played, how the tuner is set and which routines have a reminder. The app writes it; the widgets, which can't open
/// the store, only read it.
///
/// It holds only what they draw, already in the app's words, so a widget decides nothing and can't say
/// something Home doesn't. No notes, no history, no other song.
///
/// **A field added later must be optional.** A widget can meet a file an older Red Moon wrote, and one missing
/// key fails the whole read. A file that can't be read draws as day one, until the app is next left.
struct WidgetSnapshot: Codable, Equatable, Sendable {
    static let fileName = "widgets.json"

    /// The moon theme the app draws in (ADR 0311).
    var theme = MoonTheme.standard
    /// `nil` until a song has been practised.
    var song: LastSong?
    var click = LastClick()
    var tuner = TunerSetting()
    /// `nil` in a file from before the reminder had a widget.
    var reminders: Reminders?

    struct LastSong: Codable, Equatable, Sendable {
        /// The song a tap opens, by the id it was imported under (`Song.sourceID`).
        var id: String
        var title: String
        var artist: String
        var practised: Date
        /// How fast its loops are, as Home's card says it (*slowest 75%*), and what VoiceOver reads. `nil`
        /// before one is measured.
        var speed: String?
        var spokenSpeed: String?
        /// The waveform: up to `barCount` peaks, where 255 is the song's loudest.
        var bars: [UInt8]
        var loops: [LoopMark]
    }

    struct LoopMark: Codable, Equatable, Sendable {
        /// Where it starts and ends, as parts of the song from 0 to 1.
        var start: Double
        var end: Double
        /// The colour the player gave it, `#RRGGBB`, or `nil` for the one at `slot` in `PocketColor.loopPalette`.
        var hex: String?
        var slot: Int
    }

    /// What the Metronome last played, or how it opens before it has played anything.
    struct LastClick: Codable, Equatable, Sendable {
        var bpm = 90
        var marking = "Andante"
        var meter = "4/4"
        /// Set while it's clicking (ADR 0405), and `nil` when it isn't, as it is in a file from before anybody asked.
        var isOn: Bool?

        var isGoing: Bool { isOn == true }
    }

    struct TunerSetting: Codable, Equatable, Sendable {
        /// *Standard · A440*, or *Chromatic · A440* where the tuner names any note.
        var line = "Standard · A440"
        /// The open strings from the lowest, or none in chromatic.
        var strings = ["E", "A", "D", "G", "B", "e"]
    }
}

extension WidgetSnapshot {
    /// Where the app and the widgets meet: a folder of their own in the App Group (`ShareContainer`). `nil` in a
    /// build signed without the group, whose widgets draw day one and which is otherwise unaffected.
    static func folder(_ fileManager: FileManager = .default) -> URL? {
        fileManager.containerURL(forSecurityApplicationGroupIdentifier: ShareContainer.appGroup)?
            .appending(path: "Widgets", directoryHint: .isDirectory)
    }

    /// The snapshot in `folder`, or `nil` when there isn't one or it can't be read.
    static func read(from folder: URL) -> WidgetSnapshot? {
        guard let data = try? Data(contentsOf: folder.appending(path: fileName)) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    /// Replace the snapshot in `folder`, unless it says all this already. `true` when it changed, which is when
    /// the widgets need drawing again.
    ///
    /// Atomic, so a widget never reads half of one. The folder stays out of backups (0186 D9): it's worked out
    /// again each time the app is left, and nobody misses a restored widget.
    func write(to folder: URL) throws -> Bool {
        guard Self.read(from: folder) != self else { return false }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var unsaved = URLResourceValues()
        unsaved.isExcludedFromBackup = true
        var kept = folder
        try kept.setResourceValues(unsaved)
        try JSONEncoder().encode(self).write(to: folder.appending(path: Self.fileName), options: .atomic)
        return true
    }
}
