import Foundation
import SwiftData

/// **The quickest a timed round has been** (ADR 0435 D4): which round, how long it took with what its misses added, and when. A
/// row is one time that was set, and it's never changed: a quicker one takes its place. So there's one a round and no history,
/// nothing to chart and nothing to fall behind. Only a round's list, its end and the backup read it.
///
/// Model discipline per ADR 0011/0036: a business `uid`, primitive columns, and a declaration default on every other
/// non-optional attribute. A brand-new entity is additive, so registering it costs no migration (ADR 0189).
@Model
final class QuizBestTime {
    /// Stable business id: the archive's key (never `persistentModelID`, ADR 0090).
    var uid: UUID
    /// Its puzzles' raw values, as `QuizTimedRound.key` joins them, so a round's times are found without decoding the others'.
    var quizzesRaw: String = ""
    /// The round, `QuizTimedRound` as JSON.
    var roundJSON: Data = Data()
    /// Whole seconds, as the round's clock showed them.
    var seconds: Int = 0
    var setAt: Date = Date.distantPast

    init(uid: UUID = UUID(), quizzesRaw: String, roundJSON: Data, seconds: Int, setAt: Date) {
        self.uid = uid
        self.quizzesRaw = quizzesRaw
        self.roundJSON = roundJSON
        self.seconds = seconds
        self.setAt = setAt
    }

    /// The round, or `nil` when this build can't read all of it, as one a later build timed.
    var round: QuizTimedRound? { try? JSONDecoder().decode(QuizTimedRound.self, from: roundJSON) }
}

/// Reading and writing the quickest times. A row this build can't read is left as it is, for one that can.
@MainActor
enum QuizTimeKeeper {
    /// The quickest a round has been, or `nil` when it has never been timed to its end.
    static func quickest(_ round: QuizTimedRound, in context: ModelContext) -> Int? {
        quickest(round, among: rows(of: round, in: context))
    }

    /// The same, from times already fetched.
    static func quickest(_ round: QuizTimedRound, among times: [QuizBestTime]) -> Int? {
        times.filter { $0.round == round }.map(\.seconds).min()
    }

    /// Keep a finished round's time where it's quicker than any before it, and say what it had to beat. The caller saves.
    @discardableResult
    static func keep(_ seconds: Int, for round: QuizTimedRound, at date: Date, in context: ModelContext) -> Int? {
        let earlier = rows(of: round, in: context).filter { $0.round == round }
        let before = earlier.map(\.seconds).min()
        guard seconds < before ?? .max, let json = try? JSONEncoder().encode(round) else { return before }
        for row in earlier { context.delete(row) }
        context.insert(QuizBestTime(quizzesRaw: round.key, roundJSON: json, seconds: seconds, setAt: date))
        return before
    }

    /// The times of its puzzles, whatever they were set to ask. There can be two for one round after a restore: the quicker counts,
    /// and the next quicker time clears them both.
    private static func rows(of round: QuizTimedRound, in context: ModelContext) -> [QuizBestTime] {
        (try? context.fetch(FetchDescriptor(predicate: ofItsPuzzles(round)))) ?? []
    }

    static func ofItsPuzzles(_ round: QuizTimedRound) -> Predicate<QuizBestTime> {
        let key = round.key
        return #Predicate { $0.quizzesRaw == key }
    }
}
