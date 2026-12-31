import Foundation

/// The quizzes' part of a restore (ADR 0378 D5): the missed questions, and the quickest times (ADR 0435 D4), skipped by uid as
/// every row is (ADR 0188 D6). Its own file so the library's restore stays under the length its siblings keep to.
@MainActor
extension ArchiveRestoreWriter {
    /// A row lands with its question as the backup carries it. One this build can't read still lands, and
    /// waits for a build that can, as it would have in the store.
    static func addMissedQuizQuestions(_ records: [MissedQuizQuestionRecord],
                                       existing: RestoreExistingKeys,
                                       into landing: inout RestoredLibrary) {
        var seen = Set<UUID>()
        for record in records where !existing.missedQuizQuestionUIDs.contains(record.uid) {
            guard seen.insert(record.uid).inserted, let json = templateData(record.question) else { continue }
            landing.missedQuizQuestions.append(MissedQuizQuestion(uid: record.uid, quizRaw: record.quiz,
                                                                  questionJSON: json, missedAt: record.missedAt))
        }
    }

    /// A time lands beside any the library already has for the same round, and the quicker of them counts (`QuizTimeKeeper`), so
    /// restoring never makes a round slower.
    static func addQuizBestTimes(_ records: [QuizBestTimeRecord],
                                 existing: RestoreExistingKeys,
                                 into landing: inout RestoredLibrary) {
        var seen = Set<UUID>()
        for record in records where !existing.quizBestTimeUIDs.contains(record.uid) {
            guard seen.insert(record.uid).inserted, let json = templateData(record.round) else { continue }
            landing.quizBestTimes.append(QuizBestTime(uid: record.uid, quizzesRaw: record.quizzes, roundJSON: json,
                                                      seconds: record.seconds, setAt: record.setAt))
        }
    }
}
