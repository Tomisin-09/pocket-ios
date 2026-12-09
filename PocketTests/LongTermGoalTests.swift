import SwiftData
import XCTest
@testable import Pocket

/// The long-term goal model and its ordering store (ADR 0171). The echo on the Practice log these
/// tests also covered was replaced by its Goals screen (ADR 0351 D6), tested in `PracticeGoalsTests`.
///
/// `LongTermGoal` is a `@Model`, but every object here is **uninserted** — the XCTest host's
/// container has its own traps (`docs/swiftdata-gotchas.md`) and none of this behaviour needs a
/// store: `order` is a plain attribute and the store helpers are pure list arithmetic.
final class LongTermGoalTests: XCTestCase {

    private func goal(_ title: String, order: Int, skills: [String] = ["pick.alternate"],
                      isMet: Bool = false) -> LongTermGoal {
        LongTermGoal(title: title, skillIDs: skills, order: order, isMet: isMet)
    }

    // MARK: - The absent field

    /// The decision this tier turns on (ADR 0171 D1): **there is no date to be late against.** A
    /// reflective property is only structural if the column doesn't exist, so this pins the shape of
    /// the model rather than a behaviour — if someone adds a deadline, this is what says no.
    func testTheModelCarriesNoHorizonOfAnyKind() {
        let mirror = Mirror(reflecting: goal("Play a song", order: 0))
        let dateFields = mirror.children.compactMap(\.label).filter { label in
            ["deadline", "targetDate", "dueDate", "horizon", "byWhen", "endDate"].contains(label)
        }
        XCTAssertTrue(dateFields.isEmpty, "a long-term goal must have no horizon: found \(dateFields)")
    }

    // MARK: - Projection

    func testProjectionTakesItsWeightFromRankNotFromAStoredField() {
        XCTAssertEqual(goal("Top", order: 0).plannerProjection.weight,
                       LongTermRank.weight(forOrder: 0), accuracy: 0.0001)
        XCTAssertEqual(goal("Third", order: 2).plannerProjection.weight,
                       LongTermRank.weight(forOrder: 2), accuracy: 0.0001)
    }

    /// The projection carries the goal's own `uid`, because `SessionBuilder.roundRobin` deals on it
    /// — two goals sharing a uid would collapse into one and silently lose a share of the session.
    func testProjectionCarriesTheGoalsOwnIdentity() {
        let one = goal("One", order: 0), two = goal("Two", order: 1)
        XCTAssertEqual(one.plannerProjection.uid, one.uid)
        XCTAssertNotEqual(one.plannerProjection.uid, two.plannerProjection.uid)
    }

    func testProjectionCarriesMetSoTheDeriverCanSkipIt() {
        XCTAssertTrue(goal("Done", order: 0, isMet: true).plannerProjection.isMet)
    }

    // MARK: - Ordering

    func testRankOrderSortsByOrderRegardlessOfInsertionOrder() {
        let third = goal("Third", order: 2), first = goal("First", order: 0), second = goal("Second", order: 1)
        XCTAssertEqual(LongTermGoalStore.inRankOrder([third, first, second]).map(\.title),
                       ["First", "Second", "Third"])
    }

    func testMovingRenumbersContiguouslyFromZero() {
        let goals = (0..<4).map { goal("G\($0)", order: $0) }
        LongTermGoalStore.move(from: IndexSet(integer: 3), to: 0, in: goals)
        XCTAssertEqual(LongTermGoalStore.inRankOrder(goals).map(\.title), ["G3", "G0", "G1", "G2"])
        XCTAssertEqual(LongTermGoalStore.inRankOrder(goals).map(\.order), [0, 1, 2, 3])
    }

    /// A gap in `order` is not cosmetic: `LongTermRank` steps per position, so a hole would make two
    /// adjacent goals pull as if a rank apart when they aren't.
    func testRenumberClosesGapsLeftByADelete() {
        let survivors = [goal("A", order: 0), goal("C", order: 2), goal("D", order: 5)]
        LongTermGoalStore.renumber(survivors)
        XCTAssertEqual(survivors.map(\.order), [0, 1, 2])
    }

    func testRankingOmitsMetGoals() {
        let live = goal("Live", order: 0)
        let done = goal("Done", order: 1, isMet: true)
        let alsoLive = goal("Also live", order: 2)
        XCTAssertEqual(LongTermGoalStore.ranking([live, done, alsoLive]), [live.uid, alsoLive.uid])
    }
}
