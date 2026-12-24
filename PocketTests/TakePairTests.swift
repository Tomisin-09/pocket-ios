import SwiftData
import XCTest
@testable import Pocket

/// Which takes can be heard beside each other, and how two of them are kept (ADR 0397).
@MainActor
final class TakePairTests: XCTestCase {

    private var container: ModelContainer!
    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)

    private func makeContext() throws -> ModelContext {
        container = try ModelContainer(for: Schema(PocketStore.models),
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        return ModelContext(container)
    }

    private func makeTake(_ day: Double, seconds: TimeInterval = 10, in context: ModelContext) -> Recording {
        let take = Recording(fileName: "\(day).m4a", duration: seconds,
                             createdAt: start.addingTimeInterval(day * 86_400))
        context.insert(take)
        return take
    }

    private func here(_ fileName: String) -> Bool { true }

    private func side(_ day: Double, length: TimeInterval = 10) -> TakeSide {
        TakeSide(id: UUID(), fileName: "\(day).m4a", name: "Take \(Int(day))",
                 recorded: start.addingTimeInterval(day * 86_400), length: length)
    }

    // MARK: - Of the same thing (D1)

    func testALoopsTakesGoTogetherWhateverModeTheyWereMadeIn() throws {
        let context = try makeContext()
        let loop = Loop(name: "Riff", start: 0, end: 4, speed: 1, repeats: 4)
        let other = Loop(name: "Riff", start: 0, end: 4, speed: 1, repeats: 4)
        [loop, other].forEach(context.insert)
        let takes = (0..<4).map { makeTake(Double($0), in: context) }
        takes[0].loop = loop
        takes[0].loopRunModeRaw = LoopRunMode.ear.rawValue
        takes[1].loop = other       // the same name, another loop
        takes[2].loop = loop
        takes[3].loop = loop
        XCTAssertEqual(takes[2].others(in: takes, isHere: here).map(\.uid), [takes[3].uid, takes[0].uid],
                       "newest first, not itself")
        XCTAssertEqual(takes[1].others(in: takes, isHere: here), [])
    }

    func testATakeWithNothingInItIsntOffered() throws {
        let context = try makeContext()
        let drill = Exercise(name: "Spider Walk")
        context.insert(drill)
        let empty = makeTake(0, seconds: 0, in: context), take = makeTake(1, in: context)
        for each in [empty, take] { each.exercise = drill }
        XCTAssertEqual(take.others(in: [empty, take], isHere: here), [])
    }

    /// Restored from a backup made without recordings: the oldest takes are all there, and none of them can be heard.
    func testATakeWhoseRecordingIsntHereIsntOffered() throws {
        let context = try makeContext()
        let drill = Exercise(name: "Spider Walk")
        context.insert(drill)
        let takes = (0..<4).map { makeTake(Double($0), in: context) }
        for take in takes { take.exercise = drill }
        let kept = Set(takes.suffix(2).map(\.fileName))
        XCTAssertEqual(takes[3].others(in: takes, isHere: kept.contains).map(\.uid), [takes[2].uid])
        XCTAssertEqual(takes[0].others(in: takes, isHere: kept.contains), [], "one that's silent itself offers nothing")
    }

    /// One whose loop was deleted keeps company with the others that lost it, by the caption they were given, and not
    /// with a living loop's.
    func testTakesOutliveTheirLoopTogether() throws {
        let context = try makeContext()
        let loop = Loop(name: "Riff", start: 0, end: 4, speed: 1, repeats: 4)
        context.insert(loop)
        let takes = (0..<4).map { makeTake(Double($0), in: context) }
        for take in takes { take.ownerLabelAtTake = "Binta · Riff" }
        takes[2].loop = loop
        takes[3].ownerLabelAtTake = "Binta · Break"
        XCTAssertEqual(takes[0].others(in: takes, isHere: here).map(\.uid), [takes[1].uid])
        takes[0].ownerLabelAtTake = nil
        XCTAssertNil(takes[0].subject)
        XCTAssertEqual(takes[0].others(in: takes, isHere: here), [])
    }

    func testTheMetronomesGoTogetherAndATakeOfNothingGoesWithNone() throws {
        let context = try makeContext()
        let takes = (0..<4).map { makeTake(Double($0), in: context) }
        takes[0].isMetronome = true
        takes[1].isMetronome = true
        takes[2].isStandalone = true
        takes[3].isStandalone = true
        XCTAssertEqual(takes[0].others(in: takes, isHere: here).map(\.uid), [takes[1].uid])
        XCTAssertEqual(takes[2].others(in: takes, isHere: here), [])
    }

    // MARK: - Two of them (D2)

    func testItOffersTheFirstOneOrFromTheFirstTheLatest() {
        let all = [side(1), side(5), side(9)]
        XCTAssertEqual(TakePair.offer(beside: all[2], from: [all[1], all[0]]), all[0])
        XCTAssertEqual(TakePair.offer(beside: all[1], from: [all[2], all[0]]), all[0])
        XCTAssertEqual(TakePair.offer(beside: all[0], from: [all[2], all[1]]), all[2])
        XCTAssertNil(TakePair.offer(beside: all[0], from: []))
    }

    func testTheEarlierAlwaysComesFirst() {
        let old = side(1), middle = side(5), new = side(9)
        var pair = TakePair(new, middle)
        XCTAssertEqual([pair.earlier, pair.later], [middle, new])
        pair.replace(new, with: old)
        XCTAssertEqual([pair.earlier, pair.later], [old, middle], "the one that stayed is the later now")
        pair.replace(old, with: new)
        XCTAssertEqual([pair.earlier, pair.later], [middle, new])
    }

    // MARK: - Their places (D3)

    func testEachKeepsItsPlaceAndStartsAgainOnceItHasRunOut() {
        let old = side(1), new = side(9), another = side(5)
        var pair = TakePair(old, new)
        pair.leave(old, at: 4)
        XCTAssertEqual([pair.start(of: old), pair.start(of: new)], [4, 0])
        pair.leave(new, at: 10)
        XCTAssertEqual(pair.place(of: new), 10, "its playhead rests where it ended")
        XCTAssertEqual(pair.start(of: new), 0, "and it plays from the beginning")
        pair.replace(new, with: another)
        XCTAssertEqual(pair.place(of: old), 4, "choosing another leaves this one where it was")
        pair.startOver()
        XCTAssertEqual([pair.place(of: old), pair.place(of: another)], [0, 0])
    }

    /// A file can be a moment shorter than the length kept with it, and one that ran out still starts again.
    func testAFileShorterThanItsTakeStillStartsAgain() {
        let old = side(1), new = side(9), another = side(5)
        var pair = TakePair(old, new)
        pair.leave(old, at: 9.9, of: 9.9)
        XCTAssertEqual(pair.start(of: old), 0)
        pair.replace(new, with: another)
        XCTAssertEqual(pair.start(of: old), 0, "choosing another remembers how long this one is")
        pair.leave(old, at: 9.5, of: 9.9)
        XCTAssertEqual(pair.start(of: old), 9.5)
    }
}
