import Foundation

/// Builds what goes out when a chord, a progression or a tab is sent (ADR 0394 D1): the record a backup writes, with
/// the two things in it that are the sender's own, its id and its dates, replaced. Who it's from is left for the send
/// screen, which shows the name before it goes (ADR 0236 D7).
@MainActor
enum SharedToolkitBuilder {

    /// The build that's sending, as every file says.
    static var thisVersion: String { SupportDiagnostics.currentAppVersion(bundle: Bundle.main) }

    static func item(_ chord: SavedChord, appVersion: String = thisVersion, now: Date = .now) -> SentToolkitItem {
        var record = ArchiveBuilder.savedChordRecord(chord)
        record.uid = UUID()
        record.createdAt = now
        var payload = empty(.chord, appVersion, now)
        payload.savedChords = [record]
        return SentToolkitItem(name: chord.name, content: .chord(chord.voicing), payload: payload)
    }

    static func item(_ progression: SavedProgression, appVersion: String = thisVersion,
                     now: Date = .now) -> SentToolkitItem {
        var record = ArchiveBuilder.savedProgressionRecord(progression)
        record.uid = UUID()
        record.createdAt = now
        var payload = empty(.progression, appVersion, now)
        payload.savedProgressions = [record]
        return SentToolkitItem(name: progression.name, content: .progression(progression.payload), payload: payload)
    }

    static func item(_ tab: WrittenTab, appVersion: String = thisVersion, now: Date = .now) -> SentToolkitItem {
        var record = ArchiveBuilder.writtenTabRecord(tab)
        record.uid = UUID()
        record.createdAt = now
        record.changedAt = now
        var payload = empty(.tab, appVersion, now)
        payload.writtenTabs = [record]
        let title = tab.title.trimmingCharacters(in: .whitespacesAndNewlines)
        return SentToolkitItem(name: title, content: .tab(tab.payload), payload: payload)
    }

    private static func empty(_ kind: SharedPracticeKind, _ appVersion: String, _ now: Date) -> SharedPractice {
        SharedPractice(kindRaw: kind.rawValue, exportedAt: now, appVersion: appVersion)
    }
}
