import Foundation

/// A library's sort axis — the key enum each practice library persists in `AppStorage`. Generalised
/// so the shared `LibrarySortPickers` can render any of them without knowing the concrete key.
/// Deliberately Foundation-only, like the rest of this file (AGENTS.md: pure logic stays pure).
protocol LibrarySortKey: CaseIterable, Identifiable, Hashable {
    /// The human label shown in the sort menu.
    var label: String { get }
}

/// How the **Loops** library inside Practice is ordered (ADR 0056). The user picks one key;
/// the same rows re-sort under it. The raw value persists the choice across launches.
///
/// **Raw values by hand**, so a retired one can still be read: the Mastery sort went with the loop's
/// rating (ADR 0359 D8), and a library left sorted by it opens sorted by Command.
enum LoopSortKey: CaseIterable, Identifiable, LibrarySortKey, RawRepresentable {
    /// The loop's song title, then loop name — the default, so a song's loops read together.
    case song
    /// Loop name, A→Z.
    case name
    /// The command speed (× of original) — your fastest/slowest loops.
    case commandTempo

    init?(rawValue: String) {
        switch rawValue {
        case "song": self = .song
        case "name": self = .name
        case "commandTempo", "mastery": self = .commandTempo   // "mastery": the retired sort, above
        default: return nil
        }
    }

    var rawValue: String {
        switch self {
        case .song: "song"
        case .name: "name"
        case .commandTempo: "commandTempo"
        }
    }

    var id: String { rawValue }

    /// Compact toolbar label (the sort menu spells out the active key).
    var label: String {
        switch self {
        case .song: "Song"
        case .name: "Name"
        case .commandTempo: "Command"
        }
    }
}

/// How the **Exercises** library inside Practice is ordered (ADR 0056). Exercises are
/// audio-free command drills — no song, no mastery — so the keys differ from loops.
enum ExerciseSortKey: String, CaseIterable, Identifiable, LibrarySortKey {
    /// Exercise name, A→Z — the default.
    case name
    /// The command BPM — your highest/lowest drills.
    case commandTempo
    /// Newest first, by `Exercise.dateAdded`.
    case recentlyAdded

    var id: String { rawValue }

    var label: String {
        switch self {
        case .name: "Name"
        case .commandTempo: "Command"
        case .recentlyAdded: "Recently Added"
        }
    }
}

/// How the **Routines** library inside Practice is ordered (ADR 0178). Routines are whole
/// *sessions*, so the keys are the four questions you actually ask when choosing one: which is new,
/// what is it called, when did I last do it, and how long is it.
///
/// No **times practised** key. A tally is a fine thing to *read* on a row (ADR 0173) and a poor
/// thing to rank a library by: the top of that list is the routine you have done most, which is a
/// league table of your own habits and the closest this app would come to grading them (ADR 0070).
enum RoutineSortKey: String, CaseIterable, Identifiable, LibrarySortKey {
    /// Newest first, by `Routine.dateAdded` — **the default**, and the order this library had
    /// before it had any others.
    case recentlyAdded
    /// Routine name, A→Z.
    case name
    /// Most recently practised first, never-practised last (ADR 0173's date).
    case lastPractised
    /// Shortest first, by the same estimate the detail screen shows (ADR 0173's length).
    case length

    var id: String { rawValue }

    var label: String {
        switch self {
        case .recentlyAdded: "Recently Added"
        case .name: "Name"
        case .lastPractised: "Last Practised"
        case .length: "Length"
        }
    }
}

/// The sort-relevant projection of a `Routine` (see `LoopSortFields`) — a plain value, so the
/// ordering stays SwiftData-free and unit-testable.
struct RoutineSortFields {
    let name: String
    let dateAdded: Date
    /// What the session is *for* (ADR 0177) — searched alongside the name, never sorted on.
    var notes: String = ""
    /// When the routine was last run, read off the practice log, or `nil` for one never run.
    var lastPractised: Date?
    /// `PracticePlanner.estimatedMinutes(forRoutine:)` — computed at the call site, because it walks
    /// SwiftData relationships and this type must not.
    var estimatedMinutes: Int = 0
}

/// The sort-relevant projection of a `Loop` — the only fields the ordering needs. Keeping it a
/// plain value keeps `PracticeLibrarySort` SwiftData-free and unit-testable (AGENTS.md: pure
/// logic stays pure), mirroring `SongGroupFields`.
struct LoopSortFields {
    let name: String
    /// The loop's song title, or "" when detached.
    let songTitle: String
    /// The effective command speed (× of original) — `Loop.command`.
    let command: Double
}

/// The sort-relevant projection of an `Exercise` (see `LoopSortFields`).
struct ExerciseSortFields {
    let name: String
    /// The effective command BPM — `Exercise.command`.
    let command: Int
    let dateAdded: Date
    /// Notes played per beat — `Exercise.noteRate`, defaulted to 1 so sort-only call sites keep
    /// compiling and an exercise that declares no rhythm compares as its bare BPM. The Command key
    /// ranks on `notesPerMinute`, not on `command`: 80 BPM at sixteenths and 80 at quarters are a
    /// 4× difference the raw BPM reads as a tie (device pass 2026-07-29).
    var notesPerBeat: Int = 1
    /// The exercise's template (ADR 0068, revised) — what decides its library **section**, the
    /// section's place in the list (ADR 0257 D5) and its icon. Defaulted so sort-only call sites keep
    /// compiling.
    var template: ExerciseTemplate = .basic
    /// The exercise's instrument (ADR 0116 S4) — the axis the Library's progressive-disclosure filter
    /// narrows on. Defaulted to guitar so sort-only call sites keep compiling.
    var instrument: Instrument = .guitar

    /// The command tempo normalised by its rhythm — `command × notesPerBeat`. **A comparison aid, not
    /// a difficulty score** (see `NoteRate`): it makes two commands rankable, it does not say which
    /// drill is harder.
    var commandNotesPerMinute: Int { max(0, command) * max(1, notesPerBeat) }

    /// The section key: the template's display name (Strumming, Scales, Basic, …).
    var templateName: String { template.displayName }

    /// The template's SF Symbol, drawn on the section header so a bucket is recognisable before it is
    /// read.
    var templateIcon: String { template.iconName }
}

/// Pure ordering + search for the three Practice libraries — loops and exercises (ADR 0056), and
/// routines (ADR 0178). Generic over the item type so it works on `[Loop]` / `[Exercise]` /
/// `[Routine]` without importing SwiftData — the caller supplies a
/// closure projecting each item to its fields. `ascending` is the natural order for the key (A→Z,
/// low→high, needs-work first, newest first); `false` **flips the whole list**, ties included, so
/// the reversal is total and predictable (matching the song library, ADR 0035).
enum PracticeLibrarySort {

    // MARK: - Loops

    static func sortedLoops<Item>(_ items: [Item], by key: LoopSortKey, ascending: Bool,
                                  fields: (Item) -> LoopSortFields) -> [Item] {
        let ordered = items
            .map { (item: $0, fields: fields($0)) }
            .sorted { loopPrecedes($0.fields, $1.fields, key: key) }
        return (ascending ? ordered : ordered.reversed()).map(\.item)
    }

    /// Whether a loop matches a search `query` — a case- and diacritic-insensitive substring of its
    /// name or song title. An empty/whitespace query matches everything.
    static func loopMatches(_ fields: LoopSortFields, query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        return contains(fields.name, trimmed) || contains(fields.songTitle, trimmed)
    }

    /// Group loops into **song sections** (v2 close-out Slice 5), each section's items ordered by the
    /// chosen sort `key`/`ascending`. Songs run A→Z with **"No song" last**, matching the
    /// `AddRoutineUnitSheet` bucket grammar this list is meant to echo — a detached loop is a
    /// leftover, not a song called nothing, so it sinks rather than sorting under the empty string.
    ///
    /// Section order does **not** follow `ascending`: it orders the items inside a section, exactly
    /// as `exerciseSections` treats its template buckets. Grouping is an axis of its own — the sort
    /// says how a song's loops read, not which song comes first.
    static func loopSections<Item>(_ items: [Item], sortedBy key: LoopSortKey, ascending: Bool,
                                   fields: (Item) -> LoopSortFields) -> [LibrarySection<Item>] {
        var buckets: [String: [Item]] = [:]
        for item in items {
            buckets[fields(item).songTitle, default: []].append(item)
        }
        return buckets.keys
            .sorted { lhs, rhs in
                if lhs.isEmpty != rhs.isEmpty { return !lhs.isEmpty }
                return lhs.caseInsensitiveCompare(rhs) == .orderedAscending
            }
            .map { title in
                let ordered = sortedLoops(buckets[title] ?? [], by: key,
                                          ascending: ascending, fields: fields)
                return LibrarySection(title: title.isEmpty ? noSongSection : title, items: ordered)
            }
    }

    /// The section a loop with no song lands in. Named rather than inlined because it is both the
    /// header text and the key the collapse state persists under.
    static let noSongSection = "No song"

    /// Ascending comparator for loops; `name` is the tiebreaker on every key so the order is
    /// deterministic (the descending flip then reverses ties too, ADR 0035).
    private static func loopPrecedes(_ lhs: LoopSortFields, _ rhs: LoopSortFields,
                                     key: LoopSortKey) -> Bool {
        switch key {
        case .song:
            let comparison = lhs.songTitle.caseInsensitiveCompare(rhs.songTitle)
            if comparison != .orderedSame { return comparison == .orderedAscending }
            return byName(lhs, rhs)
        case .name:
            return byName(lhs, rhs)
        case .commandTempo:
            if lhs.command != rhs.command { return lhs.command < rhs.command }
            return byName(lhs, rhs)
        }
    }

    private static func byName(_ lhs: LoopSortFields, _ rhs: LoopSortFields) -> Bool {
        lhs.name.caseInsensitiveCompare(rhs.name) == .orderedAscending
    }

    // MARK: - Exercises

    static func sortedExercises<Item>(_ items: [Item], by key: ExerciseSortKey, ascending: Bool,
                                      fields: (Item) -> ExerciseSortFields) -> [Item] {
        let ordered = items
            .map { (item: $0, fields: fields($0)) }
            .sorted { exercisePrecedes($0.fields, $1.fields, key: key) }
        return (ascending ? ordered : ordered.reversed()).map(\.item)
    }

    /// Group exercises into **template sections** (ADR 0068, revised), each section's items ordered
    /// by the chosen sort `key`/`ascending`. Sections follow the **New exercise picker's order**
    /// (`ExerciseTemplate.displayOrder`, ADR 0257 D5), so the library, the Practice hub's category
    /// tiles and the picker list the kinds the same way. They were A→Z, which put Your own practice
    /// mid-list and Basic, the default, wherever its initial fell. Every exercise resolves to exactly
    /// one template (`.basic` is a real section, not a leftover bucket), so there is no
    /// empty/"Uncategorized" case to special-case. Pure — the bucket boundaries and ordering are the
    /// logic that breaks silently, so they're unit-tested (mirrors `LibrarySectioning`).
    static func exerciseSections<Item>(_ items: [Item], sortedBy key: ExerciseSortKey,
                                       ascending: Bool,
                                       fields: (Item) -> ExerciseSortFields) -> [LibrarySection<Item>] {
        var buckets: [String: [Item]] = [:]
        // The section's template rides along with its name, keyed by the same bucket. Carrying it
        // here beats reverse-mapping a display name back to a template at the view: the bucket key
        // *is* a display name, so that lookup would break the moment two templates read alike.
        var templates: [String: ExerciseTemplate] = [:]
        for item in items {
            let itemFields = fields(item)
            buckets[itemFields.templateName, default: []].append(item)
            templates[itemFields.templateName] = itemFields.template
        }
        return buckets.keys
            .sorted { lhs, rhs in
                let left = templates[lhs].map(ExerciseTemplate.menuRank) ?? Int.max
                let right = templates[rhs].map(ExerciseTemplate.menuRank) ?? Int.max
                return left == right ? lhs.caseInsensitiveCompare(rhs) == .orderedAscending : left < right
            }
            .map { title in
                let ordered = sortedExercises(buckets[title] ?? [], by: key,
                                              ascending: ascending, fields: fields)
                return LibrarySection(title: title, items: ordered, icon: templates[title]?.iconName)
            }
    }

    /// Whether an exercise matches the active Library filters — the search `query` (a case- and
    /// diacritic-insensitive substring of its name; empty/whitespace matches everything) **and** the
    /// optional `instrument` filter (ADR 0116 S4; `nil` = "All", matches every instrument).
    static func exerciseMatches(_ fields: ExerciseSortFields, query: String,
                                instrument: Instrument? = nil) -> Bool {
        if let instrument, fields.instrument != instrument { return false }
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        return contains(fields.name, trimmed)
    }

    /// The distinct instruments present across `instruments`, in canonical enum order (guitar, bass) —
    /// the input to the Library's **progressive-disclosure** instrument filter (ADR 0116 S4): the
    /// filter appears only when this returns more than one, so a single-instrument player never sees
    /// it. Pure so the disclosure threshold — the bit that silently over- or under-shows the control —
    /// is unit-tested.
    static func instrumentsPresent(_ instruments: [Instrument]) -> [Instrument] {
        Instrument.allCases.filter { instruments.contains($0) }
    }

    private static func exercisePrecedes(_ lhs: ExerciseSortFields, _ rhs: ExerciseSortFields,
                                         key: ExerciseSortKey) -> Bool {
        switch key {
        case .name:
            return byName(lhs, rhs)
        case .commandTempo:
            // Ranked on notes-per-minute, so a slower BPM at a denser rhythm sorts above a faster one
            // at quarters — the raw BPMs are not comparable across rhythms. Bare BPM stays the first
            // tiebreaker, so two drills at the same note speed still order by the number on screen.
            if lhs.commandNotesPerMinute != rhs.commandNotesPerMinute {
                return lhs.commandNotesPerMinute < rhs.commandNotesPerMinute
            }
            if lhs.command != rhs.command { return lhs.command < rhs.command }
            return byName(lhs, rhs)
        case .recentlyAdded:
            // "Ascending" reads newest-first here (the natural order), matching the song library.
            if lhs.dateAdded != rhs.dateAdded { return lhs.dateAdded > rhs.dateAdded }
            return byName(lhs, rhs)
        }
    }

    private static func byName(_ lhs: ExerciseSortFields, _ rhs: ExerciseSortFields) -> Bool {
        lhs.name.caseInsensitiveCompare(rhs.name) == .orderedAscending
    }

    // MARK: - Routines

    static func sortedRoutines<Item>(_ items: [Item], by key: RoutineSortKey, ascending: Bool,
                                     fields: (Item) -> RoutineSortFields) -> [Item] {
        let ordered = items
            .map { (item: $0, fields: fields($0)) }
            .sorted { routinePrecedes($0.fields, $1.fields, key: key) }
        return (ascending ? ordered : ordered.reversed()).map(\.item)
    }

    /// Whether a routine matches a search `query` — its name **or its description** (ADR 0177),
    /// case- and diacritic-insensitively. An empty/whitespace query matches everything.
    ///
    /// The description is in scope because it is where the words a player would search for actually
    /// live: a name is short by function, so "lesson", "week 3" and "warm up cold" are all things
    /// that only ever got written in the prose.
    static func routineMatches(_ fields: RoutineSortFields, query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        return contains(fields.name, trimmed) || contains(fields.notes, trimmed)
    }

    /// Ascending comparator for routines; `name` breaks every tie so the order is deterministic and
    /// the descending flip reverses ties too (ADR 0035).
    private static func routinePrecedes(_ lhs: RoutineSortFields, _ rhs: RoutineSortFields,
                                        key: RoutineSortKey) -> Bool {
        switch key {
        case .recentlyAdded:
            // "Ascending" reads newest-first here, as it does for exercises and songs.
            if lhs.dateAdded != rhs.dateAdded { return lhs.dateAdded > rhs.dateAdded }
            return byName(lhs, rhs)
        case .name:
            return byName(lhs, rhs)
        case .lastPractised:
            if let decided = mostRecentlyPractised(lhs.lastPractised, rhs.lastPractised) {
                return decided
            }
            return byName(lhs, rhs)
        case .length:
            if lhs.estimatedMinutes != rhs.estimatedMinutes {
                return lhs.estimatedMinutes < rhs.estimatedMinutes
            }
            return byName(lhs, rhs)
        }
    }

    /// Whether `left` precedes `right` on the last-practised key, or `nil` when the two are
    /// indistinguishable and the caller should fall through to the name tiebreak.
    ///
    /// A routine never run has no date, and `.distantPast` is the wrong stand-in: it would read as
    /// "practised longer ago than anything else", which is a claim about practice that never
    /// happened. It sorts **last ascending** instead — the same shape as an unrated loop's mastery —
    /// so the head of the list is always something you have actually done.
    private static func mostRecentlyPractised(_ left: Date?, _ right: Date?) -> Bool? {
        switch (left, right) {
        case let (left?, right?): return left == right ? nil : left > right
        case (nil, _?): return false
        case (_?, nil): return true
        case (nil, nil): return nil
        }
    }

    private static func byName(_ lhs: RoutineSortFields, _ rhs: RoutineSortFields) -> Bool {
        lhs.name.caseInsensitiveCompare(rhs.name) == .orderedAscending
    }

    // MARK: - Shared

    private static func contains(_ haystack: String, _ needle: String) -> Bool {
        TextMatch.contains(haystack, needle)
    }
}
