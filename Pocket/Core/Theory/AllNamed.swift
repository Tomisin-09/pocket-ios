import Foundation

/// **All named** (ADR 0373 D5–D8): the moment *Name the notes*' last unnamed note goes, and what the sheet
/// says then. It says what you did, never whether it's right (ADR 0070): no sound, no score, no *well done*.
/// Pure, so the moment and the words are unit-tested.
enum AllNamed {

    /// What a change to the pass did to it being named.
    enum Change: Equatable {
        case none
        /// The last unnamed note went: named, placed, made *Muted*, taken out, or put back by ↷ (D5).
        case named
        /// A note is unnamed again: *Missed a note?* added one, or ↶ took a name back (D8).
        case unnamedAgain
    }

    /// Read as a change from `before` to `after`, so a piece opened already named is never `named`: nothing
    /// has just happened (D5).
    static func change(from before: [PieceLabel?], to after: [PieceLabel?]) -> Change {
        switch (isAllNamed(before), isAllNamed(after)) {
        case (false, true): return .named
        case (true, false): return .unnamedAgain
        default: return .none
        }
    }

    /// Every note has an answer. A pass with no notes has nothing named.
    static func isAllNamed(_ labels: [PieceLabel?]) -> Bool {
        !labels.isEmpty && !labels.contains(nil)
    }

    /// The notes named but not placed on the neck: named by ear, so nothing lights for them in *Watch it on
    /// the neck* and the tab has no fret for them (D7).
    static func notOnTheNeck(_ labels: [PieceLabel?]) -> Int {
        labels.filter { label in label.map { !$0.isOnTheNeck } ?? false }.count
    }

    // MARK: - The strip's line

    /// The line beside *Note 5 of 11*: *3 to name*, or once none are, *All 11 named*, which `rest` follows on
    /// a lick with notes named by ear: *3 not on the neck yet*. A Chords loop says nothing about the neck,
    /// since Chords opens on By ear and a progression named by ear is finished there (D7).
    struct Caption: Equatable {
        /// Every note is named: the line is green and bold, with a ✓ (D5).
        let isAllNamed: Bool
        let lead: String
        let rest: String?

        /// The whole line, as VoiceOver reads it.
        var text: String { [lead, rest].compactMap { $0 }.joined(separator: " · ") }
    }

    static func caption(_ labels: [PieceLabel?], chords: Bool) -> Caption {
        guard isAllNamed(labels) else {
            return Caption(isAllNamed: false, lead: "\(labels.filter { $0 == nil }.count) to name", rest: nil)
        }
        let off = chords ? 0 : notOnTheNeck(labels)
        return Caption(isAllNamed: true, lead: "All \(labels.count) named",
                       rest: off > 0 ? "\(off) not on the neck yet" : nil)
    }

    // MARK: - The banner

    /// What the banner's one button does (D6).
    enum Offer: Equatable {
        /// Keep the names, as *Done* does, then open *Watch it on the neck*.
        case watch
        /// The strip's ▶: the loop, each chip ringed as it's heard.
        case playThrough
    }

    /// *Watch it on the neck* when it can open on these names (ADR 0254's gate, `PieceNeck.canWatch`), else
    /// *Play it through*. In another key nothing is kept (ADR 0305 D5), so there is nothing to watch.
    static func offer(canWatch: Bool, shifted: Bool) -> Offer {
        canWatch && !shifted ? .watch : .playThrough
    }

    /// The banner's line under *All 11 named*, or `nil` for none. In another key it's that the names aren't
    /// kept (`notKept`, D6). On a lick it's what the neck will show; on a Chords loop, nothing (D7).
    static func line(_ labels: [PieceLabel?], chords: Bool, offer: Offer, notKept: String?) -> String? {
        if let notKept { return notKept }
        guard !chords else { return nil }
        let off = notOnTheNeck(labels)
        if offer == .playThrough, off == labels.count {
            return "All by ear. Place them on the neck for tab you can watch."
        }
        switch off {
        case 0: return offer == .watch ? "The tab is ready. Watch each note light up as the loop plays." : nil
        case 1: return "1 isn't on the neck yet: it won't light, and the tab has a gap."
        default: return "\(off) aren't on the neck yet: they won't light, and the tab has gaps."
        }
    }
}
