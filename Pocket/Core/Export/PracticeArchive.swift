import Foundation

/// Everything a player has built, as a plain value tree — the payload of `practice.json` inside an
/// exported archive (ADR 0181).
///
/// **No `@Model` conforms to `Codable`, and none should.** SwiftData will not persist a `Codable`
/// attribute, the models carry installation-scoped state that must never leave the device
/// (`Song.bookmark`), and a class graph with cascade *and* nullify relationships has no single correct
/// serialisation. So the archive is a separate DTO tree, built by `ArchiveBuilder`, and the rules about
/// what may cross into it live there.
///
/// `Sendable` throughout, and free of SwiftData and SwiftUI, so the expensive half of an export —
/// encoding, staging, zipping — runs off the main actor while only the read stays on it.
///
/// ### Identity
///
/// Every type carries its model's stable business `uid`, never `persistentModelID` (ADR 0090). The one
/// exception is `Song`, which has no `uid` at all: it is keyed on `sourceID`, the same identity the
/// audio file on disk is named for.
///
/// ### Shape
///
/// Cascade relationships nest (a song owns its loops, a routine owns its blocks, a take owns its
/// moments) because the owner's deletion takes them with it, so they have no life of their own to
/// record. Nullify relationships are written as ids, because both ends outlive each other.
struct PracticeArchive: Codable, Equatable, Sendable {

    /// The archive format's own version, bumped when a field changes meaning rather than when one is
    /// added — which is why `RoutineItemRecord.orphanLabel`, an additive optional, did not move it.
    ///
    /// **`SchemaVersionGate` reads it** (ADR 0188 D2), and is the only thing that does: equal
    /// proceeds, lower migrates, higher is refused. It was written into every file for two slices
    /// before anything read it, exactly so that this reader could tell what it was looking at
    /// instead of guessing from which keys happen to be present.
    static let currentSchemaVersion = 1

    var schemaVersion: Int = PracticeArchive.currentSchemaVersion

    /// When the export was taken, and the build that took it. Both are for the person reading the file
    /// months later — an archive that cannot say when it is from is hard to trust against a newer one.
    var exportedAt: Date
    var appVersion: String

    /// Whether take audio was included. An archive without it is still a complete record of everything
    /// *written*; this flag is what tells a reader that the absence of a `takes/` directory was a
    /// choice rather than a loss.
    var includesTakeAudio: Bool

    var songs: [SongRecord] = []
    var exercises: [ExerciseRecord] = []
    var savedChords: [SavedChordRecord] = []

    var routines: [RoutineRecord] = []
    var goals: [GoalRecord] = []
    var longTermGoals: [LongTermGoalRecord] = []
    var practiceRuns: [SessionRecord] = []

    var journal: [JournalEntryRecord] = []
    var takes: [RecordingRecord] = []

    var profile: ProfileRecord?

    /// The **empty** folders (ADR 0210 D4) — the marker rows, as paths.
    ///
    /// Only markers, not the whole namespace: every folder with something in it is already implied
    /// by its members' paths, so writing them here too would put the same fact in the archive twice
    /// with two chances to disagree. What cannot be derived is a folder a teacher made and has not
    /// filled yet, and that is exactly what this carries.
    ///
    /// `Optional`, like the two membership fields, so an archive written before folders still
    /// decodes.
    var folderMarkers: [String]?

    /// The skills the player made (ADR 0216 D7), each with the description behind its ⓘ. Drills,
    /// loops and goals name them by `custom:<uid>` in their own `skillIDs`; this is what those ids
    /// resolve to. `Optional`, so an archive written before 0216 still decodes.
    var customSkills: [CustomSkillRecord]?

    /// The progressions the player wrote (ADR 0218 D10), each carried as stored. `Optional`, so an
    /// archive written before 0218 still decodes.
    var savedProgressions: [SavedProgressionRecord]?

    /// The tabs the player wrote on the neck (ADR 0235 D8), each carried as stored. `Optional`, so an
    /// archive written before 0235 still decodes.
    var writtenTabs: [WrittenTabRecord]?

    /// The references no owner holds, kept for later (ADR 0264 D7): not filed yet, or left behind by an
    /// owner that was deleted. Every other reference nests under its owner. `Optional`, so an archive
    /// written before 0264 still decodes, and additive, so `currentSchemaVersion` doesn't move.
    var unfiledReferences: [ReferenceLinkRecord]?

    /// The metronome's presets (ADR 0346 D6). `Optional`, so an archive written before 0346 still
    /// decodes.
    var metronomePresets: [MetronomePresetRecord]?

    /// The quiz questions the player missed (ADR 0378 D5). `Optional`, so an archive written before 0378
    /// still decodes.
    var missedQuizQuestions: [MissedQuizQuestionRecord]?

    /// The quickest each timed round of puzzles has been (ADR 0435 D4). `Optional`, so an archive written before 0435 still
    /// decodes.
    var quizBestTimes: [QuizBestTimeRecord]?
}

/// A quiz question the player missed (ADR 0378 D5): which quiz, the question, and when. The question is
/// nested as the store keeps it, so a backup holding one this build can't read still restores, and the
/// row waits for a build that can.
struct MissedQuizQuestionRecord: Codable, Equatable, Sendable {
    var uid: UUID
    var quiz: String
    var missedAt: Date
    var question: JSONValue?
}

/// The quickest a timed round of puzzles has been (ADR 0435 D4): its puzzles, the round, its time and when. The round is nested
/// as the store keeps it, for the reason a missed question is.
struct QuizBestTimeRecord: Codable, Equatable, Sendable {
    var uid: UUID
    var quizzes: String
    var seconds: Int
    var setAt: Date
    var round: JSONValue?
}

/// A metronome preset (ADR 0346): its name and what it puts on the click.
struct MetronomePresetRecord: Codable, Equatable, Sendable {
    var uid: UUID
    var name: String
    var createdAt: Date
    var bpm: Int
    var beatsPerBar: Int
    var noteValue: Int
    var accentBeats: [Int]
    /// The beat row and grouping, nested as stored, as an exercise's are (ADR 0325).
    var metronomeSetup: JSONValue?
}

/// A skill the player made (ADR 0216 D7) — its name and the description behind its ⓘ.
struct CustomSkillRecord: Codable, Equatable, Sendable {
    var uid: UUID
    var name: String
    var info: String
    var dateAdded: Date
}

extension PracticeArchive {
    /// Every reference picture in the archive, by leaf name (ADR 0167 phase 2).
    ///
    /// Gathered from all four owners because references nest under whichever one holds them, plus the
    /// unfiled ones, which no owner holds (ADR 0264 D7). Deduplicated: a file belongs to one reference,
    /// so a repeat would mean the tree is wrong, and staging it twice would only hide that.
    ///
    /// **Unlike take audio, pictures are not optional.** The take toggle exists because recordings
    /// are the bulk of a library and an export of them can be hundreds of megabytes; five capped
    /// JPEGs per owner are not that, and a second switch for them would be a choice offered for no
    /// reason (`docs/design-brief.md` §3.5).
    ///
    /// One typed statement per source, not one `+` chain: with a fourth term the chain was more than
    /// CI's Xcode 16 type-checker would solve in time, while Xcode 26 built it without complaint.
    var referenceAttachmentFileNames: [String] {
        var seen = Set<String>()
        var nested: [ReferenceLinkRecord] = songs.flatMap { $0.references + $0.loops.flatMap(\.references) }
        nested += exercises.flatMap(\.references)
        nested += routines.flatMap(\.references)
        nested += unfiledReferences ?? []
        return nested.compactMap(\.attachmentFileName)
            .filter { !$0.isEmpty && seen.insert($0).inserted }
    }
}
