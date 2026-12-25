import SwiftData
import XCTest
@testable import Pocket

/// What the widgets are told (ADR 0396 D2, D3): the song practised last, what the Metronome last played and how the
/// tuner is set, each in the words the app uses for it.
@MainActor
final class WidgetSnapshotTests: XCTestCase {

    private var container: ModelContainer!

    private func makeContext() throws -> ModelContext {
        container = try ModelContainer(for: Schema(PocketStore.models),
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return ModelContext(container)
    }

    private func makeDefaults(_ name: String = #function) throws -> UserDefaults {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        addTeardownBlock { defaults.removePersistentDomain(forName: name) }
        return defaults
    }

    private func makeSong(_ title: String, practised: Date?, in context: ModelContext) -> Song {
        let song = Song(title: title, artist: "Jack Trader", duration: 100, amplitudes: [0.1, 0.4, 0.2, 0.8],
                        lastPracticed: practised, ref: SongRef(id: title, source: .localFile, bookmark: nil))
        context.insert(song)
        return song
    }

    private func snapshot(_ context: ModelContext, _ defaults: UserDefaults) -> WidgetSnapshot {
        WidgetSnapshot(context: context, theme: .harvest, defaults: defaults)
    }

    // MARK: - The song

    /// The same song Home's card offers, whatever order they went in.
    func testTheSongIsTheOnePractisedLast() throws {
        let context = try makeContext(), now = Date.now
        _ = makeSong("Never", practised: nil, in: context)
        _ = makeSong("Yesterday", practised: now.addingTimeInterval(-86_400), in: context)
        let newest = makeSong("Today", practised: now, in: context)
        _ = makeSong("Last week", practised: now.addingTimeInterval(-600_000), in: context)
        try context.save()

        let song = try XCTUnwrap(snapshot(context, makeDefaults()).song)
        XCTAssertEqual(song.id, newest.sourceID)
        XCTAssertEqual(song.title, "Today")
        XCTAssertEqual(song.artist, "Jack Trader")
        let all = try context.fetch(FetchDescriptor<Song>())
        XCTAssertEqual(HomeFeed.mostRecentlyPracticed(all, practicedAt: \.lastPracticed)?.sourceID, song.id,
                       "the widget and Home offer different songs")
    }

    func testASongNeverPractisedIsntOffered() throws {
        let context = try makeContext()
        _ = makeSong("Never", practised: nil, in: context)
        try context.save()
        XCTAssertNil(snapshot(context, try makeDefaults()).song)
    }

    /// Where each loop lies along the song, in the colour the player draws it in. Against the model's own seconds, so
    /// a loop's ends can't be taken for something they aren't.
    func testTheLoopsLieWhereTheyDoInTheSong() throws {
        let context = try makeContext()
        let song = makeSong("Binta", practised: .now, in: context)
        let first = Loop(name: "Riff", start: 0.25, end: 0.5, speed: 1, repeats: 4)
        let second = Loop(name: "Break", start: 0.9, end: 1.4, speed: 1, repeats: 4)
        second.customColorHex = "#112233"
        for loop in [second, first] {
            context.insert(loop)
            song.loops.append(loop)
        }
        let loops = try XCTUnwrap(snapshot(context, makeDefaults()).song).loops
        XCTAssertEqual(loops.map(\.start), [0.25, 0.9])
        XCTAssertEqual(loops[0].start * song.duration, first.startSeconds, accuracy: 0.001)
        XCTAssertEqual(loops[0].end * song.duration, first.endSeconds, accuracy: 0.001)
        XCTAssertEqual(loops.map(\.end), [0.5, 1], "one that runs past the end stops at it")
        XCTAssertEqual(loops.map(\.hex), [nil, "#112233"])
        XCTAssertEqual(PocketColor.loopPalette[loops[0].slot], LoopColor.color(for: first, among: song.loops))
    }

    /// The card's own words for how fast the loops are, or none before one is measured.
    func testTheSpeedIsHomesSpeed() throws {
        let context = try makeContext()
        let song = makeSong("Binta", practised: .now, in: context)
        XCTAssertNil(try XCTUnwrap(snapshot(context, makeDefaults()).song).speed)
        let loop = Loop(name: "Riff", start: 0, end: 0.1, speed: 1, repeats: 4)
        loop.commandTempo = 0.75
        context.insert(loop)
        song.loops.append(loop)
        let told = try XCTUnwrap(snapshot(context, makeDefaults()).song)
        XCTAssertEqual(told.speed, song.speedReading?.stripLabel)
        XCTAssertNotNil(told.speed)
        XCTAssertEqual(told.spokenSpeed, song.speedReading?.accessibilityLabel)
    }

    // MARK: - The waveform

    func testTheBarsAreTheLoudestOfTheirStretch() {
        XCTAssertEqual(WidgetSnapshot.bars([0.1, 0.4, 0.2, 0.8], count: 2), [128, 255])
        XCTAssertEqual(WidgetSnapshot.bars([0.5, 0.25], count: 72), [255, 128], "never more bars than there are peaks")
        XCTAssertEqual(WidgetSnapshot.bars(Array(repeating: 1, count: 1_000)).count, WidgetSnapshot.barCount)
    }

    /// A silent file, an empty one, and a peak that isn't a number, which would otherwise trap.
    func testBarsWithNothingToDraw() {
        XCTAssertEqual(WidgetSnapshot.bars([]), [])
        XCTAssertEqual(WidgetSnapshot.bars([0, 0]), [])
        XCTAssertEqual(WidgetSnapshot.bars([.nan, 1, -3], count: 3), [0, 255, 0])
        XCTAssertEqual(WidgetSnapshot.bars([.infinity, 0.5], count: 2), [0, 255])
    }

    // MARK: - The tools

    /// Day one says what each tool opens on.
    func testBeforeEitherToolIsUsedTheySayHowTheyOpen() throws {
        let told = snapshot(try makeContext(), try makeDefaults())
        XCTAssertEqual(told.click, WidgetSnapshot.LastClick(bpm: 90, marking: "Andante", meter: "4/4"))
        XCTAssertEqual(told.click.bpm, StandaloneMetronomeEngine(band: .metronome).bpm)
        XCTAssertEqual(told.tuner, WidgetSnapshot.TunerSetting(line: "Standard · A440",
                                                               strings: ["E", "A", "D", "G", "B", "e"]))
        XCTAssertEqual(told.theme, .harvest)
    }

    func testTheTunerSaysHowItsSet() throws {
        let context = try makeContext(), defaults = try makeDefaults()
        defaults.set("Drop D", forKey: AppSettings.Key.tunerTuning)
        defaults.set(432, forKey: AppSettings.Key.tunerReferenceA)
        XCTAssertEqual(snapshot(context, defaults).tuner,
                       WidgetSnapshot.TunerSetting(line: "Drop D · A432", strings: ["D", "A", "D", "G", "B", "e"]))
        defaults.set(TunerMode.chromatic.rawValue, forKey: AppSettings.Key.tunerMode)
        XCTAssertEqual(snapshot(context, defaults).tuner,
                       WidgetSnapshot.TunerSetting(line: "Chromatic · A432", strings: []))
        defaults.set(9_000, forKey: AppSettings.Key.tunerReferenceA)
        XCTAssertEqual(snapshot(context, defaults).tuner.line, "Chromatic · A446", "held to the tuner's range")
    }

    // MARK: - The reminders (ADR 0406)

    private func makeRoutine(_ name: String, in context: ModelContext) -> Routine {
        let routine = Routine(name: name), drill = Exercise(name: "Spider Walk")
        drill.template = .warmup
        context.insert(drill)
        context.insert(routine)
        routine.items = [.item(drill, order: 0), .rest(order: 1)]
        return routine
    }

    /// The ones that will go off, by name, in the words the routine's page and its notification use. Not one that's off, has
    /// no days, or has lost its routine.
    func testTheRemindersAreTheOnesThatWillGoOff() throws {
        let context = try makeContext()
        let evening = makeRoutine("Evening", in: context), nameless = makeRoutine("", in: context)
        let morning = makeRoutine("Chords", in: context)
        let off = makeRoutine("Off", in: context), noDays = makeRoutine("No days", in: context)
        try context.save()
        let reminder = PracticeReminder(defaults: try makeDefaults(), usesSystemNotifications: false)
        let schedule = PracticeReminderPlan.Schedule(isOn: true, weekdays: [2, 5], hour: 18, minute: 30)
        for uid in [evening.uid, nameless.uid, morning.uid, UUID()] {
            reminder.setSchedule(schedule, for: uid, name: "", blockCount: 2)
        }
        reminder.setSchedule(.init(isOn: false, weekdays: [2], hour: 7, minute: 0), for: off.uid, name: "",
                             blockCount: 2)
        reminder.setSchedule(.init(isOn: true, weekdays: [], hour: 7, minute: 0), for: noDays.uid, name: "",
                             blockCount: 2)

        let told = WidgetSnapshot.Reminders(reminder, in: context, isLocked: true, isSilent: false)
        XCTAssertEqual(told.routines.map(\.name), ["Chords", "Evening", "Your routine"])
        XCTAssertEqual(told.routines.map(\.id), [morning.uid, evening.uid, nameless.uid])
        let first = try XCTUnwrap(told.routines.first)
        XCTAssertEqual(first.schedule, schedule)
        XCTAssertEqual(first.symbols, ["flame", "pause.fill"])
        let minutes = PracticePlanner.estimatedMinutes(forRoutine: morning)
        XCTAssertEqual(first.size, RoutineSizeLine.text(blocks: 2, minutes: minutes))
        XCTAssertEqual(first.shortSize, RoutineSizeLine.short(blocks: 2, minutes: minutes))
        XCTAssertTrue(told.isLocked)
        XCTAssertFalse(told.isSilent)
    }

    /// The gallery's example is the routine the app comes with, as the widget says it once it has a reminder.
    func testTheGallerysRoutineIsTheStarters() throws {
        let example = try XCTUnwrap(WidgetSnapshot.example.reminders?.routines.first)
        let spec = try XCTUnwrap(RoutinePresets.specs.first { $0.slug == RoutinePresets.starterSlug })
        let drills = PracticePresets.makeExercises(PracticePresets.firstRunSpecs)
        let named = Dictionary(uniqueKeysWithValues: drills.map { ($0.name, $0) })
        let starter = try XCTUnwrap(RoutinePresets.makeRoutine(spec, resolving: named))
        XCTAssertEqual(starter.orderedItems.count, spec.blocks.count, "one of its drills isn't in the first run")
        let real = WidgetSnapshot.RemindedRoutine(starter, schedule: example.schedule)
        XCTAssertEqual([example.name, example.size, example.shortSize], [real.name, real.size, real.shortSize])
        XCTAssertEqual(example.symbols, real.symbols)
    }

    // MARK: - The file

    private func makeFolder() -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: "widgets-\(UUID().uuidString)")
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
        return folder
    }

    /// Everything goes across whole, the file is written only when it says something new, and it's in no backup.
    func testTheFileCarriesEverythingAndIsWrittenOnlyWhenItChanges() throws {
        let folder = makeFolder()
        var told = WidgetSnapshot.example
        told.theme = .cold
        XCTAssertNil(WidgetSnapshot.read(from: folder), "nothing before the first write")
        XCTAssertTrue(try told.write(to: folder))
        XCTAssertEqual(WidgetSnapshot.read(from: folder), told)
        XCTAssertFalse(try told.write(to: folder), "the same again needs no redraw")
        told.click.bpm = 97
        XCTAssertTrue(try told.write(to: folder))
        XCTAssertEqual(WidgetSnapshot.read(from: folder)?.click.bpm, 97)
        XCTAssertEqual(try folder.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup, true)
    }

    /// One written before the click could be started from outside says nothing about it, and still reads (ADR 0405).
    func testAFileFromBeforeTheClickSaidItsGoingStillReads() throws {
        let folder = makeFolder()
        XCTAssertTrue(try WidgetSnapshot().write(to: folder))
        let file = try Data(contentsOf: folder.appending(path: WidgetSnapshot.fileName))
        XCTAssertFalse(try XCTUnwrap(String(bytes: file, encoding: .utf8)).contains("isOn"))
        XCTAssertEqual(WidgetSnapshot.read(from: folder)?.click.isGoing, false)
    }

    /// Nor does one from before there was a reminder's widget, which draws as nothing set (ADR 0406).
    func testAFileFromBeforeTheReminderStillReads() throws {
        let folder = makeFolder()
        XCTAssertTrue(try WidgetSnapshot(theme: .cold).write(to: folder))
        let file = try Data(contentsOf: folder.appending(path: WidgetSnapshot.fileName))
        XCTAssertFalse(try XCTUnwrap(String(bytes: file, encoding: .utf8)).contains("reminders"))
        XCTAssertEqual(WidgetSnapshot.read(from: folder)?.theme, .cold)
    }

    func testAFileThatCantBeReadIsNoFile() throws {
        let folder = makeFolder()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("{\"theme\":\"puce\"}".utf8).write(to: folder.appending(path: WidgetSnapshot.fileName))
        XCTAssertNil(WidgetSnapshot.read(from: folder))
        XCTAssertTrue(try WidgetSnapshot().write(to: folder), "and the next write replaces it")
        XCTAssertEqual(WidgetSnapshot.read(from: folder), WidgetSnapshot())
    }
}
