import Foundation

/// **Which practice modes a loop qualifies for** (ADR 0138).
///
/// There is no such thing as a loop that is globally ready or not ready to practise. There are
/// *modes*, and each has its own precondition — so the gate belongs to the mode, not to the loop
/// (G1). Before this, one test (`commandTempo != nil`) written for the **trainer** was inherited by
/// every mode that came after it, which put ear training — the one mode you can do with no
/// instrument in hand — behind a measurement you can only make **by playing the passage on your
/// instrument**.
///
/// Since ADR 0347 the trainer asks no more of a loop than ear training does: it has to make a sound.
/// A loop's `command` falls back to its own speed until one is set, and Start writes whatever the run
/// screen shows, so a loop is measured by being practised rather than before it may be.
///
/// Pure and value-based so each precondition can be unit-tested without a store or a screen: these
/// are exactly the predicates that break *silently*, by offering a mode that can't run or hiding one
/// that could.
enum LoopModeAccess {

    /// The facts a precondition is decided from — deliberately a small value rather than the `Loop`,
    /// so the rules are testable without SwiftData and can't quietly start reading something else.
    struct Facts: Equatable {
        /// The loop's audio can actually be played — it has a song, and that song isn't an Apple
        /// Music catalog item (ADR 0001: catalog audio is browse/metadata only). The same condition
        /// `AddRoutineUnitSheet.playableSongs` already applies to the Songs bucket.
        var audioResolves: Bool
        /// The player has flagged this section as a bed to solo over (ADR 0135 B1). Unlike the other
        /// two facts this one is a **claim**, not a measurement — which is exactly why it can serve
        /// as a precondition without the app having to verify anything about the audio.
        var isBackingTrack: Bool = false
    }

    /// Whether `mode` can run against a loop with these facts (G2).
    ///
    /// The `switch` is deliberately **exhaustive with no `default`**: ADR 0135's `.improvise` could
    /// not compile until its precondition was stated here, which is the property this design exists
    /// to hold. A `default` would silently hand a new mode whichever rule happened to be nearest,
    /// which is precisely how the trainer's gate ended up on ear training.
    static func allows(_ mode: LoopRunMode, _ facts: Facts) -> Bool {
        switch mode {
        // The ramp is built around command, and an unmeasured loop's command is its own speed
        // (`Loop.command`), so all the trainer needs is audio to stretch (ADR 0347). It used to need a
        // measured command tempo, which kept every loop out of Practice until it had one.
        case .trainer: facts.audioResolves
        // No tempo, no flag. If it can be heard, it can be sung back.
        case .ear: facts.audioResolves
        // The flag *is* the requirement (ADR 0135 B1) — no measured tempo, because a bed is not a
        // measured target. It still has to make a sound: the flag is a claim about *suitability*,
        // and a claim over audio that doesn't resolve leaves nothing to solo over.
        case .improvise: facts.isBackingTrack && facts.audioResolves
        }
    }
}

extension LoopModeAccess.Facts {
    /// Read the facts off a live loop. A loop with **no song** has no audio to play, so it qualifies
    /// for no mode that needs sound — correct, and the reason this isn't just a `song != nil` check.
    init(_ loop: Loop) {
        self.init(audioResolves: loop.song.map(Self.audioResolves) ?? false,
                  isBackingTrack: loop.isBackingTrack)
    }

    /// A song's audio can be played here: anything but Apple Music, which streams under DRM (ADR 0001).
    /// One rule, read by a loop's facts and by *Watch it on the neck* for a section (ADR 0289).
    static func audioResolves(_ song: Song) -> Bool { song.ref.source != .appleMusic }
}

extension LoopModeAccess {
    /// Convenience for the call sites that hold a live loop.
    static func allows(_ mode: LoopRunMode, _ loop: Loop) -> Bool {
        allows(mode, Facts(loop))
    }

    /// The modes this loop qualifies for, in menu order — what a row offers (G4).
    static func modes(for loop: Loop) -> [LoopRunMode] {
        LoopRunMode.allCases.filter { allows($0, loop) }
    }

    /// The mode to open this loop in: `preferred` while the loop still qualifies for it, else the first
    /// mode it does (ADR 0142 J5a's precedence), else `nil` when it qualifies for none.
    ///
    /// A mode the loop has since lost, such as improvise after the backing-track flag came off, falls
    /// back rather than opening a screen the loop can't run. The Journal's captions (ADR 0228, 0265) and
    /// Home's Jump back in (ADR 0267) both open a loop this way, so they cannot disagree about it.
    static func mode(preferring preferred: LoopRunMode?, for loop: Loop) -> LoopRunMode? {
        mode(preferring: preferred, among: modes(for: loop))
    }

    /// The same rule over a list of allowed modes already in hand, so it is tested without a `Loop`.
    static func mode(preferring preferred: LoopRunMode?, among allowed: [LoopRunMode]) -> LoopRunMode? {
        if let preferred, allowed.contains(preferred) { return preferred }
        return allowed.first
    }
}
