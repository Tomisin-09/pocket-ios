import Foundation

/// The quizzes' part of a restore (ADR 0378 D5): the missed questions, skipped by uid as every row is
/// (ADR 0188 D6). Its own file so the library's restore stays under the length its siblings keep to.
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
}
