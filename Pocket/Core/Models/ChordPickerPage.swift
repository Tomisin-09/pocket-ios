import Foundation

/// The chord picker's **pages** (ADR 0335): one per set of shapes, changed by swiping, by a row of named
/// tabs, or by the arrows either side of the page's name.
///
/// The picker was one long scroll of sections, the two advanced ones folded shut so the first screen
/// stayed short (ADR 0109, ADR 0122, ADR 0329). Seven sets made that scroll long: the shells sat under
/// twelve barres and thirty triads. A page per set keeps each screen to one set, the tab row names every
/// page so none has to be found by scrolling, and nothing needs folding.
///
/// Pure (no SwiftUI), so the order, the page a swap opens on and the page *Add* remembers are unit-tested.
enum ChordPickerPage: String, CaseIterable, Identifiable {
    case myChords, movable, triads, shells, open, susSixths, jazz, bass

    var id: String { rawValue }

    /// The page's name, over its grid and over its group in a search.
    var title: String {
        switch self {
        case .myChords: "My chords"
        case .movable: "Movable shapes"
        case .triads: "Triads"
        case .shells: "Shells"
        case .open: "Open shapes"
        case .susSixths: "Sus, 6ths, 9ths, dim & aug"
        case .jazz: "Jazz & altered"
        case .bass: "Bass shapes"
        }
    }

    /// The name on its tab: short, because seven tabs share one row.
    var tabLabel: String {
        switch self {
        case .movable: "Movable"
        case .open: "Open"
        case .susSixths: "Sus & 6ths"
        default: title
        }
    }

    /// Whether the page holds the player's own chords, which are counted as chords rather than shapes.
    private var holdsChords: Bool { self == .myChords }

    /// The pages a neck has, in order. Guitar's are the sections the picker had, in the order it had
    /// them. Bass has its own chords and its own shapes (ADR 0164): six-string geometry has no honest
    /// four-string reading.
    static func pages(for instrument: Instrument) -> [ChordPickerPage] {
        switch instrument {
        case .guitar: [.myChords, .movable, .triads, .shells, .open, .susSixths, .jazz]
        case .bass: [.myChords, .bass]
        }
    }

    /// The page a movable shape lives on, or `nil` for a grip the picker doesn't offer.
    static func page(of grip: ChordGrip) -> ChordPickerPage? {
        if ChordPicker.insertMovableGrips.contains(grip) { return .movable }
        if ChordPicker.insertTriadGrips.contains(grip) { return .triads }
        if ChordPicker.insertShellGrips.contains(grip) { return .shells }
        if ChordPicker.insertTier2Grips.contains(grip) { return .susSixths }
        if ChordPicker.insertTier3Grips.contains(grip) { return .jazz }
        return nil
    }

    /// The page *Add* opens on: the one the player last picked a chord from on this neck, while it is
    /// still one of the neck's pages (ADR 0335 D3). Building a progression of shells then means finding
    /// Shells once, not before every chord. Until there is one, guitar opens on the barres and bass on
    /// its shapes: an empty *My chords* is no first page for a new player.
    static func opening(remembered: String, instrument: Instrument) -> ChordPickerPage {
        if let page = ChordPickerPage(rawValue: remembered), pages(for: instrument).contains(page) {
            return page
        }
        return instrument == .bass ? .bass : .movable
    }

    /// The page a **swap** opens on: the one its chord is on (ADR 0335 D4).
    ///
    /// A movable shape's is its set's page, whatever the root, because the shape is marked at every root
    /// (ADR 0297). A bass shape's is Bass shapes and an open shape's is Open. Anything else is one of the
    /// player's own, or a chord built and never saved, and opens on My chords, where a saved one is
    /// marked. An open shape a player also saved opens on Open: the two chips are the same chord, and
    /// each is marked on its own page.
    static func swapping(_ current: ChordPickerCurrent, instrument: Instrument) -> ChordPickerPage {
        if let grip = current.grip, let page = page(of: grip) { return page }
        if current.bassShape != nil { return .bass }
        if instrument == .guitar, ChordVoicing.library.contains(where: { current.isCurrent(frets: $0.frets) }) {
            return .open
        }
        return .myChords
    }

    /// The page before this one and the page after it, for the arrows either side of its name. `nil` at
    /// either end: the pages don't wrap round, so the last page reads as the last.
    func neighbours(in pages: [ChordPickerPage]) -> (previous: ChordPickerPage?, next: ChordPickerPage?) {
        guard let index = pages.firstIndex(of: self) else { return (nil, nil) }
        let previous = index > pages.startIndex ? pages[index - 1] : nil
        let next = index + 1 < pages.endIndex ? pages[index + 1] : nil
        return (previous, next)
    }

    /// The line under the page's name: where it sits among the pages, and what it holds ("2 of 7 · 12
    /// shapes"). On a swap's own page it names the chord being swapped instead ("4 of 7 · swapping Cm7"),
    /// the reason the sheet opened there.
    func caption(in pages: [ChordPickerPage], count: Int, swapping: String? = nil) -> String {
        let position = (pages.firstIndex(of: self) ?? 0) + 1
        let place = "\(position) of \(pages.count)"
        if let swapping { return "\(place) · swapping \(swapping)" }
        let noun = holdsChords ? (count == 1 ? "chord" : "chords") : (count == 1 ? "shape" : "shapes")
        return "\(place) · \(count) \(noun)"
    }

    /// What an empty page says (ADR 0335 D5). A page never drops out of the tab row, so the row doesn't
    /// shift as the root changes, and an empty page says why it is empty instead.
    ///
    /// Only the fixed pages can be empty: a movable shape is drawn at every root. My chords is empty
    /// either because nothing is saved for this neck — it then points to Build a chord, which the view
    /// puts under the message — or because nothing saved is at the chosen root.
    func emptyMessage(rootName: String?, hasSavedChords: Bool) -> (title: String, detail: String) {
        let root = rootName.map { "\($0) " } ?? ""
        switch self {
        case .myChords where !hasSavedChords:
            return ("No saved chords yet", "Build a chord and save it, and it waits here.")
        case .myChords:
            return ("No saved \(root)chords", "Choose Any to see all of yours.")
        case .open:
            return ("No open \(root)chords", "Choose Any to see every open shape.")
        default:
            return ("Nothing here at \(rootName ?? "this root")", "Choose Any to see every shape.")
        }
    }

    /// The line over a search's results: one list across every page, so it says how far it reaches
    /// ("6 matches on 3 pages").
    static func searchSummary(matches: Int, pages: Int) -> String {
        let matchWord = matches == 1 ? "match" : "matches"
        let pageWord = pages == 1 ? "page" : "pages"
        return "\(matches) \(matchWord) on \(pages) \(pageWord)"
    }
}
