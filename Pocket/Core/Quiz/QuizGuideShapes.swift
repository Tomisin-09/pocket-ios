import Foundation

/// What the guides show and play (ADR 0418 D3), from the same necks, shapes and sounds as the puzzles. Chords, scales
/// and modes are all on A, so what changes from one to the next is the kind and never the root.
enum QuizGuideShapes {
    static let root = 9

    /// A chord of each kind on A, in the shape the chord puzzles play.
    static func chord(_ quality: ChordGrip.Quality, plays: ChordPlays = .strummed) -> WhichChordQuestion {
        WhichChordQuestion(root: root, quality: quality,
                           frets: ProgressionResolver.shape(root: root, quality: quality).frets, kinds: .all,
                           plays: plays)
    }

    /// A major or A minor on a set of strings in its three inversions, root position first, each as low as it goes.
    static func triads(on strings: TriadStrings, isMinor: Bool, instrument: Instrument) -> [TriadQuestion] {
        let neck = QuizNeck.of(instrument)
        let shapes = TriadShapes.all(root: root, intervals: isMinor ? [0, 3, 7] : [0, 4, 7], on: strings,
                                     maxFret: QuizNeck.frets.upperBound)
            .filter { $0.highestFret - $0.lowestFret <= TriadQuestion.span }
        return TriadQuestion.Inversion.allCases.compactMap { inversion in
            shapes.first { $0.inversion == inversion.rawValue }.map { shape in
                TriadQuestion(root: root, isMinor: isMinor,
                              notes: shape.notes.compactMap {
                                  neck.spot(playedAt: NeckSpot(string: $0.string, fret: $0.fret))
                              },
                              instrument: instrument)
            }
        }
    }

    /// The four-chord loop in C, in the frets a hand covers from the 3rd: Stay in position's guide.
    static func position(on instrument: Instrument) -> StayInPositionQuestion {
        StayInPositionQuestion(steps: [Numeral.one, .five, .six, .four].map(\.step), tonic: 0, isMinor: false,
                               strings: TriadStrings.on(.of(instrument)).first ?? .adg,
                               lowest: StayInPositionQuestion.firstSpot, instrument: instrument)
    }

    /// The strings none of them is on, to cross out. From their notes: a set's own numbers are a guitar's strings.
    static func unplayed(by triads: [TriadQuestion], on neck: QuizNeck) -> Set<Int> {
        Set(neck.strings).subtracting(triads.flatMap(\.notes).map(\.string))
    }

    /// A mode on A, made from its scale's most common shape.
    static func mode(_ mode: GuitarScale, from start: ModeStart = .nearest,
                     instrument: Instrument) -> MakeTheModeQuestion {
        MakeTheModeQuestion(root: root, mode: mode,
                            position: ScaleShape.mostCommon(start.scale(for: mode), root: root).position,
                            instrument: instrument, from: start)
    }

    /// The modes with a flat or more, from major: each has the last one's changes and one of its own.
    static let addingUpFromMajor: [GuitarScale] = [.mixolydian, .dorian, .naturalMinor, .phrygian]

    /// A scale's whole shape on A, the one learned first.
    static func shape(_ scale: GuitarScale) -> ScaleShape { .mostCommon(scale, root: root) }

    /// Chords in the scale's guide: A major's six chords, all in one shape and on one set of strings. That's the most common
    /// shape on a guitar's three highest strings. On a bass's three it hasn't them all, so it's the first shape that has.
    static func chordsInTheScale(on instrument: Instrument) -> [ChordInScaleQuestion] {
        let all = NumberSet.allSix.numerals, places = ChordInScaleQuestion.places(.allFive, on: instrument)
            .filter { $0.key == root }
        let common = ScaleShape.mostCommon(.major, root: root).position
        let positions = [common] + Set(places.map(\.position)).subtracting([common]).sorted()
        for position in positions {
            for strings in TriadStrings.on(.of(instrument)) {
                let here = places.filter { $0.position == position && $0.strings == strings }
                guard here.count == all.count else { continue }
                return here.map { ChordInScaleQuestion($0, asksFor: .number, numbers: .allSix, instrument: instrument) }
            }
        }
        return []
    }

    /// The frets Make the mode's guide shows: the same for all it can show, so the neck stays put as one mode is picked
    /// after another.
    static func modeFrets(on instrument: Instrument) -> ClosedRange<Int> {
        let shown = ModeStart.allCases.flatMap { start in
            start.offers.scales.map { mode($0, from: start, instrument: instrument) }
        }
        return frets(holding: shown.flatMap { $0.notes + $0.movedPlaces })
    }

    /// Finish the scale's, the same way.
    static func shapeFrets(on neck: QuizNeck) -> ClosedRange<Int> {
        frets(holding: toFinish.flatMap { shape($0).notes(on: neck) })
    }

    private static func frets(holding spots: [NeckSpot]) -> ClosedRange<Int> {
        let frets = spots.map(\.fret), low = max(1, frets.min() ?? 1)
        return low...max(low, frets.max() ?? low)
    }

    /// Hear the gap's twelve all start on one note, E3, and go down from it to the open low E.
    static let gapStart = 52

    static func gap(_ interval: Int, _ direction: GapQuestion.Direction) -> GuitarPhrase {
        GapQuestion(interval: interval, direction: direction, first: gapStart, choices: []).sound
    }

    /// The gaps that are easy to take for one another.
    static let closeGaps = [[5, 7], [3, 4], [6, 7], [8, 9], [11, 12]]
    /// The chords that are.
    static let closeKinds: [[ChordGrip.Quality]] = [[.major, .maj7], [.dom7, .maj7], [.minor, .min7], [.sus2, .sus4]]
    /// Which scale?'s seven, by the third they have.
    static let majorThird: [GuitarScale] = [.major, .lydian, .mixolydian]
    static let minorThird: [GuitarScale] = [.naturalMinor, .dorian, .phrygian, .locrian]
    /// Finish the scale's eight in two columns, by the third they have: each scale over its pentatonic, then the modes.
    static let toFinish: [GuitarScale] = [.major, .naturalMinor, .majorPentatonic, .minorPentatonic,
                                          .lydian, .dorian, .mixolydian, .phrygian]
}

/// Two notes' guide: one interval from the 5th fret of a string, everywhere the puzzle could ask for it.
struct GuideInterval: Equatable, Sendable {
    /// The string the root is on.
    let string: Int
    let interval: Int
    var instrument: Instrument = .guitar

    static let rootFret = 5

    /// The strings a root can be on, low to high: every one with a string above it.
    static func strings(on neck: QuizNeck) -> [Int] { neck.strings.dropFirst().reversed() }

    var neck: QuizNeck { .of(instrument) }
    var root: NeckSpot { NeckSpot(string: string, fret: Self.rootFret) }
    private var note: Int { (neck.midi(root) ?? 0) + interval }

    /// Everywhere the puzzle can put the other note: on the higher strings from the nearest, then on a lower one, where only
    /// a minor 2nd from a guitar's B string is in reach.
    var places: [NeckSpot] {
        let all = TwoNotesQuestion.places(for: interval, from: root, on: neck)
        return all.filter { $0.string < string }.reversed() + all.filter { $0.string > string }
    }

    /// On the root's own string, where the neck goes that far.
    var sameString: NeckSpot? { neck.spot(of: note, on: string) }

    /// The two as the puzzle plays them, on the nearest string that has the note.
    var sound: GuitarPhrase {
        guard let place = places.first ?? neck.spot(of: note, beside: root) else { return GuitarPhrase() }
        return QuizSound.twoNotes(neck.played(root), neck.played(place))
    }
}

/// Name the note's guide and Find the note's: one note, everywhere it is up to the 12th fret.
struct GuideNote: Equatable, Sendable {
    let pitchClass: Int
    var instrument: Instrument = .guitar

    /// A note and the same one an octave up, a string between them.
    struct Octave: Equatable, Sendable {
        let low: NeckSpot
        let high: NeckSpot
    }

    var neck: QuizNeck { .of(instrument) }
    var places: [NeckSpot] { neck.places(of: pitchClass) }

    var octaves: [Octave] {
        places.compactMap { low in
            guard let midi = neck.midi(low), let high = neck.spot(of: midi + 12, on: low.string - 2) else { return nil }
            return Octave(low: low, high: high)
        }
    }

    /// The note once, in the octave from C3, on the A string.
    var once: GuitarPhrase { .note(NeckSpot(string: 4, fret: 3 + pitchClass)) }
    /// Every place, one after the other, low to high.
    var everywhere: GuitarPhrase { QuizSound.lowToHigh(places, on: neck) }
}

/// Numbers in a key's guide: where a key's six roots are, from its own note on one of the two lowest strings, whichever
/// is nearer the nut. They sit in the same places from that note in every key.
struct GuideKey: Equatable, Sendable {
    let key: Int
    var instrument: Instrument = .guitar

    var neck: QuizNeck { .of(instrument) }

    /// The key's own note.
    var home: NeckSpot {
        let low = neck.strings.upperBound - 1
        let spots = [low, low - 1].map { string in
            NeckSpot(string: string, fret: ((key - neck.openMidi[string]) % 12 + 12) % 12)
        }
        // Past the open strings, so the iii, a fret back on the next string, is on the neck.
        return spots.filter { $0.fret > 0 }.min { $0.fret < $1.fret } ?? spots[0]
    }

    func root(of numeral: Numeral) -> NeckSpot {
        let home = home
        let along = [0: 0, 2: 2][numeral.semitones]
        return along.map { NeckSpot(string: home.string, fret: home.fret + $0) }
            // The rest are on the next string up, a 4th above it.
            ?? NeckSpot(string: home.string - 1, fret: home.fret + numeral.semitones - 5)
    }

    func question(_ numeral: Numeral) -> NumbersQuestion {
        NumbersQuestion(key: key, numeral: numeral, asksFor: .chord, numbers: .allSix)
    }
}

/// Fill the gaps' guide: one chord, then the next, and how the second feels after it. In C.
struct GuideMove: Equatable, Hashable, Sendable {
    let from: Numeral
    let to: Numeral
    let feels: String

    struct Group: Equatable, Sendable {
        let name: String
        let moves: [GuideMove]
    }

    static let groups = [
        Group(name: "From home, in C", moves: [
            GuideMove(from: .one, to: .four, feels: "Lifts away"),
            GuideMove(from: .one, to: .five, feels: "Leaves you waiting"),
            GuideMove(from: .one, to: .six, feels: "Turns darker"),
            GuideMove(from: .one, to: .flatSeven, feels: "Drops two frets")
        ]),
        Group(name: "Back home", moves: [
            GuideMove(from: .five, to: .one, feels: "Lands"),
            GuideMove(from: .four, to: .one, feels: "Settles more gently")
        ]),
        Group(name: "In between", moves: [
            GuideMove(from: .two, to: .five, feels: "Gets ready for home"),
            GuideMove(from: .six, to: .four, feels: "Brightens again")
        ])
    ]

    var sound: GuitarPhrase { QuizSound.progression([from.step, to.step], in: ProgressionKey(tonic: 0)) }
}

/// Which progression?'s guide: one of the eight, in C, or in A minor where it starts on a minor home.
struct GuideProgression: Equatable, Sendable {
    let steps: [ProgressionStep]
    /// What the app calls it, where it has a name: "Four-chord loop".
    let name: String?

    static let all = QuizProgressions.common.map { GuideProgression(steps: $0.steps, name: $0.detail) }
        + [GuideProgression(steps: QuizProgressions.oneFiveFour, name: nil)]

    var key: ProgressionKey { steps.readsAsMinor ? ProgressionKey(tonic: 9, isMinor: true) : ProgressionKey(tonic: 0) }
    var sound: GuitarPhrase { QuizSound.progression(steps, in: key) }
}
