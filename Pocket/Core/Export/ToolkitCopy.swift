import Foundation

/// The words for a chord, a progression, a tab or a metronome preset that's sent or received (ADR 0394, 0415). Each
/// sentence is written out whole: the manual quotes them, and its check looks for the words as they're said (`scripts/check-manual.py`).
///
/// Every one comes back as a `String`, so nothing that came in a file is ever read as Markdown (ADR 0356 D5).
enum ToolkitCopy {

    // MARK: - Sending

    static func sendTitle(_ kind: SharedPracticeKind) -> String {
        switch kind {
        case .chord: "Send this chord"
        case .progression: "Send this progression"
        case .preset: "Send this preset"
        default: "Send this tab"
        }
    }

    static func couldNotSend(_ kind: SharedPracticeKind) -> String {
        switch kind {
        case .chord: "Couldn’t send the chord"
        case .progression: "Couldn’t send the progression"
        case .preset: "Couldn’t send the preset"
        default: "Couldn’t send the tab"
        }
    }

    /// What goes, in a line: *Guitar chord*, *4 chords in the key of G*, *11 notes · Guitar · Standard*, or *96 BPM · 4/4 ·
    /// drone · Rock*, as the Presets list says one.
    static func what(_ content: ToolkitContent, preference: NoteSpelling) -> String {
        switch content {
        case let .chord(voicing): voicing.isBass ? "Bass chord" : "Guitar chord"
        case let .progression(payload): progression(payload, preference: preference)
        case let .tab(payload): payload.summary
        case let .preset(setting): setting.summary
        }
    }

    /// *4 chords in the key of G*, or *… in the key of A minor*: a key in a sentence is said whole, not *Am*.
    static func progression(_ payload: SavedProgressionPayload, preference: NoteSpelling) -> String {
        let count = payload.steps.count
        let key = payload.key
        return "\(count) chord\(count == 1 ? "" : "s") in the key of \(key.tonicName(preference: preference))"
            + (key.isMinor ? " minor" : "")
    }

    /// Under *Sent as*. A chord keeps its own name on their phone, and so does a preset, so the sender's never labels it.
    static func sentAs(_ kind: SharedPracticeKind, senderName: String?) -> String {
        guard senderName != nil else {
            return "No name is sent. Add an artist name in Settings ▸ You to sign what you send."
        }
        if kind == .chord || kind == .preset { return "They see this name when they open it." }
        return "They see this name, and it labels their copy if they already have one with this name."
    }

    static func whatHappens(_ way: SendWay, _ kind: SharedPracticeKind) -> String {
        // Only a preset needs the plan at the other end, and only to be kept (ADR 0415 D5).
        (kind == .preset ? "They can play it on their own metronome, and keep it if they have the plan. "
                         : "They get their own copy to keep. ")
            + (way == .link
               ? "Send opens the share sheet, for Messages, Mail or any chat app. They tap the link to open it "
                 + "in Red Moon."
               : "Send opens the share sheet, for AirDrop, Messages, Mail or Files, and they open it in Red Moon.")
    }

    // MARK: - Receiving

    static func addTitle(_ kind: SharedPracticeKind) -> String {
        switch kind {
        case .chord: "Add this chord?"
        case .progression: "Add this progression?"
        case .preset: "Add this preset?"
        default: "Add this tab?"
        }
    }

    /// Who it's from, and what adding it does.
    static func provenance(_ item: ReceivedToolkitItem) -> String {
        let from = ReceivedProvenance.shortLine(senderName: item.senderName, appVersion: item.appVersion,
                                                exportedAt: item.exportedAt)
        return switch item.content.kind {
        case .chord, .preset: from + " Adding it makes your own copy."
        case .progression: from + " Adding it makes your own copy. Once it’s yours, you can play it in any key."
        default: from + " Adding it makes your own copy, to read or change."
        }
    }

    /// Under a preset, for somebody without the plan (ADR 0415 D5).
    static let presetIsFreeToPlay = "Playing it is free. Keeping it comes with the plan."

    /// Why it lands under another name, or beside one like it. `nil` when there's nothing to say.
    static func clash(_ item: ReceivedToolkitItem, landing: ToolkitLanding) -> String? {
        guard landing.clashes, !landing.isHere else { return nil }
        let mine = item.displayName
        return switch item.content.kind {
        case .chord: "You have a chord called \(mine) already. This one goes beside it."
        case .preset: "You have a preset called \(mine) already. This one goes beside it."
        case .progression: "You have a progression called \(mine). This one goes beside it, as \(landing.name)."
        default: "You have a tab called \(mine). This one goes beside it, as \(landing.name)."
        }
    }

    /// For something the player has already.
    static func isHere(_ kind: SharedPracticeKind) -> String {
        switch kind {
        case .chord: "You already have this chord in My chords, so there’s nothing to add."
        case .progression: "You already have this progression in My progressions, so there’s nothing to add."
        case .preset: "You already have this preset, so there’s nothing to add."
        default: "You already have this tab in My tabs, so there’s nothing to add."
        }
    }

    /// The *Added* alert.
    static func landed(_ name: String, on shelf: String) -> String { "“\(name)” is in \(shelf)." }
}
