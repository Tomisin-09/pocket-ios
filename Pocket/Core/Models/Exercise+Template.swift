import Foundation

/// Typed access to an exercise's **content-template payload** (ADR 0065 T4/T5). The blob is
/// opaque `Data` on the model; every decode/encode of it lives here so no call site parses it
/// by hand and the forward-compatible fallback (undecodable ⇒ nil ⇒ metronome renderer) is
/// enforced in one place. Every accessor returns its content **held** to its editor's ranges (ADR 0356 D7,
/// `DrillContentLimits`), so nothing past here reads a number an editor couldn't have made.
extension Exercise {

    /// The runtime **renderer** (ADR 0065) — *derived* from the template, never stored separately.
    /// The run screen switches its content surface on this; the strum payload accessor gates on it.
    var kind: ExerciseKind { template.renderer }

    /// A payload **is there but this build can't read it** — written by a newer version of Red Moon, which
    /// an archive restored into this one or a shared routine opened on it can bring (ADR 0313 D4). The run
    /// still plays, as a click (T5). What must not happen is an editor seeding its default, A minor 7 say,
    /// and Done writing that over the payload it couldn't read. So every setter below leaves such a payload
    /// alone, and the shape sheet says why instead of showing an editor.
    ///
    /// `false` with no payload (nothing to lose) and for a renderer that carries none.
    var hasUnreadableContent: Bool {
        guard templatePayload != nil else { return false }
        switch kind {
        case .strumming: return strumPattern == nil
        case .fretboard: return fretboardContent == nil
        case .chords: return chordProgression == nil
        case .strumChords: return strumChordSheet == nil
        case .flashcard: return quizContent == nil
        case .metronome: return false
        }
    }

    /// The decoded **strumming** pattern, or `nil` when this isn't a strumming-template exercise
    /// (its renderer isn't `.strumming`), the payload is absent, or it can't be decoded (a newer
    /// build's blob an older build can't read). A `nil` here sends the run screen to the metronome
    /// renderer (T5).
    var strumPattern: StrumPattern? {
        guard kind == .strumming, let data = templatePayload else { return nil }
        return (try? JSONDecoder().decode(StrumPattern.self, from: data))?.held
    }

    /// Encode a strumming pattern onto the payload. **Does not touch the template** — the template
    /// is immutable and set at creation (ADR 0068, revised), so this only ever runs for an exercise
    /// that already *is* a strumming drill; it just updates the pattern the lane renders. Encode
    /// failure leaves no payload rather than a stale one (the run then falls back to the metronome
    /// underlay, the safe default, T5). A payload this build can't read is left as it is
    /// (`hasUnreadableContent`).
    func setStrumPattern(_ pattern: StrumPattern) {
        guard !hasUnreadableContent else { return }
        templatePayload = try? JSONEncoder().encode(pattern)
    }

    /// The decoded **fretboard content** — a generated run or a custom drill (ADR 0065 build 2) —
    /// or `nil` when this isn't a fretboard-template exercise, the payload is absent, or it can't be
    /// decoded. Back-compat: a pre-generative blob was written as a bare `FretboardDrill`, so a blob
    /// that isn't a `FretboardContent` is best-effort decoded as one and wrapped in `.custom`.
    var fretboardContent: FretboardContent? {
        guard kind == .fretboard, let data = templatePayload else { return nil }
        if let content = try? JSONDecoder().decode(FretboardContent.self, from: data) { return content.held }
        if let drill = try? JSONDecoder().decode(FretboardDrill.self, from: data) { return .custom(drill.held) }
        return nil
    }

    /// The rendered **fretboard drill** — the run screen's single read (T5): a generated run
    /// expanded, a custom drill as authored, then played the way the template plays it (a Legato drill
    /// gains its hammer-ons and pull-offs, ADR 0251). `nil` sends the run to the metronome renderer,
    /// which is exactly what a fretboard-family exercise carrying no payload should do.
    var fretboardDrill: FretboardDrill? {
        fretboardContent.map {
            template.articulating($0.drill(instrument: instrument, beatsPerBar: beatsPerBar))
        }
    }

    /// Encode fretboard content onto the payload. Like `setStrumPattern`, it leaves the immutable
    /// template alone (ADR 0068, revised) and only updates what the board renders; an encode failure
    /// leaves no payload rather than a stale one (run falls back to the metronome underlay).
    func setFretboardContent(_ content: FretboardContent) {
        guard !hasUnreadableContent else { return }
        templatePayload = try? JSONEncoder().encode(content)
    }

    /// The decoded **chord progression**, or `nil` when this isn't a chords-template exercise, the
    /// payload is absent, or it can't be decoded. A `nil` sends the run to the metronome renderer (T5).
    var chordProgression: ChordProgression? {
        guard kind == .chords, let data = templatePayload else { return nil }
        return (try? JSONDecoder().decode(ChordProgression.self, from: data))?.held
    }

    /// Encode a chord progression onto the payload — leaves the immutable template alone (ADR 0068,
    /// revised); an encode failure leaves no payload rather than a stale one.
    func setChordProgression(_ progression: ChordProgression) {
        guard !hasUnreadableContent else { return }
        templatePayload = try? JSONEncoder().encode(progression)
    }

    /// The decoded **strum-chord sheet**, or `nil` when this isn't a strum-chords-template exercise,
    /// the payload is absent, or it can't be decoded. A `nil` sends the run to the metronome renderer
    /// (T5).
    var strumChordSheet: StrumChordSheet? {
        guard kind == .strumChords, let data = templatePayload else { return nil }
        return (try? JSONDecoder().decode(StrumChordSheet.self, from: data))?.held
    }

    /// Encode a strum-chord sheet onto the payload — leaves the immutable template alone (ADR 0068,
    /// revised); an encode failure leaves no payload rather than a stale one.
    func setStrumChordSheet(_ sheet: StrumChordSheet) {
        guard !hasUnreadableContent else { return }
        templatePayload = try? JSONEncoder().encode(sheet)
    }

    /// The decoded **saved round of puzzles** (ADR 0378 D8), or `nil` when this isn't a Puzzles exercise, the
    /// payload is absent, or no puzzle in it is one this build knows.
    var quizContent: QuizExerciseContent? {
        guard kind == .flashcard, let data = templatePayload else { return nil }
        return try? JSONDecoder().decode(QuizExerciseContent.self, from: data)
    }

    /// A saved round this build reads **only in part** (ADR 0380 D3): a newer Red Moon saved a puzzle, a setting
    /// or a field this one doesn't know. The round runs on what this build knows, but writing it back would drop
    /// the rest, so Edit puzzles isn't offered on it and `setQuizContent` leaves it alone. It's found by writing
    /// out what was read and looking there for all that's stored: whatever reading dropped or changed is missing.
    /// What's only in the new writing is a setting an earlier build didn't have, so a round it saved reads whole.
    /// `false` with no round, and with none this build can read, which `hasUnreadableContent` says.
    var quizContentIsReadInPart: Bool {
        guard let data = templatePayload, let content = quizContent else { return false }
        guard let written = try? JSONEncoder().encode(content),
              let stored = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rewritten = try? JSONSerialization.jsonObject(with: written) as? [String: Any] else { return true }
        return !Self.holds(rewritten, all: stored)
    }

    /// Whether `written` has every value `stored` has, a group of settings looked into one at a time.
    private static func holds(_ written: [String: Any], all stored: [String: Any]) -> Bool {
        stored.allSatisfy { key, value in
            if let group = value as? [String: Any] {
                return (written[key] as? [String: Any]).map { holds($0, all: group) } ?? false
            }
            return (value as? NSObject) == (written[key] as? NSObject)
        }
    }

    /// Encode a saved round onto the payload, and set what the exercise works on from its puzzles: Works on
    /// follows the ticks (ADR 0380 D3), so the two are only ever written together. Only a Puzzles exercise
    /// takes it, since it writes Works on too, and a payload this build can't read, in whole or in part, is left
    /// as it is (`hasUnreadableContent`, `quizContentIsReadInPart`). Never touches the immutable template.
    func setQuizContent(_ content: QuizExerciseContent) {
        guard kind == .flashcard, !hasUnreadableContent, !quizContentIsReadInPart,
              let data = try? JSONEncoder().encode(content) else { return }
        templatePayload = data
        skillIDs = content.skills
    }
}
