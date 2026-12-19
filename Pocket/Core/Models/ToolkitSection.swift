import Foundation

/// What one Toolkit row says: its glyph, its name, its line, and what VoiceOver hears when it has no count
/// of its own to say.
struct ToolkitRowInfo: Equatable, Sendable {
    let icon: String
    let title: String
    let subtitle: String
    /// The row's spoken label (ADR 0197 D2: a destination's label is the UI tests' contract).
    let spoken: String
}

/// **The Toolkit's rows**, in one place (ADR 0235 D2): the hub draws its rows from this list.
/// `check-manual.py` C2 reads the titles here and holds `toolkit.md` to them.
///
/// The raw values were what the Home tile's choice was stored as (ADR 0235 D6, retired by ADR 0378 D7);
/// they still never change, since a stored value is still on the phone.
enum ToolkitSection: String, CaseIterable, Identifiable, Sendable {
    case myChords, myProgressions, myTabs, references, tuner, glossary, help

    var id: String { rawValue }

    /// The hub's order: the things you make and keep together, then the tools. `allCases` is this order.
    var info: ToolkitRowInfo {
        switch self {
        case .myChords:
            ToolkitRowInfo(icon: "square.grid.2x2", title: "My chords", subtitle: "Your saved voicings",
                           spoken: "My chords, your saved voicings")
        case .myProgressions:
            ToolkitRowInfo(icon: "list.bullet", title: "My progressions", subtitle: "Progressions you've written",
                           spoken: "My progressions, progressions you've written")
        case .myTabs:
            ToolkitRowInfo(icon: "pencil.and.list.clipboard", title: "My tabs",
                           subtitle: "Tabs you write on the neck",
                           spoken: "My tabs, tabs you write on the neck")
        case .references:
            // ADR 0264 D4: a thing you keep, so after My tabs. A bookmark, not the books the mockup drew:
            // the Toolkit's own Home tile is `books.vertical.fill`.
            ToolkitRowInfo(icon: "bookmark", title: "References", subtitle: "Where you learned it",
                           spoken: "References, where you learned it")
        case .tuner:
            ToolkitRowInfo(icon: "tuningfork", title: "Tuner", subtitle: "Tune by ear or mic",
                           spoken: "Tuner, tune by ear or mic")
        case .glossary:
            ToolkitRowInfo(icon: "text.book.closed", title: "Glossary", subtitle: "Chord, scale & theory terms",
                           spoken: "Glossary, chord, scale and theory terms")
        case .help:
            // Spelled "and" rather than "&": it's read aloud, and it's the prefix the Toolkit UI test matches.
            ToolkitRowInfo(icon: "questionmark.circle", title: "Help & FAQs", subtitle: "How Red Moon works",
                           spoken: "Help and FAQs, how Red Moon works")
        }
    }
}
