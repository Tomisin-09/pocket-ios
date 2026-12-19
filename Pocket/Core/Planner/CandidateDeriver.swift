import Foundation

/// The **front-half** of the V2 planner (ADR 0015): turns active goals into a ranked list of
/// `PlannerCandidate`s that the back-half (`SessionBuilder`) lays out into a session. Pure /
/// Foundation-only, so the selection rules are unit-tested and reusable by a future AI producer
/// (ADR 0002 — deferred), exactly like `SessionBuilder`.
///
/// Per active goal → each of its skills, routed by the taxonomy `default mode` (Decision 5):
///  - **Path A** (the four technique modes): resolve to library **exercises** that work on the skill
///    — their type's defaults, or the list the player stated (`SkillAssociation`, ADR 0216 D1) —
///    plus any **loops** that work on it, by a stated skill or a matching bucket tag (Slice 4,
///    Decision 8), weighted by the goal (S5) and **soft-down-weighted** when the skill's direct
///    prerequisites are unrated / low-mastery (Decision 6 — a soft stage, never a hard gate: the
///    advanced thing still appears, just later in the U-shape).
///  - **Path B** (`repertoire` mode): resolve to the goal's **target song** — its loops plus the
///    song run itself (Decision 5). Song-routed, not skill-matched.
///  - **A skill the player made** (ADR 0216 D7): every unit that states it, and nothing else.
///
/// A skill with no goal never produces a candidate (S4); an exercise that no goal skill covers is
/// excluded. A unit surfaced by several goals keeps its **strongest** claim (max priority). The
/// dueScore multiply (recency × need) is *not* applied here — that stays in `SessionBuilder.select`
/// so need and recency compose once; the deriver only sets `priority` and passes mastery/recency
/// through. Composed, higher mastery therefore ranks a unit lower (via dueScore), per the ADR 0015
/// property list.
enum CandidateDeriver {

    /// Multiplier applied to a skill's goal weight for each **unmet** direct prerequisite
    /// (Decision 6). Compounds across several unmet prereqs but never drops below `prereqFloor`, so
    /// a hard-weighted advanced goal still schedules — the ADR 0016 ↔ 0071 reconciliation at the
    /// selection level (clean-before-fast, but never refuse what the player asked for).
    static let prereqPenalty = 0.6
    /// The floor the compounded prerequisite down-weight is clamped to — keeps the candidate
    /// present (never excluded), just later.
    static let prereqFloor = 0.3
    /// A prerequisite counts as **met** once the player's exercises for it average at least this
    /// mastery (0–5). Unrated (no rated exercise for the prereq) ⇒ unmet ⇒ down-weight — which, at
    /// cold-start where everything is unrated, simply ranks no-prereq beginner skills first.
    static let prereqReadyMastery = 2.0

    /// Derive the ranked candidate pool from the active goals over the projected library, tilted by
    /// the profile's `emphasis` (ADR 0113 S3 — a lift-only multiplier on `priority`, defaulting to
    /// `.neutral` so a profile-less call behaves exactly as before) and narrowed by `constraint`
    /// (ADR 0139 O3 — defaulted to `.none`, so every existing caller is untouched). Pure.
    static func deriveCandidates(goals: [PlannerGoal], library: PlannerLibrary,
                                 emphasis: PracticeEmphasis = .neutral,
                                 constraint: SessionConstraint = .none) -> [PlannerCandidate] {
        var strongest: [PlannerUnitRef: PlannerCandidate] = [:]

        for goal in goals where !goal.isMet {
            for skillID in goal.skillIDs {
                for candidate in resolve(skillID, of: goal, library: library, emphasis: emphasis) {
                    // Keyed on the **unit**, never on unit-plus-mode (ADR 0139 O2b): a loop that both
                    // a repertoire goal and an ear goal claim must appear once, with the stronger
                    // claim's mode, rather than twice — once to train and once to sing back.
                    if let existing = strongest[candidate.unit], existing.priority >= candidate.priority {
                        continue  // keep the strongest claim on a unit surfaced by several goals
                    }
                    strongest[candidate.unit] = candidate
                }
            }
        }
        return constrained(Array(strongest.values), to: constraint, library: library)
    }

    /// Everything **one** of `goal`'s skills resolves to, by the path its taxonomy mode routes it down
    /// — before `deriveCandidates` keeps one claim per unit. Empty for an id no taxonomy or custom
    /// skill knows. `isMet` is not consulted here; the caller decides whether a met goal derives.
    ///
    /// Exposed so the Practice log's grouping by goal (ADR 0298) reads the planner's own answer
    /// rather than a lookalike. It needs the claims this function returns **all** of: a loop that
    /// states an ear skill is claimed twice by that one skill — to train (it states it) and by ear
    /// (it can be run that way) — and the one-claim-per-unit rule below keeps only the first.
    static func resolve(_ skillID: String, of goal: PlannerGoal, library: PlannerLibrary,
                        emphasis: PracticeEmphasis = .neutral) -> [PlannerCandidate] {
        if let info = TechniqueTaxonomy.info(skillID) {
            return info.mode.isRepertoire
                ? repertoireCandidates(goal: goal, skillID: skillID, library: library, emphasis: emphasis)
                : techniqueCandidates(goal: goal, info: info, library: library, emphasis: emphasis)
        }
        if SkillAssociation.isCustom(skillID) {
            return customCandidates(goal: goal, skillID: skillID, library: library)
        }
        return []  // unknown ⇒ skip
    }

    /// Narrow a derived pool to what can be practised in `constraint`'s situation (ADR 0139 O3).
    ///
    /// Two rules, and the second is the one that matters. **Drop** anything that needs the instrument
    /// — every song run, and every exercise except the one kind that says otherwise — and **pin** the
    /// loops that survive to the constraint's mode
    /// rather than dropping the ones whose resolving skill chose differently. Pinning is what lets a
    /// "learn Slow Bend" goal contribute to an off-guitar session at all: its loops arrive as
    /// trainer blocks with a ramp you cannot run on a train, and leave as ear work on the same
    /// material. Filtering instead would have made the constrained session reachable only by players
    /// who happen to hold an ear goal.
    ///
    /// A pinned loop still has to *qualify* for the pinned mode (`LoopModeAccess`) — a loop with no
    /// audio can't be sung back any more than it can be soloed over.
    ///
    /// The **exception is a freeform block the player declared instrument-free** (ADR 0139 O6 /
    /// ADR 0136). It survives with no mode and no pinning, because it has neither: its content is the
    /// player's own written instructions, and the only thing that can know whether they need a guitar
    /// is the player. This is what makes an off-guitar session more than three ear blocks —
    /// transcription, note-name drilling, songwriting, a teacher's listening assignment all arrive
    /// this way. Nothing is inferred from the prose (ADR 0136 F8); an undeclared block is dropped like
    /// any other exercise. A saved round of puzzles survives without declaring anything: it's answered
    /// with a tap, and nothing in it wants an instrument (ADR 0378 D8, ADR 0380 D6).
    static func constrained(_ candidates: [PlannerCandidate], to constraint: SessionConstraint,
                            library: PlannerLibrary) -> [PlannerCandidate] {
        guard constraint.isRestricted else { return candidates }
        let facts = Dictionary(library.loops.map { ($0.uid, $0.modeFacts) },
                               uniquingKeysWith: { first, _ in first })
        let declared = Set(library.exercises.filter(\.awayFromInstrument).map(\.uid))
        return candidates.compactMap { candidate in
            if candidate.unit.kind == .exercise {
                return declared.contains(candidate.unit.uid) ? candidate : nil
            }
            guard candidate.unit.kind == .loop else { return nil }
            let mode = constraint.pinnedLoopMode ?? candidate.runMode
            guard constraint.allows(mode),
                  let loopFacts = facts[candidate.unit.uid],
                  LoopModeAccess.allows(mode, loopFacts)
            else { return nil }
            var pinned = candidate
            pinned.runMode = mode
            return pinned
        }
    }

    /// **Path A** — a technique skill resolves to every library **exercise** that works on it (its
    /// type's defaults or its stated list, `PlannerExercise.skills`), plus any **loop** that works on
    /// it (a stated skill, or a bucket tag — untagged, unstated loops stay Path-B only), plus any loop
    /// that serves the skill by **capability** with no tag at all (ADR 0139 O2 — the `ear.*` skills,
    /// whose exercise template was pulled when ear training shipped as a loop mode). Each candidate
    /// carries the goal weight softened by prerequisite readiness.
    private static func techniqueCandidates(goal: PlannerGoal,
                                            info: SkillInfo,
                                            library: PlannerLibrary,
                                            emphasis: PracticeEmphasis) -> [PlannerCandidate] {
        let priority = goal.weight * prereqReadiness(for: info, library: library)
            * emphasis.multiplier(forSkillID: info.id, mode: info.mode)
        return statingCandidates(goal: goal, skillID: info.id, priority: priority, library: library)
            + directLoopCandidates(goal: goal, skillID: info.id, priority: priority, library: library)
    }

    /// **A skill the player made** (ADR 0216 D7) — every drill and loop that states it, and nothing
    /// else: no family map knows it, no mode runs it, and it has no prerequisites to soften it. It
    /// carries the goal's weight untilted, since no profile emphasis can name it.
    private static func customCandidates(goal: PlannerGoal, skillID: String,
                                         library: PlannerLibrary) -> [PlannerCandidate] {
        statingCandidates(goal: goal, skillID: skillID, priority: goal.weight, library: library)
    }

    /// The exercises and loops whose skills include `skillID` — by type default, stated list or
    /// bucket tag — as candidates at `priority`. The one match Path A and custom skills share.
    private static func statingCandidates(goal: PlannerGoal, skillID: String, priority: Double,
                                          library: PlannerLibrary) -> [PlannerCandidate] {
        let exercises = library.exercises
            .filter { $0.skills.contains(skillID) }
            .map { exercise in
                PlannerCandidate(unit: PlannerUnitRef(exercise.uid, .exercise),
                                 priority: priority,
                                 mastery: exercise.mastery, masteryIsStale: exercise.masteryIsStale,
                                 lastPracticed: exercise.lastPracticed,
                                 estimatedMinutes: exercise.estimatedMinutes,
                                 skillID: skillID, goalUID: goal.uid)
            }
        let loops = library.loops
            .filter { $0.skills.contains(skillID) }
            .map { loop in
                PlannerCandidate(unit: PlannerUnitRef(loop.uid, .loop),
                                 priority: priority,
                                 command: loop.command,
                                 lastPracticed: loop.lastPracticed,
                                 estimatedMinutes: loop.estimatedMinutes,
                                 skillID: skillID, goalUID: goal.uid)
            }
        return exercises + loops
    }

    /// Loops that serve a skill **by what they are** — the ADR 0135 B6 / 0139 O2 route, shared by
    /// both paths because both needed it and the reasoning is identical: `SkillFamilyMap` says which
    /// mode the skill wants, `LoopModeAccess` says which loops can run it, and the candidate carries
    /// that mode down to the block so the player is handed the surface the skill was resolved for.
    /// Empty for every skill with no direct route, which is all but four of them.
    private static func directLoopCandidates(goal: PlannerGoal, skillID: String, priority: Double,
                                             library: PlannerLibrary) -> [PlannerCandidate] {
        guard let mode = SkillFamilyMap.directLoopMode(forSkill: skillID) else { return [] }
        return library.loops
            .filter { LoopModeAccess.allows(mode, $0.modeFacts) }
            .map { loop in
                PlannerCandidate(unit: PlannerUnitRef(loop.uid, .loop),
                                 priority: priority,
                                 command: loop.command,
                                 lastPracticed: loop.lastPracticed,
                                 estimatedMinutes: loop.estimatedMinutes,
                                 skillID: skillID, runMode: mode, goalUID: goal.uid)
            }
    }

    /// **Path B** — a repertoire skill resolves to the goal's target song: its loops, then the song
    /// run itself. No prerequisite down-weight (repertoire prereqs are themselves song-routed).
    ///
    /// A goal that names **no** target song used to resolve to nothing here, which is where
    /// `improv.vocabulary` fell down a hole: it is classed `.repertoire`, and the "Improvise in a
    /// style" template sets `requiresTargetSong: false`, so the goal's one improv-specific skill
    /// contributed zero candidates and the goal appeared to work only because its two scale skills
    /// did. Backing loops (ADR 0135 B6) are the unit that closes it. Path B's existing behaviour is
    /// untouched where it already works: a goal that *does* name a target song still resolves to that
    /// song's own loops first.
    private static func repertoireCandidates(goal: PlannerGoal,
                                             skillID: String,
                                             library: PlannerLibrary,
                                             emphasis: PracticeEmphasis) -> [PlannerCandidate] {
        // Repertoire is always the `.repertoire` mode; the emphasis lift applies to the whole path.
        let priority = goal.weight * emphasis.multiplier(forSkillID: skillID, mode: .repertoire)
        let songUIDs = goal.repertoireSongUIDs
        guard !songUIDs.isEmpty else {
            return directLoopCandidates(goal: goal, skillID: skillID, priority: priority,
                                        library: library)
        }
        // A set resolves each of its songs the same way (ADR 0299 D4). They all carry this goal's
        // uid, so `roundRobin` deals one of them per pass and dueness picks which.
        return songUIDs.flatMap { songUID in
            songCandidates(songUID, goal: goal, skillID: skillID, priority: priority, library: library)
        }
    }

    /// One song's loops, then its play-through: what a repertoire skill resolves to for that song.
    private static func songCandidates(_ songUID: UUID, goal: PlannerGoal, skillID: String,
                                       priority: Double, library: PlannerLibrary) -> [PlannerCandidate] {
        var result: [PlannerCandidate] = library.loops
            .filter { $0.songUID == songUID }
            .map { loop in
                PlannerCandidate(unit: PlannerUnitRef(loop.uid, .loop),
                                 priority: priority,
                                 command: loop.command,
                                 lastPracticed: loop.lastPracticed,
                                 estimatedMinutes: loop.estimatedMinutes,
                                 skillID: skillID, goalUID: goal.uid)
            }
        if let song = library.songs.first(where: { $0.uid == songUID }) {
            result.append(PlannerCandidate(unit: PlannerUnitRef(song.uid, .song),
                                           priority: priority,
                                           mastery: nil,  // song mastery is derived; treat run as max-due
                                           lastPracticed: song.lastPracticed,
                                           estimatedMinutes: song.estimatedMinutes,
                                           skillID: skillID, goalUID: goal.uid))
        }
        return result
    }

    /// The soft prerequisite down-weight for a skill (Decision 6): `prereqPenalty` per unmet direct
    /// prereq, compounded, clamped to `prereqFloor`. `1.0` when every prereq is met (or there are
    /// none). Pure; exposed for unit testing.
    static func prereqReadiness(for info: SkillInfo, library: PlannerLibrary) -> Double {
        var factor = 1.0
        for prereq in info.prereqs where !prereqMet(prereq, library: library) {
            factor *= prereqPenalty
        }
        return max(prereqFloor, factor)
    }

    /// Whether a prerequisite skill is "met": the player's exercises that work on it — by type or by
    /// statement, so a drill expanded to cover it counts and one narrowed away from it doesn't —
    /// average at least `prereqReadyMastery`. No rated exercise ⇒ unmet (unrated = not demonstrated).
    private static func prereqMet(_ skillID: String, library: PlannerLibrary) -> Bool {
        let rated = library.exercises
            .filter { $0.skills.contains(skillID) }
            .compactMap(\.mastery)
        guard !rated.isEmpty else { return false }
        let average = Double(rated.reduce(0, +)) / Double(rated.count)
        return average >= prereqReadyMastery
    }
}
