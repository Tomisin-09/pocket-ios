import Foundation

/// Everything the builder reads, gathered by the caller.
///
/// Explicit arrays rather than a `ModelContext` to fetch from, for two reasons: it keeps the builder
/// free of SwiftData so the mapping rules are unit-testable over plain uninserted models (inserting into
/// a container traps in the XCTest host), and it leaves the caller in charge of *which* rows go in —
/// which is where a future "export this routine only" would attach without touching any of this.
@MainActor
struct ArchiveSource {
    var songs: [Song] = []
    var exercises: [Exercise] = []
    var routines: [Routine] = []
    var journal: [JournalEntry] = []
    var recordings: [Recording] = []
    var runs: [PracticeRun] = []
    var goals: [Goal] = []
    var longTermGoals: [LongTermGoal] = []
    var savedChords: [SavedChord] = []
    var profile: Profile?
    /// The empty-folder markers (ADR 0210 D4). Only the markers are read: a folder with something in
    /// it is already implied by its members' paths.
    var folders: [PracticeFolder] = []
    /// The skills the player made (ADR 0216 D7) — what every `custom:<uid>` in a drill's, loop's or
    /// goal's `skillIDs` resolves to.
    var customSkills: [CustomSkill] = []
    /// The progressions the player wrote (ADR 0218 D10).
    var savedProgressions: [SavedProgression] = []
    var metronomePresets: [MetronomePreset] = []
    /// The quiz questions the player missed (ADR 0378 D5).
    var missedQuizQuestions: [MissedQuizQuestion] = []
    /// The quickest each timed round has been (ADR 0435 D4).
    var quizBestTimes: [QuizBestTime] = []
    /// The tabs the player wrote on the neck (ADR 0235 D8).
    var writtenTabs: [WrittenTab] = []
    /// Every reference row. Filed ones already arrive through their owners, so the builder writes only
    /// the ones with no owner, kept for later (ADR 0264 D7).
    var references: [ReferenceLink] = []
}

/// Turns the live store into a `PracticeArchive` (ADR 0181).
///
/// `@MainActor`, because reading a `@Model` is main-actor work and neither a model nor a `ModelContext`
/// is `Sendable`. The value it returns *is* `Sendable`, which is the point: the expensive half of an
/// export — encoding, staging the take files, zipping — then runs off the main actor with nothing but
/// plain values in hand. That is `SongImporter`'s split (`prepare` off-main, `persist` on it) turned
/// around, for a job whose costly end is the writing rather than the reading.
///
/// ### Ordering
///
/// Every collection is sorted, and none of them by chance. Two exports of an unchanged library must
/// produce byte-identical JSON — otherwise a player cannot diff two archives to see what changed, and a
/// test cannot assert on output without sorting it first. Natural orders are used where the app already
/// has one (a loop's position in the song, a block's place in a routine) and `uid` breaks every tie.
@MainActor
enum ArchiveBuilder {

    /// Build the archive.
    ///
    /// - Parameters:
    ///   - includesTakeAudio: recorded in the archive so a reader can tell a deliberate omission from a
    ///     lost directory. It does **not** filter `takes`: an archive without audio still carries every
    ///     take's note, its moments and the name of the file it came from.
    static func snapshot(from source: ArchiveSource,
                         appVersion: String,
                         includesTakeAudio: Bool,
                         exportedAt: Date = .now) -> PracticeArchive {
        PracticeArchive(
            exportedAt: exportedAt,
            appVersion: appVersion,
            includesTakeAudio: includesTakeAudio,
            songs: source.songs
                .sorted { ($0.title, $0.sourceID) < ($1.title, $1.sourceID) }
                .map(songRecord),
            exercises: source.exercises
                .sorted { ($0.name, $0.uid.uuidString) < ($1.name, $1.uid.uuidString) }
                .map(exerciseRecord),
            savedChords: source.savedChords
                .sorted { ($0.name, $0.uid.uuidString) < ($1.name, $1.uid.uuidString) }
                .map(savedChordRecord),
            // A backup holds what you saved (ADR 0243 D8). A temporary session's runs and note cross
            // regardless, under their loose ids; writing the plan too would need the flag in the
            // format, or it would restore as a saved routine.
            routines: Routine.saved(source.routines)
                .sorted { ($0.name, $0.uid.uuidString) < ($1.name, $1.uid.uuidString) }
                .map(routineRecord),
            goals: source.goals
                .sorted { ($0.dateAdded, $0.uid.uuidString) < ($1.dateAdded, $1.uid.uuidString) }
                .map(goalRecord),
            longTermGoals: source.longTermGoals
                .sorted { ($0.order, $0.uid.uuidString) < ($1.order, $1.uid.uuidString) }
                .map(longTermGoalRecord),
            practiceRuns: source.runs
                .sorted { ($1.startedAt, $0.uid.uuidString) < ($0.startedAt, $1.uid.uuidString) }
                .map(\.record),
            journal: source.journal
                .sorted { ($1.createdAt, $0.uid.uuidString) < ($0.createdAt, $1.uid.uuidString) }
                .map(journalRecord),
            takes: source.recordings
                .sorted { ($1.createdAt, $0.uid.uuidString) < ($0.createdAt, $1.uid.uuidString) }
                .map(recordingRecord),
            profile: source.profile.map(profileRecord),
            folderMarkers: source.folders.map(\.path).sorted(),
            customSkills: source.customSkills
                .sorted { ($0.dateAdded, $0.uid.uuidString) < ($1.dateAdded, $1.uid.uuidString) }
                .map { CustomSkillRecord(uid: $0.uid, name: $0.name, info: $0.info, dateAdded: $0.dateAdded) },
            savedProgressions: source.savedProgressions
                .sorted { ($0.name, $0.uid.uuidString) < ($1.name, $1.uid.uuidString) }
                .map(savedProgressionRecord),
            writtenTabs: source.writtenTabs
                .sorted { ($0.createdAt, $0.uid.uuidString) < ($1.createdAt, $1.uid.uuidString) }
                .map(writtenTabRecord),
            unfiledReferences: unfiledReferenceRecords(source.references),
            metronomePresets: source.metronomePresets
                .sorted { ($0.createdAt, $0.uid.uuidString) < ($1.createdAt, $1.uid.uuidString) }
                .map(metronomePresetRecord),
            missedQuizQuestions: missedQuizQuestionRecords(source.missedQuizQuestions),
            quizBestTimes: quizBestTimeRecords(source.quizBestTimes)
        )
    }

    /// ISO-8601 including fractional seconds — see `ArchiveCoding.dateStyle`, which owns the reason.
    /// Kept here as the name the archive's own call sites already use.
    nonisolated static var dateStyle: Date.ISO8601FormatStyle { ArchiveCoding.dateStyle }

    /// Encode an archive. `nonisolated` — it touches no model and no actor state, so it runs wherever
    /// the caller is, which for an export of any size should not be the main thread.
    nonisolated static func encode(_ archive: PracticeArchive) throws -> Data {
        try ArchiveCoding.encode(archive)
    }

    /// Read an archive back. Nothing in the app calls this yet — the archive door is ADR 0188's S3 —
    /// but the encoder above is only trustworthy if something proves it round-trips, and the tests
    /// use this to do it.
    nonisolated static func decode(_ data: Data) throws -> PracticeArchive {
        try ArchiveCoding.decode(PracticeArchive.self, from: data)
    }

    // MARK: - Songs

    static func songRecord(_ song: Song) -> SongRecord {
        SongRecord(
            sourceID: song.sourceID,
            sourceRaw: song.sourceRaw,
            title: song.title,
            artist: song.artist,
            album: song.album,
            genre: song.genre,
            year: song.year,
            key: song.key,
            comment: song.comment,
            collections: song.collections.sorted(),
            bpm: song.bpm,
            preciseBPM: song.preciseBPM,
            downbeatSeconds: song.downbeatSeconds,
            extraDownbeatSeconds: song.extraDownbeatSeconds.sorted(),
            beatTimes: song.beatTimes.isEmpty ? nil : song.beatTimes,
            beatsPerBar: song.beatsPerBar,
            noteValue: song.noteValue,
            showsGridlines: song.showsGridlines,
            pitchShift: song.pitchShift == 0 ? nil : song.pitchShift,
            duration: song.duration,
            dateAdded: song.dateAdded,
            lastPracticed: song.lastPracticed,
            lastPracticedSpeed: song.lastPracticedSpeed,
            audioFileName: song.audioFileName,
            // `loopsByStart` and `markersByTime` are the app's own orders — the sequence a player sees
            // them in. `uid` breaks a tie between two loops starting at the same point.
            loops: song.loops
                .sorted { ($0.start, $0.uid.uuidString) < ($1.start, $1.uid.uuidString) }
                .map(loopRecord),
            markers: song.markers
                .sorted { ($0.seconds, $0.uid.uuidString) < ($1.seconds, $1.uid.uuidString) }
                .map { MarkerRecord(uid: $0.uid, seconds: $0.seconds, label: $0.label,
                                     startsSection: $0.startsSection, sameAsUID: $0.sameAsUID) },
            references: referenceRecords(song.references),
            // Song order, `uid` breaking the tie — the Snags panel's own order (ADR 0202 D2), and
            // deterministic for the same reason every other collection here is sorted.
            snags: song.snags
                .sorted { ($0.seconds, $0.uid.uuidString) < ($1.seconds, $1.uid.uuidString) }
                .map { SnagRecord(uid: $0.uid,
                                  markedAt: $0.markedAt,
                                  seconds: $0.seconds,
                                  speed: $0.speed,
                                  loopUID: $0.loopUID,
                                  markedWhileNaming: $0.markedWhileNaming) }
        )
    }

    /// A loop's earlier versions for the file (ADR 0233): `nil` when it has none, so the key only appears
    /// on a loop that has some.
    static func keptTranscriptions(of loop: Loop) -> [PieceTranscription]? {
        let kept = loop.keptTranscriptions
        return kept.isEmpty ? nil : kept
    }

    static func loopRecord(_ loop: Loop) -> LoopRecord {
        LoopRecord(
            uid: loop.uid,
            name: loop.name,
            start: loop.start,
            end: loop.end,
            speed: loop.speed,
            repeats: loop.repeats,
            loopTypeRaw: loop.loopTypeRaw,
            tags: loop.tags.sorted(),
            // As stored — already canonical, and the order the loop's Skills section lists them in.
            skillIDs: loop.skillIDs,
            isFavorite: loop.isFavorite,
            isBackingTrack: loop.isBackingTrack,
            lastPracticedSpeed: loop.lastPracticedSpeed,
            mastery: loop.mastery,
            // The stamp and the set-aside rating it can describe on one line (ADR 0250).
            masteryAtSpeed: loop.masteryAtSpeed, previousMastery: loop.previousMastery,
            focus: loop.focus,
            commandTempo: loop.commandTempo,
            targetSpeedOverride: loop.targetSpeedOverride,
            automatorEnabled: loop.automatorEnabled,
            automatorTargetSpeed: loop.automatorTargetSpeed,
            automatorStepCount: loop.automatorStepCount,
            automatorLoopsPerStep: loop.automatorLoopsPerStep,
            rampWarmupSteps: loop.rampWarmupSteps,
            rampReachSteps: loop.rampReachSteps,
            rampBackoffSteps: loop.rampBackoffSteps,
            rampRepsPerStep: loop.rampRepsPerStep,
            rampDwellIntervals: loop.rampDwellIntervals,
            includeBackoff: loop.includeBackoff,
            backoffSpeedOverride: loop.backoffSpeedOverride,
            includeWarmup: loop.includeWarmup,
            includeReach: loop.includeReach,
            rampWarmupHold: loop.rampWarmupHold,
            rampReachHold: loop.rampReachHold,
            rampBackoffHold: loop.rampBackoffHold,
            colorIndex: loop.colorIndex,
            customColorHex: loop.customColorHex,
            // The piece in use and its earlier versions, none written as none (ADR 0225, 0233).
            transcription: loop.transcription, keptTranscriptions: keptTranscriptions(of: loop),
            // The switch and its reach on one line: one declaration (ADR 0232 D14, D15).
            repeatsToSectionEnd: loop.repeatsToSectionEnd, repeatsTo: loop.repeatsTo,
            references: referenceRecords(loop.references),
            // Oldest first — the order a history is read in, and the order `LoopSpanSection` walks
            // back down. `uid` breaks a tie between two edits saved in the same instant.
            spanChanges: loop.spanChanges
                .sorted { ($0.changedAt, $0.uid.uuidString) < ($1.changedAt, $1.uid.uuidString) }
                .map { LoopSpanChangeRecord(uid: $0.uid,
                                            changedAt: $0.changedAt,
                                            start: $0.start,
                                            end: $0.end,
                                            previousStart: $0.previousStart,
                                            previousEnd: $0.previousEnd,
                                            speed: $0.speed,
                                            songDuration: $0.songDuration) }
        )
    }

    /// The references no owner holds (ADR 0264 D7), newest first as the library lists them, `uid`
    /// breaking a tie. Without this they would be in no export at all, because every other reference
    /// is written under its owner.
    static func unfiledReferenceRecords(_ links: [ReferenceLink]) -> [ReferenceLinkRecord] {
        referenceRecords(links.filter { !$0.isFiled })
            .sorted { ($1.dateAdded, $0.uid.uuidString) < ($0.dateAdded, $1.uid.uuidString) }
    }

    /// Links in their authored order (ADR 0167), `uid` breaking a tie.
    static func referenceRecords(_ links: [ReferenceLink]) -> [ReferenceLinkRecord] {
        links
            .sorted { ($0.order, $0.uid.uuidString) < ($1.order, $1.uid.uuidString) }
            .map {
                ReferenceLinkRecord(uid: $0.uid,
                                    title: $0.title,
                                    note: $0.note,
                                    urlString: $0.urlString,
                                    order: $0.order,
                                    dateAdded: $0.dateAdded,
                                    kindRaw: $0.kindRaw,
                                    attachmentFileName: $0.attachmentFileName)
            }
    }
}
