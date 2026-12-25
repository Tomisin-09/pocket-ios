import Foundation

/// A round's taps on the neck: what each puzzle makes of one (ADR 0378 D2, 0379 D4, 0404 D6). Every tap that
/// isn't an answer plays its note.
extension QuizRoundModel {
    /// A fret tapped on the neck. In Two notes, a tap on the answer string answers *Put* or *Move*; any
    /// other tap, there or on a chord's shape, plays its note.
    func tap(_ spot: NeckSpot) {
        guard takesTaps, let question else { return }
        switch question {
        case .twoNotes(let asked) where !isAnswered && asked.answers(spot):
            tapped = spot
            settle(asked.isRight(tapped: spot))
        case .twoNotes(let asked): play(.note(asked.neck.played(spot)))
        case .findTheNote(let asked): find(spot, in: asked)
        case .makeTheMode(let asked) where !isAnswered && asked.answers(spot):
            tapped = spot
            settle(asked.isRight(spot))
        case .makeTheMode(let asked): play(.note(asked.neck.played(spot)))
        case .finishTheScale(let asked): finish(spot, in: asked)
        case .triads(let asked): play(.note(asked.neck.played(spot)))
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

    /// *Show the rest* gives up: every place plays, or the whole scale.
    func showTheRest() {
        guard takesTaps, !isAnswered, let question else { return }
        switch question {
        case .findTheNote(let asked) where asked.isEveryPlace: settle(false, nextIsClear: false)
        case .finishTheScale: settle(false, nextIsClear: false)
        default: break
        }
    }

    /// A wrong tap on one string, then the place asked, this long after.
    static let answerAfterTap = 0.7
}
