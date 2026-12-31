import SwiftUI

/// Two notes' guide (ADR 0418): one interval from the 5th fret of a string, everywhere a hand can reach it.
struct TwoNotesGuide: View {
    let player: QuizGuidePlayer
    @State private var shown: GuideInterval

    init(player: QuizGuidePlayer, instrument: Instrument) {
        self.player = player
        // A 6th to start with: what two strings over is for.
        _shown = State(initialValue: GuideInterval(string: QuizNeck.of(instrument).strings.upperBound - 1, interval: 9,
                                                   instrument: instrument))
    }

    var body: some View {
        let neck = shown.neck
        QuizGuideLabel(text: QuizCopy.rootOnThisString)
        QuizSegments(options: GuideInterval.strings(on: neck).map { string in
                         .init(value: string, text: QuizCopy.letter(string, on: neck),
                               spoken: "\(QuizCopy.capitalised(QuizCopy.string(string, on: neck))) string")
                     },
                     selection: shown.string, identifier: { UITestHooks.quizGuideChoice("string.\($0)") },
                     choose: { show(string: $0, interval: shown.interval) })
        QuizGuideNeck(neck: neck, dots: dots)
        QuizGuideCaption(caption: QuizCopy.caption(shown), others: IntervalSet.range.map { interval in
            QuizCopy.caption(GuideInterval(string: shown.string, interval: interval, instrument: shown.instrument))
        })
        QuizGuideGrid(columns: 3) {
            ForEach(Array(IntervalSet.range), id: \.self) { interval in
                let name = QuizCopy.capitalised(QuizCopy.interval(interval)), isChosen = interval == shown.interval
                QuizGuideChoice(name: "\(interval)", isChosen: isChosen, spoken: name) {
                    show(string: shown.string, interval: interval)
                } label: {
                    QuizGuideWords(name: name, isChosen: isChosen)
                }
            }
        }
    }

    private func show(string: Int, interval: Int) {
        shown = GuideInterval(string: string, interval: interval, instrument: shown.instrument)
        player.play(GuideInterval(string: string, interval: interval, instrument: shown.instrument).sound)
    }

    private var dots: [NeckSpot: QuizNeckView.Dot] {
        let mark = QuizCopy.degree(shown.interval), name = QuizCopy.interval(shown.interval)
        var dots = [shown.root: QuizNeckView.Dot(style: .focus, square: true, text: "R", spoken: "the root")]
        for place in shown.places { dots[place] = .init(style: .note, text: mark, spoken: name) }
        if let place = shown.sameString { dots[place] = .init(style: .another, text: mark, spoken: name) }
        return dots
    }
}

/// Name the note's guide and Find the note's (ADR 0418): one note everywhere it is, and for Find the note a line for
/// each octave. Name the note plays it once, and Find the note every place, low to high.
struct NoteGuide: View {
    let player: QuizGuidePlayer
    let findsIt: Bool
    let spelling: NoteSpelling
    @State private var shown: GuideNote

    init(player: QuizGuidePlayer, findsIt: Bool, instrument: Instrument, spelling: NoteSpelling) {
        self.player = player
        self.findsIt = findsIt
        self.spelling = spelling
        // C, and G for Find the note, whose octaves take in every string of a guitar.
        _shown = State(initialValue: GuideNote(pitchClass: findsIt ? 7 : 0, instrument: instrument))
    }

    var body: some View {
        QuizGuideGrid(columns: 6) {
            ForEach(0..<12, id: \.self) { pitchClass in
                let words = QuizCopy.noteChip(pitchClass, in: NoteOptions(), preference: spelling)
                let isChosen = pitchClass == shown.pitchClass
                QuizGuideChoice(name: "note.\(pitchClass)", isChosen: isChosen,
                                spoken: QuizCopy.bothNames(pitchClass)) {
                    let note = GuideNote(pitchClass: pitchClass, instrument: shown.instrument)
                    shown = note
                    player.play(findsIt ? note.everywhere : note.once)
                } label: {
                    QuizGuideWords(name: words.name, line: words.flat, isChosen: isChosen)
                }
            }
        }
        QuizGuideNeck(neck: shown.neck, dots: dots, octaves: findsIt ? shown.octaves : [])
        QuizGuideCaption(caption: findsIt ? QuizCopy.octavesCaption(shown) : QuizCopy.placesCaption(shown))
    }

    private var dots: [NeckSpot: QuizNeckView.Dot] {
        let name = spelling.name(pitchClass: shown.pitchClass)
        return Dictionary(uniqueKeysWithValues: shown.places.map { place in
            (place, .init(style: .focus, text: name, spoken: name))
        })
    }
}

/// Triads' guide (ADR 0418): A or Am in its three inversions on one set of strings, the one tapped lit.
struct TriadsGuide: View {
    let player: QuizGuidePlayer
    let instrument: Instrument
    let spelling: NoteSpelling
    @State private var strings: TriadStrings
    @State private var isMinor = false
    @State private var inversion = TriadQuestion.Inversion.first

    init(player: QuizGuidePlayer, instrument: Instrument, spelling: NoteSpelling) {
        self.player = player
        self.instrument = instrument
        self.spelling = spelling
        _strings = State(initialValue: TriadStrings.on(.of(instrument)).first ?? .adg)
    }

    var body: some View {
        let three = QuizGuideShapes.triads(on: strings, isMinor: isMinor, instrument: instrument)
        let neck = QuizNeck.of(instrument), sets = TriadStrings.on(neck)
        if sets.count > 1 {
            QuizSegments(options: sets.reversed().map { .init(value: $0, text: $0.label) }, selection: strings,
                         identifier: { UITestHooks.quizGuideChoice("strings.\($0.rawValue)") },
                         choose: { show(strings: $0, isMinor: isMinor, inversion: inversion) })
        }
        QuizSegments(options: [.init(value: false, text: "Major"), .init(value: true, text: "Minor")],
                     selection: isMinor, choose: { show(strings: strings, isMinor: $0, inversion: inversion) })
        QuizGuideNeck(neck: neck, dots: dots(three), muted: QuizGuideShapes.unplayed(by: three, on: neck))
        if let shown = three.first(where: { $0.inversion == inversion }) {
            QuizGuideCaption(caption: QuizCopy.caption(shown, preference: spelling),
                             others: three.map { QuizCopy.caption($0, preference: spelling) })
        }
        QuizGuideGrid(columns: 3) {
            ForEach(three, id: \.inversion) { triad in
                let words = QuizCopy.chip(triad.inversion), isChosen = triad.inversion == inversion
                QuizGuideChoice(name: "inversion.\(triad.inversion.rawValue)", isChosen: isChosen,
                                spoken: QuizCopy.name(triad.inversion)) {
                    show(strings: strings, isMinor: isMinor, inversion: triad.inversion)
                } label: {
                    QuizGuideWords(name: "\(words.top)\n\(words.bottom)",
                                   line: triad.tones.map(QuizCopy.mark).joined(separator: " "), isChosen: isChosen)
                }
            }
        }
    }

    private func show(strings: TriadStrings, isMinor: Bool, inversion: TriadQuestion.Inversion) {
        self.strings = strings
        self.isMinor = isMinor
        self.inversion = inversion
        let three = QuizGuideShapes.triads(on: strings, isMinor: isMinor, instrument: instrument)
        if let shown = three.first(where: { $0.inversion == inversion }) { player.play(shown.sound) }
    }

    private func dots(_ three: [TriadQuestion]) -> [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        for triad in three {
            let isShown = triad.inversion == inversion
            for (spot, tone) in zip(triad.notes, triad.tones) {
                let tells = QuizCopy.spoken(tone)
                dots[spot] = .init(style: isShown ? (tone == .root ? .focus : .note) : .left, square: tone == .root,
                                   text: QuizCopy.mark(tone),
                                   spoken: isShown ? tells : "\(tells), in \(QuizCopy.name(triad.inversion))")
            }
        }
        return dots
    }
}

/// Stay in position's guide (ADR 0434 D5): four chords in one spot, the one tapped lit and the one before it outlined.
struct StayInPositionGuide: View {
    let player: QuizGuidePlayer
    let instrument: Instrument
    let spelling: NoteSpelling
    /// The second chord to start with, so there's one before it to move from.
    @State private var place = 1

    var body: some View {
        let question = QuizGuideShapes.position(on: instrument), neck = question.neck
        QuizGuideNeck(neck: neck, frets: question.frets, dots: dots(question),
                      muted: Set(neck.strings).subtracting(question.light.strings))
        QuizGuideCaption(caption: QuizCopy.caption(question, place: place, preference: spelling),
                         others: question.steps.indices.map {
                             QuizCopy.caption(question, place: $0, preference: spelling)
                         })
        QuizGuideGrid(columns: question.steps.count) {
            ForEach(question.steps.indices, id: \.self) { index in
                let name = QuizCopy.chord(index, of: question, preference: spelling), isChosen = index == place
                QuizGuideChoice(name: "chord.\(index)", isChosen: isChosen,
                                spoken: "\(question.steps[index].numeral), \(name)") {
                    place = index
                    if let notes = question.places(of: index).first { player.play(question.strum(notes)) }
                } label: {
                    QuizGuideWords(name: question.steps[index].numeral, line: name, isChosen: isChosen)
                }
            }
        }
        QuizPlayLabelButton(title: QuizCopy.hearAllFour) { player.play(question.sound) }
            .padding(.top, 2)
    }

    private func dots(_ question: StayInPositionQuestion) -> [NeckSpot: QuizNeckView.Dot] {
        var dots: [NeckSpot: QuizNeckView.Dot] = [:]
        if place > 0 {
            let before = QuizCopy.chord(place - 1, of: question, preference: spelling)
            for spot in question.places(of: place - 1).first ?? [] {
                dots[spot] = .init(style: .left, spoken: "from \(before)")
            }
        }
        for spot in question.places(of: place).first ?? [] {
            let tone = question.tone(of: spot, in: place) ?? .root
            dots[spot] = .init(style: tone == .root ? .focus : .note, square: tone == .root, text: QuizCopy.mark(tone),
                               spoken: QuizCopy.spoken(tone))
        }
        return dots
    }
}
