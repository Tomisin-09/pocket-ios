import XCTest
@testable import Pocket

/// Covers the pure ordering + search for the two Practice unit libraries (ADR 0056) — the sort
/// comparators and the descending flip that break silently otherwise. Works on the projection
/// field structs directly (the identity closure), so no SwiftData / model graph is involved.
final class PracticeLibrarySortTests: XCTestCase {

    // MARK: - Loops

    private func loop(_ name: String, song: String = "", command: Double = 1.0) -> LoopSortFields {
        LoopSortFields(name: name, songTitle: song, command: command)
    }

    private func sortedLoops(_ items: [LoopSortFields], by key: LoopSortKey,
                             ascending: Bool = true) -> [String] {
        PracticeLibrarySort.sortedLoops(items, by: key, ascending: ascending) { $0 }.map(\.name)
    }

    func testLoopsByNameAscending() {
        let loops = [loop("Chorus"), loop("Bridge"), loop("Verse")]
        XCTAssertEqual(sortedLoops(loops, by: .name), ["Bridge", "Chorus", "Verse"])
    }

    func testLoopsByNameDescendingFlipsWholeList() {
        let loops = [loop("Chorus"), loop("Bridge"), loop("Verse")]
        XCTAssertEqual(sortedLoops(loops, by: .name, ascending: false), ["Verse", "Chorus", "Bridge"])
    }

    func testLoopsBySongThenName() {
        let loops = [loop("Solo", song: "Red Moon"), loop("Intro", song: "Apex"),
                     loop("Bridge", song: "Red Moon")]
        XCTAssertEqual(sortedLoops(loops, by: .song), ["Intro", "Bridge", "Solo"])
    }

    func testLoopsByCommandTempoAscending() {
        let loops = [loop("A", command: 0.9), loop("B", command: 0.5), loop("C", command: 0.7)]
        XCTAssertEqual(sortedLoops(loops, by: .commandTempo), ["B", "C", "A"])
    }

    // MARK: - The stored key (ADR 0359 D8)

    /// The Mastery sort went with the loop's rating: a library left sorted by it opens sorted by
    /// Command, and the menu no longer offers it.
    func testALibraryLeftSortedByMasteryOpensSortedByCommand() {
        XCTAssertEqual(LoopSortKey(rawValue: "mastery"), .commandTempo)
        XCTAssertEqual(LoopSortKey.allCases.map(\.label), ["Song", "Name", "Command"])
    }

    /// The hand-written raw values read back as the keys they write, as the synthesised ones did, so
    /// a choice already stored keeps its meaning.
    func testEveryKeyReadsBackItsOwnStoredValue() {
        XCTAssertEqual(LoopSortKey.allCases.map(\.rawValue), ["song", "name", "commandTempo"])
        for key in LoopSortKey.allCases {
            XCTAssertEqual(LoopSortKey(rawValue: key.rawValue), key)
        }
        XCTAssertNil(LoopSortKey(rawValue: "Mastery"), "a stored value is matched exactly")
    }

    func testLoopSearchMatchesNameOrSong() {
        XCTAssertTrue(PracticeLibrarySort.loopMatches(loop("Chorus", song: "Red Moon"), query: "moon"))
        XCTAssertTrue(PracticeLibrarySort.loopMatches(loop("Chorus", song: "Red Moon"), query: "cho"))
        XCTAssertFalse(PracticeLibrarySort.loopMatches(loop("Chorus", song: "Red Moon"), query: "verse"))
        XCTAssertTrue(PracticeLibrarySort.loopMatches(loop("Chorus"), query: "   "))
    }

    // MARK: - Song sections (v2 close-out Slice 5)

    private func loopSections(_ items: [LoopSortFields], by key: LoopSortKey = .name,
                              ascending: Bool = true) -> [(title: String, names: [String])] {
        PracticeLibrarySort.loopSections(items, sortedBy: key, ascending: ascending) { $0 }
            .map { ($0.title, $0.items.map(\.name)) }
    }

    func testLoopSectionsGroupBySongAlphabeticallyWithItemsSortedWithin() {
        let loops = [loop("Solo", song: "Red Moon"), loop("Intro", song: "Apex"),
                     loop("Bridge", song: "Red Moon")]
        let result = loopSections(loops)
        XCTAssertEqual(result.map(\.title), ["Apex", "Red Moon"])
        XCTAssertEqual(result[0].names, ["Intro"])
        XCTAssertEqual(result[1].names, ["Bridge", "Solo"])   // name-sorted within
    }

    /// A detached loop is a leftover, not a song called nothing — it sinks to the bottom under its
    /// own header, matching the `AddRoutineUnitSheet` bucket grammar this list echoes.
    func testLoopsWithNoSongBucketLast() {
        let loops = [loop("Orphan"), loop("Intro", song: "Zebra"), loop("Verse", song: "Apex")]
        XCTAssertEqual(loopSections(loops).map(\.title), ["Apex", "Zebra", "No song"])
        XCTAssertEqual(loopSections(loops).last?.names, ["Orphan"])
    }

    func testLoopSectionsHonorTheChosenSortKeyWithinSection() {
        let loops = [loop("Slow", song: "Apex", command: 0.6),
                     loop("Fast", song: "Apex", command: 1.2)]
        XCTAssertEqual(loopSections(loops, by: .commandTempo)[0].names, ["Slow", "Fast"])
    }

    /// The descending flip reverses the loops **inside** a song, not the songs themselves: grouping
    /// is its own axis, exactly as the exercise library's template sections behave.
    func testDescendingFlipsItemsNotSectionOrder() {
        let loops = [loop("Solo", song: "Red Moon"), loop("Bridge", song: "Red Moon"),
                     loop("Intro", song: "Apex")]
        let result = loopSections(loops, ascending: false)
        XCTAssertEqual(result.map(\.title), ["Apex", "Red Moon"])
        XCTAssertEqual(result[1].names, ["Solo", "Bridge"])
    }

    func testLoopSectionsSongComparisonIsCaseInsensitive() {
        let loops = [loop("A", song: "zebra"), loop("B", song: "Apex")]
        XCTAssertEqual(loopSections(loops).map(\.title), ["Apex", "zebra"])
    }

    // MARK: - Exercises

    private func exercise(_ name: String, command: Int = 100,
                          dateAdded: Date = Date(timeIntervalSince1970: 0),
                          notesPerBeat: Int = 1,
                          template: ExerciseTemplate = .basic,
                          instrument: Instrument = .guitar) -> ExerciseSortFields {
        ExerciseSortFields(name: name, command: command, dateAdded: dateAdded,
                           notesPerBeat: notesPerBeat, template: template,
                           instrument: instrument)
    }

    private func sortedExercises(_ items: [ExerciseSortFields], by key: ExerciseSortKey,
                                 ascending: Bool = true) -> [String] {
        PracticeLibrarySort.sortedExercises(items, by: key, ascending: ascending) { $0 }.map(\.name)
    }

    func testExercisesByNameAscending() {
        let drills = [exercise("Spider"), exercise("Alternating"), exercise("Legato")]
        XCTAssertEqual(sortedExercises(drills, by: .name), ["Alternating", "Legato", "Spider"])
    }

    func testExercisesByCommandTempoAscending() {
        let drills = [exercise("A", command: 120), exercise("B", command: 80), exercise("C", command: 100)]
        XCTAssertEqual(sortedExercises(drills, by: .commandTempo), ["B", "C", "A"])
    }

    /// The regression the whole slice exists for: the seeded *Spider Walk* (80 @ sixteenths = 320
    /// notes/min) and *Chord Changes* (70 @ quarters = 70) are a 4.5× difference that raw BPM read as
    /// 14%, sorting them as near-neighbours in the wrong order.
    func testExercisesByCommandTempoRanksOnNotesPerMinuteNotBareBPM() {
        let drills = [exercise("Spider Walk", command: 80, notesPerBeat: 4),
                      exercise("Chord Changes", command: 70, notesPerBeat: 1),
                      exercise("Scale Runs", command: 80, notesPerBeat: 2)]
        XCTAssertEqual(sortedExercises(drills, by: .commandTempo),
                       ["Chord Changes", "Scale Runs", "Spider Walk"])
    }

    /// Equal note speed at different tempos (80 @ eighths and 40 @ sixteenths are both 160 npm) falls
    /// back to the bare BPM, so the order still matches the numbers on screen rather than being
    /// resolved alphabetically.
    func testEqualNotesPerMinuteFallsBackToBareBPM() {
        let drills = [exercise("Alpha", command: 80, notesPerBeat: 2),
                      exercise("Beta", command: 40, notesPerBeat: 4)]
        XCTAssertEqual(sortedExercises(drills, by: .commandTempo), ["Beta", "Alpha"])
    }

    /// A rhythm-less drill (`notesPerBeat` defaulted to 1) compares as its bare BPM rather than
    /// dropping out of the ordering.
    func testExercisesWithNoDeclaredRhythmCompareAsBareBPM() {
        let drills = [exercise("A", command: 120), exercise("B", command: 80), exercise("C", command: 100)]
        XCTAssertEqual(sortedExercises(drills, by: .commandTempo), ["B", "C", "A"])
    }

    func testExercisesByRecentlyAddedIsNewestFirst() {
        let drills = [exercise("Old", dateAdded: Date(timeIntervalSince1970: 100)),
                      exercise("New", dateAdded: Date(timeIntervalSince1970: 300)),
                      exercise("Mid", dateAdded: Date(timeIntervalSince1970: 200))]
        XCTAssertEqual(sortedExercises(drills, by: .recentlyAdded), ["New", "Mid", "Old"])
    }

    func testExercisesByRecentlyAddedDescendingIsOldestFirst() {
        let drills = [exercise("Old", dateAdded: Date(timeIntervalSince1970: 100)),
                      exercise("New", dateAdded: Date(timeIntervalSince1970: 300)),
                      exercise("Mid", dateAdded: Date(timeIntervalSince1970: 200))]
        XCTAssertEqual(sortedExercises(drills, by: .recentlyAdded, ascending: false),
                       ["Old", "Mid", "New"])
    }

    func testExerciseSearchMatchesName() {
        XCTAssertTrue(PracticeLibrarySort.exerciseMatches(exercise("Alternating picking"), query: "pick"))
        XCTAssertFalse(PracticeLibrarySort.exerciseMatches(exercise("Alternating picking"), query: "legato"))
        XCTAssertTrue(PracticeLibrarySort.exerciseMatches(exercise("Spider"), query: ""))
    }

    // MARK: - Instrument filter (ADR 0116 S4)

    func testExerciseMatchesNilInstrumentFilterMatchesEveryInstrument() {
        XCTAssertTrue(PracticeLibrarySort.exerciseMatches(exercise("Spider", instrument: .guitar),
                                                          query: "", instrument: nil))
        XCTAssertTrue(PracticeLibrarySort.exerciseMatches(exercise("Walk", instrument: .bass),
                                                          query: "", instrument: nil))
    }

    func testExerciseMatchesNarrowsToTheSelectedInstrument() {
        let bass = exercise("Walking line", instrument: .bass)
        XCTAssertTrue(PracticeLibrarySort.exerciseMatches(bass, query: "", instrument: .bass))
        XCTAssertFalse(PracticeLibrarySort.exerciseMatches(bass, query: "", instrument: .guitar))
    }

    func testExerciseMatchesRequiresBothSearchAndInstrument() {
        let bass = exercise("Walking line", instrument: .bass)
        // Right instrument, wrong search → no match; right search, wrong instrument → no match.
        XCTAssertFalse(PracticeLibrarySort.exerciseMatches(bass, query: "legato", instrument: .bass))
        XCTAssertFalse(PracticeLibrarySort.exerciseMatches(bass, query: "walk", instrument: .guitar))
        XCTAssertTrue(PracticeLibrarySort.exerciseMatches(bass, query: "walk", instrument: .bass))
    }

    func testInstrumentsPresentIsDistinctAndInCanonicalOrder() {
        // Out-of-order, with duplicates → deduped, canonical (guitar before bass).
        XCTAssertEqual(PracticeLibrarySort.instrumentsPresent([.bass, .guitar, .bass, .guitar]),
                       [.guitar, .bass])
    }

    func testInstrumentsPresentDrivesProgressiveDisclosureThreshold() {
        // Single-instrument library → count 1 → filter stays hidden.
        XCTAssertEqual(PracticeLibrarySort.instrumentsPresent([.guitar, .guitar]).count, 1)
        XCTAssertTrue(PracticeLibrarySort.instrumentsPresent([]).isEmpty)
        // Mixed → count 2 → filter appears.
        XCTAssertEqual(PracticeLibrarySort.instrumentsPresent([.guitar, .bass]).count, 2)
    }

    // MARK: - Template sections (ADR 0068, revised)

    private func sections(_ items: [ExerciseSortFields], by key: ExerciseSortKey = .name,
                          ascending: Bool = true) -> [(title: String, names: [String])] {
        PracticeLibrarySort.exerciseSections(items, sortedBy: key, ascending: ascending) { $0 }
            .map { ($0.title, $0.items.map(\.name)) }
    }

    func testSectionsGroupByTemplateWithItemsSortedWithin() {
        let drills = [exercise("Down Up", template: .strumming),
                      exercise("Major", template: .scales),
                      exercise("All Down", template: .strumming)]
        let result = sections(drills, by: .name)
        XCTAssertEqual(result.map(\.title), ["Strumming", "Scales"])   // picker order, not A→Z
        XCTAssertEqual(result[0].names, ["All Down", "Down Up"])   // name-sorted within
        XCTAssertEqual(result[1].names, ["Major"])
    }

    /// Sections follow the New exercise picker (ADR 0257 D5): Basic first, then Warm-up and the
    /// techniques, Your own practice last. Alphabetical would put Your own practice after Warm-up
    /// and Chords & Strum before Picking.
    func testSectionsFollowThePickerOrder() {
        let drills = [exercise("Own", template: .freeform), exercise("Warm", template: .warmup),
                      exercise("Legato run", template: .legato), exercise("Loose"),
                      exercise("Strum chords", template: .strumChords),
                      exercise("Alt", template: .picking)]
        XCTAssertEqual(sections(drills).map(\.title),
                       ["Basic", "Warm-up", "Picking", "Chords & Strum", "Legato", "Your own practice"])
    }

    /// A drill made under a template the picker no longer offers still sorts where `displayOrder`
    /// keeps it, after the creatable techniques and before Your own practice.
    func testARetiredTemplateKeepsItsDisplayOrderPlace() {
        let drills = [exercise("Own", template: .freeform), exercise("Fingers", template: .fingerstyle),
                      exercise("Hammer", template: .legato)]
        XCTAssertEqual(sections(drills).map(\.title), ["Legato", "Fingerstyle", "Your own practice"])
    }

    func testMenuRankFollowsDisplayOrder() {
        XCTAssertEqual(ExerciseTemplate.menuRank(.basic), 0)
        XCTAssertLessThan(ExerciseTemplate.menuRank(.picking), ExerciseTemplate.menuRank(.scales))
        XCTAssertEqual(ExerciseTemplate.menuRank(.freeform), ExerciseTemplate.displayOrder.count - 1)
    }

    func testSectionsHonorTheChosenSortKeyWithinSection() {
        let drills = [exercise("Slow", command: 60, template: .scales),
                      exercise("Fast", command: 140, template: .scales)]
        let result = sections(drills, by: .commandTempo)
        XCTAssertEqual(result[0].names, ["Slow", "Fast"])   // ascending command within the section
    }
}
