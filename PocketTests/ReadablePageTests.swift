import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// On an iPad the app's lists, forms and pages stand in one readable column, in a page that scrolls from anywhere in
/// its window (ADR 0382 D4). The column is read off the picture: what's drawn has to reach both of its edges and stop
/// there, so a screen that stretched and one that shrank to its words are both caught.
@MainActor
final class ReadablePageTests: XCTestCase {

    /// An 11-inch on its side, less its sidebar.
    private let size = CGSize(width: 914, height: 790)
    private var container: ModelContainer!
    private var access = PlanAccess.payOnce
    var context: ModelContext { container.mainContext }

    override func setUp() async throws {
        container = try ModelContainer(for: Schema(PocketStore.models),
                                       configurations: .init(isStoredInMemoryOnly: true))
    }

    override func tearDown() async throws { container = nil }

    // MARK: - Practice

    func testPracticesLibraries() async throws {
        let song = Song.sample()
        context.insert(song)
        let templates: [ExerciseTemplate] = [.basic, .strumming, .picking, .basic, .strumming, .picking]
        for (index, template) in templates.enumerated() {
            context.insert(Exercise(name: "Drill \(index + 1)", template: template))
            context.insert(Routine(name: "Routine \(index + 1)"))
            let loop = Loop(name: "Riff \(index + 1)", start: 0.1, end: 0.2, speed: 1, repeats: 4)
            context.insert(loop)
            loop.song = song
        }
        try await fillsTheColumn(RoutineLibraryView(), "Routines")
        try await fillsTheColumn(ExerciseLibraryView(), "Exercises")
        try await fillsTheColumn(LoopLibraryView(), "Loops")
    }

    func testARoutineAndItsBlocks() async throws {
        let routine = Routine(name: "Morning"), drill = Exercise(name: "Triads", template: .basic)
        let own = Exercise.commandAnchored(name: "Sight-reading", command: 90, template: .freeform)
        context.insert(routine)
        context.insert(drill)
        context.insert(own)
        for order in 0..<4 {
            let block = RoutineItem.item(drill, order: order)
            context.insert(block)
            block.routine = routine
        }
        try context.save()
        try await fillsTheColumn(RoutineDetailView(container: container, existing: routine), "A routine")
        try await fillsTheColumn(RoutineDetailView(container: container, existing: routine), "Start, under a routine",
                                 rows: 700..<780)
        try await fillsTheColumn(ExerciseBlockPreview(exercise: drill, plannedMinutes: 5,
                                                      usesAuthoredLength: .constant(false),
                                                      recordsTake: .constant(false)), "A drill's block")
        try await fillsTheColumn(FreeformBlockPreview(exercise: own), "A block of your own")
        try await fillsTheColumn(FreeformRunView(exercise: own), "Your own practice")
    }

    /// Without the plan, one somebody sent is a page to read (ADR 0393).
    func testARoutineYouWereSent() async throws {
        access = .none
        let routine = Routine(name: "Open mic"), drill = Exercise(name: "Triads", template: .basic)
        routine.receivedFrom = "Ade"
        drill.notes = String(repeating: "Slow hands first, and don’t chase the tempo. ", count: 24)
        context.insert(routine)
        context.insert(drill)
        for order in 0..<6 {
            let block = RoutineItem.item(drill, order: order)
            context.insert(block)
            block.routine = routine
        }
        try context.save()
        let page = RoutineDetailView(container: container, existing: routine)
        try await fillsTheColumn(page, "A routine you were sent")
        try await fillsTheColumn(page, "Start, under it", rows: 720..<780)
        try await fillsTheColumn(SentExerciseView(exercise: drill), "An exercise that came in it", rows: 100..<300)
        try await fillsTheColumn(PracticeView(), "Practice's wall, with what was sent above it", rows: 100..<300)
        drill.receivedFrom = ""
        let read = ExerciseRunScreen(exercise: drill)
        try await fillsTheColumn(read, "An exercise sent on its own", rows: 200..<300)
        try await fillsTheColumn(read, "Start, under that", rows: 720..<780)
    }

    func testALoopsOtherScreens() async throws {
        let song = Song.sample(), loop = Loop(name: "Verse riff", start: 0.2, end: 0.35, speed: 1, repeats: 4)
        let take = Recording(fileName: "none.m4a", duration: 42, loop: loop)
        context.insert(song)
        context.insert(loop)
        loop.song = song
        context.insert(take)
        try await fillsTheColumn(EarTrainingScreen(loop: loop), "Active listening")
        try await fillsTheColumn(ImproviseScreen(loop: loop), "Improvise")
        try await fillsTheColumn(TakeDetailView(take: take, player: RecordingPlayer()) {}, "A take")
        let both = [take, Recording(fileName: "older.m4a", duration: 40, loop: loop)].map(TakeSide.init)
        try await fillsTheColumn(ThenAndNowView(pair: TakePair(both[0], both[1]), takes: both), "Then and now")
        // Its Play along is the one part as wide as the column, pinned to the bottom.
        try await fillsTheColumn(SongPlayAlongView(song: song), "Playing along", rows: 700..<780, scrolls: false)
        // In a routine: the block before it runs, and the two that run without a step chart.
        try await fillsTheColumn(RampLessBlockPreview(loop: loop, mode: .ear), "A listening block")
        try await fillsTheColumn(LoopBlockPreview(loop: loop, usesAuthoredLength: .constant(false),
                                                  recordsTake: .constant(false)), "A loop's block")
        let playing = RoutineRunContext(stageIndex: 1, stageCount: 4, autoStart: false, canGoBack: true,
                                        onBack: {}, onSkip: {}, onFinished: {}, onExit: {})
        try await fillsTheColumn(EarLoopRunView(loop: loop, routineContext: playing), "Listening in a routine")
        try await fillsTheColumn(ImproviseLoopRunView(loop: loop, routineContext: playing), "Improvising in a routine")
    }

    // MARK: - The Toolkit and Settings

    func testTheToolkitsScreens() async throws {
        for index in 0..<9 {
            context.insert(SavedChord(ChordVoicing("C\(index)", frets: [3, 3, 2, 0, 1, 0])))
            context.insert(SavedProgression(ProgressionDraft(name: "Changes \(index)", tonic: 7,
                                                             steps: [ProgressionStep(9, .minor), ProgressionStep(5)])))
            context.insert(WrittenTab(title: "Riff \(index)"))
            context.insert(ReferenceLink(title: "Lesson \(index)", urlString: "https://example.com/\(index)"))
        }
        try context.save()
        let reference = try XCTUnwrap(context.fetch(FetchDescriptor<ReferenceLink>()).first)
        let chord = try XCTUnwrap(context.fetch(FetchDescriptor<SavedChord>()).first)
        try await fillsTheColumn(MyChordsView(), "My chords")
        try await fillsTheColumn(MyChordDetailView(chord: chord), "A chord")
        try await fillsTheColumn(MyProgressionsView(), "My progressions")
        try await fillsTheColumn(ProgressionBuilderView(), "A progression")
        try await fillsTheColumn(MyTabsView(), "My tabs")
        try await fillsTheColumn(ReferencesLibraryView(), "References")
        try await fillsTheColumn(ReferenceSourceView(anchor: reference.uid), "A reference")
        try await fillsTheColumn(GlossaryView(), "Glossary")
        try await fillsTheColumn(FAQView(), "Help & FAQs")
        try await fillsTheColumn(CustomChordSheet(onInsert: { _ in }), "Building a chord", scrolls: false)
    }

    func testSettingsPages() async throws {
        try await fillsTheColumn(SettingsView(), "Settings")
        try await fillsTheColumn(ThemeSettingsView(), "Theme")
        try await fillsTheColumn(AppIconSettingsView(), "App Icon")
        try await fillsTheColumn(GenreMultiSelectView(selection: .constant([])), "Genres")
        try await fillsTheColumn(SoundCreditsView(), "Sound credits")
    }

    // MARK: - The Library, the Journal and the practice log

    func testTheLibraryAndTheJournal() async throws {
        for index in 0..<9 {
            let song = Song.sample()
            song.title = "Song \(index)"
            context.insert(song)
            context.insert(JournalEntry(text: "What to try next time on song \(index).", kind: .note,
                                        masteryAtEntry: nil, commandTempoAtEntry: nil))
        }
        try context.save()
        try await fillsTheColumn(LibraryView(), "Library")
        try await fillsTheColumn(JournalTabView(), "Journal")
    }

    func testThePracticeLogsPages() async throws {
        let now = Date.now, month = try XCTUnwrap(Calendar.current.dateInterval(of: .month, for: now))
        for index in 0..<6 {
            context.insert(PracticeRun(startedAt: now.addingTimeInterval(-1200 * Double(index + 1)),
                                       durationSeconds: 900, kind: .exercise, unitLabel: "Drill \(index + 1)"))
        }
        try context.save()
        let records = try context.fetch(FetchDescriptor<PracticeRun>()).map(\.record), names = PracticeBreakdown.Names()
        try await fillsTheColumn(PracticeLogView(), "Practice log")
        try await fillsTheColumn(WhenYouPlayView(records: records, month: month, monthTitle: "This month"),
                                 "When you play")
        try await fillsTheColumn(PracticeLogGoalsView(records: records, names: names, month: month,
                                                      monthTitle: "This month"), "Goals")
    }

    // MARK: - Bars

    /// Pinned over a list, each on a ground of its own as wide as the window. *Start* is with the routine, above.
    func testBarsStandInTheColumnToo() async throws {
        let undo = RowDeletionCoordinator()
        undo.request(PocketRowDelete(id: UUID(), name: "Slow Bend") {})
        try await fillsTheColumn(PocketColor.background.pocketRowUndoHost(undo), "The Undo toast", rows: 700..<790,
                                 scrolls: false)
        let trail = [FolderCrumb(name: "Exercises", path: ""), FolderCrumb(name: "Chords", path: "Chords")]
        try await fillsTheColumn(atTheTop(FolderBrowseBar(crumbs: trail) { _ in }), "The folder trail",
                                 rows: 4..<300, scrolls: false, toTheRight: false)
        let filter = InstrumentFilterBar(instruments: [.guitar, .bass], selection: .constant(nil))
        try await fillsTheColumn(atTheTop(filter), "The instrument filter", rows: 4..<300, scrolls: false,
                                 toTheRight: false)
        let own = Exercise.commandAnchored(name: "Sight-reading", command: 90, template: .freeform)
        context.insert(own)
        let playing = RoutineRunContext(stageIndex: 1, stageCount: 4, autoStart: false, canGoBack: true,
                                        plannedMinutes: 5, onBack: {}, onSkip: {}, onFinished: {}, onExit: {})
        try await fillsTheColumn(FreeformRunView(exercise: own, routineContext: playing), "The time left and Done",
                                 rows: 725..<760, scrolls: false)
    }

    func atTheTop(_ bar: some View) -> some View {
        PocketColor.background.ignoresSafeArea().safeAreaInset(edge: .top) { bar }
    }

    // MARK: - Reading the picture

    /// What the app hands every screen (`PocketApp`).
    func handed(_ screen: some View) -> some View {
        screen.modelContainer(container)
            .environment(PlanStore(preview: access))
            .environment(PracticeReminder(defaults: UserDefaults(suiteName: "ReadablePageTests") ?? .standard,
                                          centre: nil))
            .environment(DiagnosticsRecorder(usesSystemMetrics: false, seeded: []))
    }

    /// Under the bars and above a search field at the bottom, unless the screen says where to look.
    /// - Parameter toTheRight: false for a bar whose chips start at the column's left and stop where they stop.
    func fillsTheColumn(_ screen: some View, _ name: String, rows: Range<Int> = 200..<660, scrolls: Bool = true,
                        toTheRight: Bool = true,
                        file: StaticString = #filePath, line: UInt = #line) async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.overrideUserInterfaceStyle = .dark
        window.frame = CGRect(origin: .zero, size: size)
        window.rootViewController = UIHostingController(rootView: handed(NavigationStack { screen })
            .frame(width: size.width, height: size.height))
        window.isHidden = false
        defer { window.isHidden = true }
        let column = 107...807, edge = 48
        var drawn: ClosedRange<Int>?
        for _ in 0..<30 {
            try await Task.sleep(for: .milliseconds(100))
            drawn = try reach(of: window, in: rows)
            guard let drawn, drawn.lowerBound <= column.lowerBound + edge,
                  !toTheRight || drawn.upperBound >= column.upperBound - edge else { continue }
            break
        }
        let found = try XCTUnwrap(drawn, "\(name): nothing is drawn", file: file, line: line)
        XCTAssertGreaterThanOrEqual(found.lowerBound, column.lowerBound - 1, "\(name): past the left",
                                    file: file, line: line)
        XCTAssertLessThanOrEqual(found.upperBound, column.upperBound + 1, "\(name): past the right",
                                 file: file, line: line)
        XCTAssertLessThanOrEqual(found.lowerBound, column.lowerBound + edge, "\(name): short of the left",
                                 file: file, line: line)
        if toTheRight {
            XCTAssertGreaterThanOrEqual(found.upperBound, column.upperBound - edge, "\(name): short of the right",
                                        file: file, line: line)
        }
        if scrolls {
            XCTAssertEqual(widestScroller(in: window), size.width,
                           "\(name): a drag beside the column doesn't scroll it", file: file, line: line)
        }
    }

    /// The page itself, not a strip inside one of its rows.
    private func widestScroller(in view: UIView) -> CGFloat {
        let own = view is UIScrollView ? view.convert(view.bounds, to: nil).width : 0
        return view.subviews.reduce(own) { max($0, widestScroller(in: $1)) }
    }

    /// The first and last column of points where anything but the page's own colour is drawn. `inside` looks between two
    /// points across, for a bar whose ground is a colour of its own.
    func reach(of window: UIWindow, in rows: Range<Int>, inside: Range<Int>? = nil) throws -> ClosedRange<Int>? {
        let size = window.bounds.size, width = Int(size.width), height = Int(size.height)
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let picture = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let sheet = try XCTUnwrap(CGContext(data: &pixels, width: width, height: height, bitsPerComponent: 8,
                                            bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        sheet.draw(try XCTUnwrap(picture.cgImage), in: CGRect(x: 0, y: 0, width: width, height: height))
        let across = inside ?? 0..<width
        func differs(_ col: Int, _ row: Int) -> Bool {
            let here = (row * width + col) * 4, page = (rows.lowerBound * width + across.lowerBound + 2) * 4
            return (0..<3).contains { abs(Int(pixels[here + $0]) - Int(pixels[page + $0])) > 8 }
        }
        let drawn = across.filter { col in rows.contains { differs(col, $0) } }
        guard let first = drawn.first, let last = drawn.last else { return nil }
        return first...last
    }
}
