import XCTest
@testable import Pocket

/// How each kind of question sounds (ADR 0378 D6): the phrasings Tomisin heard on the phone on 2026-12-18
/// (slice 1), now the quizzes' own. Each is held against the phrase the Debug screen played then, built the
/// way it was built then.
final class QuizSoundTests: XCTestCase {

    /// C3 on the A string and G3 on the D string.
    private let low = NeckSpot(string: 4, fret: 3)
    private let high = NeckSpot(string: 3, fret: 5)

    func testTwoNotesPlaysOneThenTheOtherThenBothAsHeard() {
        let heard = GuitarPhrase.interval(low, high)
            .then(.interval(low, high, together: true), after: 2 * GuitarPhrase.intervalGap)
        XCTAssertEqual(QuizSound.twoNotes(low, high), heard)
        XCTAssertEqual(QuizSound.twoNotes(low, high).picks.map(\.spot), [low, high, low, high])
        let times = QuizSound.twoNotes(low, high).picks.map(\.time)
        for (time, expected) in zip(times, [0, 0.8, 1.6, 1.611]) { XCTAssertEqual(time, expected, accuracy: 1e-9) }
    }

    func testATriadPlaysItsNotesOneAtATimeLowToHighThenTogetherAsHeard() {
        let triad = [NeckSpot(string: 2, fret: 5), NeckSpot(string: 1, fret: 5), NeckSpot(string: 0, fret: 3)]
        let heard = triad.enumerated()
            .reduce(GuitarPhrase()) { phrase, step in
                phrase.then(.note(step.element), after: Double(step.offset) * 0.35)
            }
            .then(.shape([3, 5, 5, nil, nil, nil]), after: 1.3)
        XCTAssertEqual(QuizSound.arpeggioThenChord(triad), heard)
        XCTAssertEqual(QuizSound.arpeggioThenChord(triad.reversed()), heard, "given high to low, it still rises")
        XCTAssertEqual(QuizSound.arpeggioGap, 0.35)
        XCTAssertEqual(QuizSound.chordAfterArpeggio, 1.3)
    }

    func testAChordThenOneOfItsNotesPlaysAsHeard() {
        let openC: [Int?] = [0, 1, 0, 2, 3, nil]
        let third = NeckSpot(string: 3, fret: 2)
        XCTAssertEqual(QuizSound.chordThenNote(openC, third),
                       GuitarPhrase.shape(openC).then(.note(third), after: 1.1))
        XCTAssertEqual(QuizSound.chordThenNote(openC, third).picks.last?.spot, third)
    }

    func testAProgressionInAKeyPlaysAsTheSameChordsNamedPlay() {
        let steps = [ProgressionStep(0), ProgressionStep(7), ProgressionStep(9, .minor), ProgressionStep(5)]
        let named = [LoopChord(letter: 4), LoopChord(letter: 1), LoopChord(letter: 2, quality: .minor),
                     LoopChord(letter: 0)]
        XCTAssertEqual(QuizSound.progression(steps, in: ProgressionKey(tonic: 7)), GuitarPhrase.progression(named),
                       "I–V–vi–IV in G is G, D, Em and C")
        XCTAssertEqual(GuitarPhrase.progression(roots: [(root: 7, quality: .major), (root: 2, quality: .major)]),
                       GuitarPhrase.progression([LoopChord(letter: 4), LoopChord(letter: 1)]))
    }

    /// Everything Make the mode can ask, on both necks: the scale is heard, and then the mode, on the same root. The
    /// common shape of E Dorian or D Mixolydian hasn't the whole octave by the 12th fret, so those climb in another.
    func testEveryModeQuestionPlaysTheScaleAndThenTheMode() {
        var roots = Set<Int>()
        for instrument in [Instrument.guitar, .bass] {
            for mode in ScaleSet.toMake.scales {
                for question in ScaleShapes.allCases.flatMap({
                    MakeTheModeQuestion.questions(mode, $0, on: instrument)
                }) {
                    let picks = question.sound.picks.sorted { $0.time < $1.time }
                    XCTAssertEqual(picks.count, 20, "\(mode) on \(question.root): each the root twice, and eight notes")
                    XCTAssertNil(question.sound.drone, "only Which scale? has the organ (ADR 0418 D4)")
                    for (scale, half) in [(question.scale, picks.prefix(10)), (mode, picks.suffix(10))] {
                        let notes = half.compactMap { GuitarPhrase.midi($0.spot) }
                        let low = notes.min() ?? 0
                        XCTAssertEqual(low % 12, question.root)
                        XCTAssertEqual(notes.filter { $0 != low }.map { $0 - low - 12 }, scale.intervals + [12],
                                       "\(scale) on \(question.root) isn't what's heard")
                        XCTAssertEqual(half.filter { $0.spot.string == 5 }.count, 2,
                                       "\(scale) on \(question.root): a note of the climb cuts the root off")
                    }
                    roots.insert(question.root)
                }
            }
        }
        XCTAssertTrue(roots.isSuperset(of: [2, 3, 4]), "D, E♭ and E among them")
    }
}
