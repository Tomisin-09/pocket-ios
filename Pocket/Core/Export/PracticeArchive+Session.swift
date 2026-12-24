import Foundation

// The session half: what a player planned to do, and what they are aiming at.

/// A saved routine and its blocks.
struct RoutineRecord: Codable, Equatable, Sendable {
    var uid: UUID
    var name: String

    /// What the session is *for*, in the player's own words (ADR 0177). Distinct from `references`,
    /// which say where it came *from*.
    var notes: String

    var dateAdded: Date
    var lastPracticed: Date?
    var isFavorite: Bool
    var presetSlug: String?

    /// The folders this routine is filed in (ADR 0210 D8) — the same namespace the drills use (D3).
    /// `Optional` for the reason `ExerciseRecord.folders` states at length: a non-optional array
    /// breaks the decode of every archive written before it.
    var folders: [String]?

    /// Who sent it, for a routine that was received (ADR 0393 D4). In a backup only: sending a routine on clears it, and
    /// receiving one never reads it. `Optional` for `folders`' reason.
    var receivedFrom: String?

    var items: [RoutineItemRecord]
    var references: [ReferenceLinkRecord]
}

/// One block of a routine.
///
/// A block points at its unit rather than containing it: the same exercise appears in several routines
/// and outlives all of them, and its relationships are `nullify` for that reason. So the unit is written
/// as an id and resolved on the way back in — and a block whose unit was deleted exports with all three
/// ids `nil`, which is exactly the orphan the app already knows how to draw.
struct RoutineItemRecord: Codable, Equatable, Sendable {
    var uid: UUID
    var order: Int
    var kindRaw: String
    var reps: Int
    var plannedMinutes: Int?
    var usesAuthoredLength: Bool

    /// Whether this block captures a take while it runs (ADR 0179).
    ///
    /// `RoutineItem.canRecordTake` is deliberately **not** exported alongside it: that is derived from
    /// the block's unit — every loop mode qualifies, a freeform exercise and a song block do not — and
    /// writing a derivation into the archive would freeze today's rule into a file that outlives it.
    var recordsTake: Bool

    var loopRunModeRaw: String

    var exerciseUID: UUID?
    var loopUID: UUID?
    var songSourceID: String?

    /// What a block that can never resolve its unit was pointing at, in the words of whoever sent it
    /// (ADR 0188 S2 follow-up) — `nil` for every block the app made itself.
    ///
    /// Carried here as well as in `SharedBlockPlaceholder` because the two answer different
    /// questions. The placeholder is what *this file's* sender could not send, and is read once by
    /// the receive preview; this is a stored fact about the block, and an archive that omitted it
    /// would silently stop backing it up — the failure ADR 0181's Consequences names. It is also how
    /// a forwarded routine keeps its labels: a block received as a named orphan is re-shared as one.
    var orphanLabel: String?
}

/// A goal for the current stretch of practice (ADR 0113), weighting what the planner reaches for.
struct GoalRecord: Codable, Equatable, Sendable {
    var uid: UUID
    var title: String
    var weight: Double
    var skillIDs: [String]
    var targetSongID: String?
    var isMet: Bool
    var dateAdded: Date
}

/// A goal that outlives the session (ADR 0171). Carries `order` rather than `weight`: its rank drives
/// the order the planner visits things in, which is not the same axis as a weight.
struct LongTermGoalRecord: Codable, Equatable, Sendable {
    var uid: UUID
    var title: String
    var skillIDs: [String]
    var order: Int
    var targetSongID: String?
    /// A set's songs by `Song.sourceID` (ADR 0299). **Optional**, so an archive made before sets
    /// existed still decodes: a synthesised default does not survive a missing key. `nil` for a goal
    /// that isn't a set, so its record encodes exactly as before.
    var setSongIDs: [String]?
    var isMet: Bool
    var dateAdded: Date
}

/// The local artist profile (ADR 0113). At most one exists.
///
/// The raw columns are exported as stored. They back typed enums whose cases may be added to, and an
/// archive that resolved them to display strings would lose the value the app actually reads.
struct ProfileRecord: Codable, Equatable, Sendable {
    var uid: UUID
    var artistName: String?
    var createdAt: Date
    var experienceRaw: String?
    var genresRaw: [String]
    var dreamRaw: String?
    var minutesPerDayRaw: String?
    var preferredInstrumentRaw: String?
    /// What the player plays (ADR 0248). Optional, so an archive written before it decodes with it absent
    /// rather than failing the whole file, and the memberwise init leaves it out.
    var playsRaw: String?
}
