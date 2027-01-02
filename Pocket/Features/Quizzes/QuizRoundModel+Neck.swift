import Foundation

/// A round's taps on the neck: what each puzzle makes of one (ADR 0378 D2, 0379 D4, 0404 D6). Every tap that
/// isn't an answer plays its note.
extension QuizRoundModel {
    /// A fret tapped on the neck. In Two notes, a tap on the answer string answers *Put* or *Move*; any
    /// other tap, there or on a chord's shape, plays its note.
    func tap(_ spot: NeckSpot) { // swiftlint:disable:this cyclomatic_complexity
        guard takesTaps, let question, looking == nil || isAnswered else { return }
        switch question {
        case .twoNotes(let asked) where !isAnswered && asked.answers(spot):
            tapped = spot
            settle(asked.isRight(tapped: spot))
        case .twoNotes(let asked): play(.note(asked.neck.played(spot)))
        case .findTheNote(let asked): find(spot, in: asked)
        case .makeTheMode(let asked): make(spot, in: asked)
        case .finishTheScale(let asked): finish(spot, in: asked)
        case .triads(let asked): find(spot, in: asked)
        case .stayInPosition(let asked): stay(spot, in: asked)
        case .chordsInTheScale(let asked): find(spot, in: asked)
        case .chordTones, .chordTonesByEar, .whichChord: play(.note(spot))
        case .nameTheNote, .hearTheGap, .whichScale, .numbersInAKey, .fillTheGaps, .whichProgression: break
        }
    }

    // MARK: - Find the note

    /// Find the note on one string, answered: the fret tapped where it's right, otherwise the place asked.
    func findAnswer(_ question: FindTheNoteQuestion) -> NeckSpot? {
        guard isAnswered else { return nil }
        if let tapped, question.isRight(tapped) { return tapped }
        return question.spot
    }

    /// A fret tapped (ADR 0379 D4). Every tap plays its note. On one string, a tap on that string answers, and
    /// a wrong one is followed by the place asked. Every place: a place is found, any other fret is struck, and
    /// the last place found answers, right where none was struck.
    private func find(_ spot: NeckSpot, in asked: FindTheNoteQuestion) {
        let note = GuitarPhrase.note(asked.neck.played(spot))
        if !isAnswered, let place = asked.spot, asked.answers(spot) {
            tapped = spot
            let right = asked.isRight(spot)
            settle(right, plays: false)
            play(right ? note : note.then(.note(asked.neck.played(place)), after: Self.answerAfterTap))
            return
        }
        play(note)
        guard !isAnswered, asked.isEveryPlace, asked.answers(spot) else { return }
        look(at: spot, for: asked.places, isStray: !asked.places.contains(spot))
    }

    // MARK: - Make the mode

    /// Where several notes move, whether this one has been found, at any of its places.
    func hasFound(_ change: ScaleChange, among moves: [NeckSpot: ScaleChange]) -> Bool {
        found.contains { moves[$0] == change }
    }

    /// A fret tapped. One that isn't in the shape only plays. Where one note moves, any other answers. Where several do
    /// (ADR 0422 D2), one that moves is found, and is heard where it was and then where it goes, and one that stays is
    /// struck. The last one found answers, right where none was struck.
    private func make(_ spot: NeckSpot, in asked: MakeTheModeQuestion) {
        let note = GuitarPhrase.note(asked.neck.played(spot))
        guard !isAnswered, asked.answers(spot) else { return play(note) }
        guard asked.findsEach else {
            tapped = spot
            return settle(asked.isRight(spot))
        }
        let moves = asked.moves
        guard let change = moves[spot] else {
            if !strays.contains(spot) { strays.append(spot) }
            return play(note)
        }
        guard !hasFound(change, among: moves) else { return play(note) }
        found.append(spot)
        if found.count == asked.changes.count { return settle(strays.isEmpty) }
        play(asked.sound(moving: spot))
    }

    // MARK: - Finish the scale

    /// A fret tapped plays its note. A missing note is found, a fret that isn't in the scale is struck, and any
    /// other note of the scale only plays, since a shape leaves out a note it has on the next string.
    private func finish(_ spot: NeckSpot, in asked: FinishTheScaleQuestion) {
        play(.note(asked.neck.played(spot)))
        guard !isAnswered else { return }
        look(at: spot, for: asked.missing, isStray: !asked.isInTheScale(spot))
    }

    // MARK: - Places looked for

    /// A place found or a fret struck, once each. The last place found answers, right where none was struck.
    private func look(at spot: NeckSpot, for places: [NeckSpot], isStray: Bool) {
        guard !found.contains(spot), !strays.contains(spot) else { return }
        if places.contains(spot) {
            found.append(spot)
            if found.count == places.count { settle(strays.isEmpty, plays: false) }
        } else if isStray {
            strays.append(spot)
        }
    }

    /// *Show the rest* gives up: every place plays, or the whole scale, or the scale and then the mode, or the triad, or the
    /// progression, or the chord in its key.
    func showTheRest() {
        guard takesTaps, !isAnswered, let question else { return }
        switch question {
        case .findTheNote(let asked) where asked.isEveryPlace: settle(false, nextIsClear: false)
        case .finishTheScale: settle(false, nextIsClear: false)
        case .makeTheMode(let asked) where asked.findsEach: settle(false, nextIsClear: false)
        case .triads(let asked) where asked.asksFor == .find: settle(false, nextIsClear: false)
        case .stayInPosition: settle(false, nextIsClear: false)
        case .chordsInTheScale(let asked) where asked.asksFor != .number: settle(false, nextIsClear: false)
        default: break
        }
    }

    /// A wrong tap on one string, then the place asked, this long after.
    static let answerAfterTap = 0.7
}
