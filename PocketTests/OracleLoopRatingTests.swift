import XCTest
@testable import Pocket

/// **The coach is told no loop rating** (ADR 0359 D13). A loop is measured by its command since 0359
/// and keeps no rating, but a store from before it still holds the old ones, unread. Sending one would
/// hand the coach a number the player can no longer see anywhere, so the loop's unit carries none. An
/// exercise's rating is untouched, and is the positive control: the same build sends it.
///
/// Its own class because `OracleContextTests` reached the type-body limit, as `OracleShapeContextTests`
/// and `OracleSnagContextTests` say.
@MainActor
final class OracleLoopRatingTests: XCTestCase {

    private let windowStart = Date(timeIntervalSince1970: 1_724_889_600) // Mon 29 Aug 2024, UTC

    private func at(_ dayOffset: Int, _ hour: Double) -> Date {
        windowStart.addingTimeInterval(Double(dayOffset) * 86_400 + hour * 3_600)
    }

    private func build(_ source: OracleContextSource) -> OracleContext {
        OracleContextBuilder.build(from: source,
                                   window: DateInterval(start: windowStart, duration: 7 * 86_400),
                                   promptVersion: "test-1",
                                   now: at(7, 0),
                                   calendar: Calendar(identifier: .gregorian)).context
    }

    func testALoopSendsNoRatingAndAnExerciseSendsItsOwn() throws {
        let song = Song(title: "Slow Bend", artist: "Jack Trader", duration: 200,
                        ref: SongRef(id: "song-1", source: .localFile, bookmark: nil))
        let passage = Loop(name: "Intro", start: 0.25, end: 0.35, speed: 0.75, repeats: 4)
        passage.song = song
        passage.mastery = 4   // left in the store from before ADR 0359
        passage.commandTempo = 0.8
        let drill = Exercise(name: "Spider walk")
        drill.template = .scales
        drill.mastery = 3

        var source = OracleContextSource()
        source.loops = [passage]
        source.exercises = [drill]
        source.records = [
            SessionRecord(startedAt: at(1, 9), durationSeconds: 600, kind: .loop, unitUID: passage.uid),
            SessionRecord(startedAt: at(2, 9), durationSeconds: 600, kind: .exercise, unitUID: drill.uid)
        ]

        let units = build(source).units
        let loopUnit = try XCTUnwrap(units.first { $0.kind == .loop })
        let exerciseUnit = try XCTUnwrap(units.first { $0.kind == .exercise })
        XCTAssertNil(loopUnit.mastery, "a loop's stored rating is not sent (ADR 0359 D13)")
        XCTAssertEqual(exerciseUnit.mastery, 3, "positive control: an exercise's rating still is")
    }
}
