import Foundation

/// Chord shapes looked for on the neck (ADR 0434): a triad in one inversion, and a progression's chords in turn. And a chord
/// in its scale, or the scale around it (ADR 0436).
extension QuizRoundModel {
    // MARK: - Triads, to find

    /// The triad where the answer shows it: where it was found, or, given up, the place begun or the lowest.
    func shown(_ asked: TriadQuestion) -> TriadQuestion {
        guard asked.asksFor == .find else { return asked }
        return asked.at(ShapeHunt(places: asked.places, found: found).left.first ?? asked.notes)
    }

    /// A fret tapped plays its note. One of the shape's is found, and any other fret of its three strings is struck, the
    /// chord's own notes too where they'd make another inversion. The last one found answers, right where none was struck.
    func find(_ spot: NeckSpot, in asked: TriadQuestion) {
        let note = GuitarPhrase.note(asked.neck.played(spot))
        guard !isAnswered, asked.asksFor == .find, asked.light.contains(spot) else { return play(note) }
        switch ShapeHunt(places: asked.places, found: found).look(at: spot) {
        case .heard: play(note)
        case .wrong:
            if !strays.contains(spot) { strays.append(spot) }
            play(note)
        case .found:
            found.append(spot)
            if found.count == asked.notes.count { settle(strays.isEmpty) } else { play(note) }
        }
    }

    // MARK: - Chords in the scale

    /// A fret tapped plays its note. One of those looked for is found, and one that's wrong here is struck
    /// (`ChordInScaleQuestion.look`). Off the three strings, and where the question asks for a number, it's only heard. The last
    /// one found answers, right where none was struck, and is followed by the chord in its key.
    func find(_ spot: NeckSpot, in asked: ChordInScaleQuestion) {
        let note = GuitarPhrase.note(asked.neck.played(spot))
        guard !isAnswered, asked.asksFor != .number, asked.light.contains(spot) else { return play(note) }
        switch asked.look(at: spot, found: found) {
        case .heard: play(note)
        case .wrong:
            if !strays.contains(spot) { strays.append(spot) }
            play(note)
        case .found:
            found.append(spot)
            if found.count == asked.target.count { settle(strays.isEmpty) } else { play(note) }
        }
    }

    // MARK: - Stay in position

    /// A fret tapped, for the chord being looked for (`StayHunt`). Its last note strums it, and the last chord's is followed by
    /// the whole progression.
    func stay(_ spot: NeckSpot, in asked: StayInPositionQuestion) {
        let note = GuitarPhrase.note(asked.neck.played(spot))
        guard !isAnswered, var hunt = stay else { return play(note) }
        let tap = hunt.tap(spot), last = asked.steps.count - 1
        stay = hunt
        guard case .chord(let shape) = tap else { return play(note) }
        guard hunt.place == nil else {
            hasMovedOn()
            return play(asked.strum(shape))
        }
        settle(hunt.isRight, plays: false)
        play(asked.sound(of: [shape] + hunt.all), chords: [last] + Array(asked.steps.indices))
    }

    /// The chord whose shape the neck shows once it's answered: the one last heard in the progression or tapped in the row, and
    /// until then the last.
    var stayPlace: Int { stayShown ?? max(0, (stay?.question.steps.count ?? 1) - 1) }

    /// A chord tapped in the row plays, and once it's answered the neck shows it. Before then it's in its lowest shape here, so
    /// it's heard and never seen.
    func show(chord place: Int, of asked: StayInPositionQuestion) {
        if isAnswered { stayShown = place }
        play(asked.strum(stay?.shape(of: place) ?? []))
    }
}
