import Foundation

/// A chord, a progression or a tab on its way from one player to another (ADR 0394), or a metronome preset (ADR 0415).
/// One value for them all, so there's one way to send them, one preview and one way in.
enum ToolkitContent: Equatable, Sendable {
    case chord(ChordVoicing)
    case progression(SavedProgressionPayload)
    case tab(WrittenTabPayload)
    /// The Metronome's, not the Toolkit's: it comes the same way because it's sent, seen and kept the same way.
    case preset(MetronomePresetSetting)

    var kind: SharedPracticeKind {
        switch self {
        case .chord: .chord
        case .progression: .progression
        case .tab: .tab
        case .preset: .preset
        }
    }

    /// What the line under **Link | File** calls it.
    var way: SendWay.What {
        switch self {
        case .chord: .chord
        case .progression: .progression
        case .tab: .tab
        case .preset: .preset
        }
    }

    /// Where it's kept, by the app's own name for it.
    var shelf: String {
        switch self {
        case .chord: ToolkitSection.myChords.info.title
        case .progression: ToolkitSection.myProgressions.info.title
        case .tab: ToolkitSection.myTabs.info.title
        case .preset: "Presets, on the Metronome"
        }
    }

    /// What it's called while it has no name.
    var untitled: String {
        switch self {
        case .chord: "Untitled chord"
        case .progression: "Untitled progression"
        case .tab: WrittenTab.untitled
        case .preset: "Untitled preset"
        }
    }

    /// Why it can't go, or `nil`. One rule with two readers: the button isn't offered here, and the door on the other
    /// phone refuses, for the same reasons.
    var refusal: ReceiveFailure? {
        typealias Limits = ReceivedPracticeLimits
        switch self {
        case let .chord(voicing):
            guard Self.isANeck(voicing.frets.count) else { return .newer }
            return voicing.isValid ? nil : .incomplete(.chord)
        case let .progression(payload):
            guard !payload.steps.isEmpty else { return .incomplete(.progression) }
            return payload.steps.count <= Limits.mostProgressionChords ? nil : .tooLarge
        case let .tab(payload):
            guard payload.labels.contains(where: { $0 != nil }) else { return .incomplete(.tab) }
            guard payload.labels.count <= Limits.mostTabNotes else { return .tooLarge }
            return Self.isANeck(payload.openMidi?.count ?? 0) ? nil : .newer
        case let .preset(setting):
            return setting.isAllThisBuilds ? nil : .newer
        }
    }

    var canBeSent: Bool { refusal == nil }

    /// Whether an instrument Red Moon draws has this many strings.
    static func isANeck(_ strings: Int) -> Bool { Instrument.allCases.contains { $0.stringCount == strings } }

    /// Whether the player has this already (D5). A chord is its shape and its name, as My chords has always had it (ADR
    /// 0095). A tab's strings count and the name of its tuning doesn't, which is only words.
    func isSame(as other: ToolkitContent) -> Bool {
        switch (self, other) {
        case let (.chord(mine), .chord(theirs)): mine == theirs
        case let (.progression(mine), .progression(theirs)): mine.steps == theirs.steps && mine.key == theirs.key
        case let (.tab(mine), .tab(theirs)): mine.content == theirs.content && mine.openMidi == theirs.openMidi
        case let (.preset(mine), .preset(theirs)): mine == theirs
        default: false
        }
    }
}

extension ReceiveFailure {
    /// Something in the file is from a later build. The sentence a newer file already gets.
    static let newer = ReceiveFailure.futureVersion(message: SchemaVersionGate.refusalMessage)
}

extension SavedProgressionPayload {
    /// The key it's read in: the one it was written in, or the builder's own.
    var key: ProgressionKey {
        ProgressionKey(tonic: tonic ?? ProgressionDraft.defaultTonic, isMinor: steps.readsAsMinor)
    }
}

/// What a send screen opens on: read once, as *Send* is tapped, and never the model (`docs/swiftdata-gotchas.md`).
struct SentToolkitItem: Identifiable {
    let id = UUID()
    let name: String
    let content: ToolkitContent
    /// The file, less who it's from, which the screen shows before it goes (ADR 0236 D7).
    let payload: SharedPractice

    var displayName: String { name.isEmpty ? content.untitled : name }
}

/// One that was read and checked, and isn't written anywhere yet.
struct ReceivedToolkitItem: Equatable {
    let content: ToolkitContent
    /// Held, and maybe empty.
    let name: String
    let senderName: String?
    let appVersion: String
    let exportedAt: Date

    var displayName: String { name.isEmpty ? content.untitled : name }
}

/// One of the player's own, to compare what arrived with.
struct ToolkitShelfItem {
    let name: String
    let content: ToolkitContent
}

/// What **Add** will do here, worked out once as the preview opens.
struct ToolkitLanding: Equatable {
    /// The name it lands under.
    var name: String
    /// The player has one of that name, and this isn't it.
    var clashes = false
    /// They have this very one, so there's nothing to add (D5).
    var isHere = false
}
