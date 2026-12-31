import SwiftUI

/// Triads the other way round (ADR 0434 D1): the chord and its inversion are named, and the player finds the three notes on
/// the strings lit. Each note found lights green with its part in the chord, and any other fret on those strings is struck.
/// Anywhere the shape can be played up to the 12th fret counts (D2).
struct FindTheTriadPage: View {
    let model: QuizRoundModel
    let question: TriadQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context

    private var neck: QuizNeck { question.neck }
    /// The shape where the answer shows it.
    private var shown: TriadQuestion { model.shown(question) }

    var body: some View {
        let light = question.light
        QuizPage(header: QuizQuestionHeader(quiz: .triads, isBack: isBack,
                                            title: QuizCopy.findTitle(question, preference: model.spelling),
                                            sub: QuizCopy.onStrings(question.strings, neck: neck)),
                 waitsOnTheNeck: !model.isAnswered) {
            QuizNeckView(neck: neck, frets: QuizNeck.frets, metrics: .fitted(QuizNeck.frets), dots: dots,
                         muted: Set(neck.strings).subtracting(light.strings), light: model.isAnswered ? nil : light,
                         onTap: { model.tap($0) },
                         answering: model.isAnswered ? nil
                             : .init(aim: { light.contains($0) ? $0 : nil }, choose: { model.tap($0) }))
                .quizPagePadding(top: 20)
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.findHeadline(question, right: model.wasRight,
                                                               preference: model.spelling),
                               wasRight: model.wasRight, after: also, isLast: model.progress.isLast, hasYours: false,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context, pageMoved: $0) },
                               extra: {
                                   QuizToneTiles(tiles: shown.tiles(preference: model.spelling),
                                                 caption: QuizCopy.lowToHigh, play: { model.hearTile($0) })
                               })
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            } else {
                QuizFoundRow(found: model.found.count, total: question.notes.count) { model.showTheRest() }
            }
        }
    }

    private var also: [QuizLine] {
        QuizCopy.alsoLine(question, shown: shown.notes).map { [QuizLine(text: $0, tone: .secondary)] } ?? []
    }

    private var dots: [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        if model.isAnswered {
            for place in question.places where place != shown.notes {
                for spot in place { dots[spot] = dot(spot, .left, "also here") }
            }
            for (index, spot) in shown.notes.enumerated() {
                let isFound = model.found.contains(spot)
                dots[spot] = dot(spot, isFound ? .answer : .another,
                                 (isFound ? "found" : "not found") + (index == 0 ? ", lowest" : ""))
                dots[spot]?.ring = index == 0 ? .answer : nil
            }
        } else {
            for spot in model.found { dots[spot] = dot(spot, .answer, "found") }
        }
        for spot in model.strays { dots[spot] = .stray(mark(spot), spoken: "\(spokenPart(spot)), not in the shape") }
        return dots
    }

    private func dot(_ spot: NeckSpot, _ style: QuizDotStyle, _ state: String) -> QuizNeckView.Dot {
        .init(style: style, square: interval(spot) == 0, text: mark(spot), spoken: "\(spokenPart(spot)), \(state)")
    }

    /// A fret by what it is to the chord's root, as the shape's notes are marked.
    private func interval(_ spot: NeckSpot) -> Int { (((neck.midi(spot) ?? 0) - question.root) % 12 + 12) % 12 }
    private func mark(_ spot: NeckSpot) -> String { QuizCopy.degree(interval(spot)) }

    private func spokenPart(_ spot: NeckSpot) -> String {
        ChordTone(semitonesAboveRoot: interval(spot)).map(QuizCopy.spoken) ?? QuizCopy.interval(interval(spot))
    }
}

extension TriadQuestion {
    /// Its notes as tiles under an answer, low to high, the lowest outlined: it's what decides the inversion.
    func tiles(preference: NoteSpelling) -> [QuizToneTiles.Tile] {
        zip(tones.indices, tones).map { index, tone in
            QuizToneTiles.Tile(id: index,
                               note: QuizCopy.note(of: tone, root: root, minor: isMinor, preference: preference),
                               mark: QuizCopy.mark(tone), spoken: QuizCopy.spoken(tone), isAnswer: index == 0)
        }
    }
}

/// Stay in position (ADR 0434 D3, D4): a progression's chords in a row, and a few frets of three strings to find them in, one
/// after another. The chord before stays as outlines, so the player sees how little moves. Answered, the neck follows the
/// progression as it plays, a chord tapped in the row shows its shape, and the one on the neck is ringed in the row.
struct StayInPositionPage: View {
    let model: QuizRoundModel
    let question: StayInPositionQuestion
    let isBack: Bool

    @Environment(\.modelContext) private var context
    @Environment(\.quizIsShort) private var isShort

    private var hunt: StayHunt { model.stay ?? StayHunt(question) }

    /// The chord on the neck: the one being looked for, or, answered, the one the model says.
    private var place: Int { shown ?? hunt.place ?? 0 }
    /// The chord whose shape the answer shows.
    private var shown: Int? { model.isAnswered ? model.stayPlace : nil }

    var body: some View {
        QuizPage(header: QuizQuestionHeader(quiz: .stayInPosition, isBack: isBack,
                                            title: model.isAnswered ? question.steps.numerals
                                                : QuizCopy.stayTitle(question, place, preference: model.spelling),
                                            sub: model.isAnswered
                                                ? QuizCopy.stayName(question, preference: model.spelling)
                                                : QuizCopy.sub(question, preference: model.spelling)),
                 waitsOnTheNeck: !model.isAnswered) {
            if isShort {
                HStack(spacing: 14) {
                    QuizChordSlots(slots: slots, lit: shown, isColumn: true)
                    neck
                }
                .quizPagePadding(top: 0)
            } else {
                QuizChordSlots(slots: slots, lit: shown, closesUp: true)
                    .quizPagePadding(top: 16)
                neck.quizPagePadding(top: 14)
            }
        } footer: {
            if model.isAnswered {
                QuizAnswerCard(headline: QuizCopy.stayHeadline(question, right: model.wasRight),
                               wasRight: model.wasRight,
                               lines: [QuizLine(text: QuizCopy.furthestLine(
                                   StayInPositionQuestion.furthestMove(hunt.all)))],
                               isLast: model.progress.isLast, hasYours: false,
                               hearIt: { model.hearIt() }, hearYours: { model.hearYours() },
                               next: { model.next(in: context, pageMoved: $0) })
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
            } else {
                QuizFoundRow(found: hunt.shapes.count, total: question.steps.count) { model.showTheRest() }
            }
        }
        // The neck clears for the next chord, which VoiceOver would otherwise have to go and look for.
        .onChange(of: hunt.shapes.count) { _, count in
            guard !model.isAnswered, count > 0 else { return }
            let next = QuizCopy.stayTitle(question, count, preference: model.spelling)
            AccessibilityNotification.Announcement("\(name(of: count - 1)) found. \(next)").post()
        }
    }

    private var neck: some View {
        let light = question.light
        return QuizNeckView(neck: question.neck, frets: question.frets, metrics: .scale, dots: dots,
                            muted: Set(question.neck.strings).subtracting(light.strings),
                            light: model.isAnswered ? nil : light, onTap: { model.tap($0) },
                            answering: model.isAnswered ? nil
                                : .init(aim: { light.contains($0) ? $0 : nil }, choose: { model.tap($0) }))
    }

    private func name(of place: Int) -> String {
        QuizCopy.chord(place, of: question, preference: model.spelling)
    }

    private var slots: [QuizChordSlots.Slot] {
        question.steps.indices.map { place in
            let step = question.steps[place], isShown = model.isAnswered || hunt.hasFound(place)
            let isNext = !model.isAnswered && hunt.place == place
            return .init(id: place, text: step.numeral, colour: isShown ? QuizProgressionLines.colour(step) : nil,
                         under: name(of: place), isActive: isNext,
                         spoken: "Chord \(place + 1): \(step.numeral), \(name(of: place))"
                             + (isNext ? ", find this one" : (hunt.hasFound(place) ? ", found" : ""))
                             + (place == shown ? ", on the neck" : "")) {
                model.strum(place: place)
            }
        }
    }

    private var dots: [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        if place > 0 {
            let before = "from \(name(of: place - 1))"
            for spot in hunt.shape(of: place - 1) { dots[spot] = .init(style: .left, spoken: before) }
        }
        if model.isAnswered {
            // Given up partway through a chord, the notes found of it stay found.
            let begun = hunt.place == place ? hunt.found : []
            for spot in hunt.shape(of: place) {
                let isFound = hunt.hasFound(place) || begun.contains(spot)
                dots[spot] = dot(spot, isFound ? .answer : .another, isFound ? "found" : "not found")
            }
        } else {
            for spot in hunt.found { dots[spot] = dot(spot, .answer, "found") }
        }
        for spot in hunt.strays(of: place) {
            dots[spot] = .stray(QuizCopy.degree(interval(spot)), spoken: "not in \(name(of: place))")
        }
        return dots
    }

    private func dot(_ spot: NeckSpot, _ style: QuizDotStyle, _ state: String) -> QuizNeckView.Dot {
        let tone = question.tone(of: spot, in: place) ?? .root
        return .init(style: style, square: tone == .root, text: QuizCopy.mark(tone),
                     spoken: "\(QuizCopy.spoken(tone)) of \(name(of: place)), \(state)")
    }

    private func interval(_ spot: NeckSpot) -> Int {
        (((question.neck.midi(spot) ?? 0) - question.key.rootPitchClass(of: question.steps[place])) % 12 + 12) % 12
    }
}
