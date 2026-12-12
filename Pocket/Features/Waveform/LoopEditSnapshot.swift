import Foundation

/// The loop fields `LoopEditSheet` writes on Done — captured **before** the write so an Undo can
/// restore them (ADR 0019 undo, extended from delete to save). Colour is snapshotted as its two
/// mutually-exclusive backing fields (`colorIndex` / `customColorHex`) rather than the picker
/// choice, so restore is a direct write with no re-derivation. `Equatable` so a no-op Done (open,
/// change nothing, tap Done) shows no toast. No rating fields: the sheet lost its Mastery field and a
/// command move sets nothing aside since ADR 0359 (D5, D10), so nothing here can write them.
struct LoopEditSnapshot: Equatable {
    var name: String
    var focus: Int?
    var commandTempo: Double?
    var loopType: LoopType
    var tags: [String]
    /// The skills the loop states (ADR 0216 D1) — set on this sheet's Skills section, so Undo has to
    /// cover them for the same reason it covers the tags beside them.
    var skillIDs: [String]
    var colorIndex: Int?
    var customColorHex: String?
    /// The favourite pin (ADR 0119), editable here since ADR 0125 — so Undo covers it too.
    var isFavorite: Bool
    /// The backing-track flag (ADR 0135 B1) — set on this sheet, so Undo has to cover it or a
    /// mis-tapped toggle would survive the "Saved changes" undo that appears to have reverted it.
    var isBackingTrack: Bool

    init(_ loop: Loop) {
        name = loop.name
        focus = loop.focus
        commandTempo = loop.commandTempo
        loopType = loop.loopType
        tags = loop.tags
        skillIDs = loop.skillIDs
        colorIndex = loop.colorIndex
        customColorHex = loop.customColorHex
        isFavorite = loop.isFavorite
        isBackingTrack = loop.isBackingTrack
    }

    func restore(to loop: Loop) {
        loop.name = name
        loop.focus = focus
        loop.commandTempo = commandTempo
        loop.loopType = loopType
        loop.tags = tags
        loop.skillIDs = skillIDs
        loop.colorIndex = colorIndex
        loop.customColorHex = customColorHex
        loop.isFavorite = isFavorite
        loop.isBackingTrack = isBackingTrack
    }
}
