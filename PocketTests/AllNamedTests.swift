import XCTest
@testable import Pocket

/// **All named** in Name the notes (ADR 0373 D5–D8): the moment the last unnamed note goes, and what the
/// strip and the banner say then. Never a verdict (ADR 0070): these are counts.
final class AllNamedTests: XCTestCase {

    private let neckA = PieceLabel.fretted(string: 3, fret: 2)
    private let neckB = PieceLabel.fretted(string: 2, fret: 5)

    // MARK: - The moment (D5, D8)

    func testTheLastNameGoingInIsTheMoment() {
        XCTAssertEqual(AllNamed.change(from: [neckA, nil], to: [neckA, .pitchClass(9)]), .named)
    }

    func testANamedPieceOpenedOrChangedIsntTheMomentAgain() {
        XCTAssertEqual(AllNamed.change(from: [neckA, neckB], to: [neckA, neckB]), .none, "nothing has just happened")
        XCTAssertEqual(AllNamed.change(from: [neckA, neckB], to: [neckA, .pitchClass(9)]), .none,
                       "renaming a note with every note named isn't the moment")
    }

    func testTakingTheLastUnnamedNoteOutIsTheMoment() {
        XCTAssertEqual(AllNamed.change(from: [neckA, nil], to: [neckA]), .named)
    }

    func testANoteUnnamedAgainTakesItBack() {
        XCTAssertEqual(AllNamed.change(from: [neckA, neckB], to: [neckA, nil]), .unnamedAgain, "↶ took a name back")
        XCTAssertEqual(AllNamed.change(from: [neckA, neckB], to: [neckA, nil, neckB]), .unnamedAgain,
                       "Missed a note? added one, unnamed")
    }

    func testAPassWithNoNotesIsNeverNamed() {
        XCTAssertFalse(AllNamed.isAllNamed([]))
        XCTAssertEqual(AllNamed.change(from: [], to: []), .none)
    }

    // MARK: - The strip's line (D7)

    func testTheLineCountsWhatsLeftToName() {
        let caption = AllNamed.caption([nil, neckA, nil], chords: false)
        XCTAssertFalse(caption.isAllNamed)
        XCTAssertEqual(caption.text, "2 to name")
    }

    func testOnALickItSaysWhatIsntOnTheNeck() {
        // A note by ear and a dead note by ear have no string; ✕s on the neck do.
        let labels: [PieceLabel?] = [neckA, .pitchClass(4), .muted, .muted(strings: [4])]
        XCTAssertEqual(AllNamed.notOnTheNeck(labels), 2)
        let caption = AllNamed.caption(labels, chords: false)
        XCTAssertTrue(caption.isAllNamed)
        XCTAssertEqual(caption.text, "All 4 named · 2 not on the neck yet")
    }

    func testOnALickAllOnTheNeckItIsJustAllNamed() {
        XCTAssertEqual(AllNamed.caption([neckA, neckB], chords: false).text, "All 2 named")
    }

    func testOnAChordsLoopItSaysNothingAboutTheNeck() {
        let chords: [PieceLabel?] = [.chord(root: 2, suffix: "m7"), .chord(root: 7, suffix: "7")]
        let caption = AllNamed.caption(chords, chords: true)
        XCTAssertEqual(caption.text, "All 2 named", "a progression named by ear is finished on a Chords loop")
        XCTAssertNil(caption.rest)
    }

    // MARK: - The banner (D6, D7)

    func testItOffersWatchWhereWatchCanOpenAndNotInAnotherKey() {
        XCTAssertEqual(AllNamed.offer(canWatch: true, shifted: false), .watch)
        XCTAssertEqual(AllNamed.offer(canWatch: false, shifted: false), .playThrough)
        XCTAssertEqual(AllNamed.offer(canWatch: true, shifted: true), .playThrough, "nothing is kept to watch")
    }

    func testTheBannerSaysWhatTheNeckWillShow() {
        XCTAssertEqual(AllNamed.line([neckA, neckB], chords: false, offer: .watch, notKept: nil),
                       "The tab is ready. Watch each note light up as the loop plays.")
        XCTAssertEqual(AllNamed.line([neckA, .pitchClass(4)], chords: false, offer: .watch, notKept: nil),
                       "1 isn't on the neck yet: it won't light, and the tab has a gap.")
        XCTAssertEqual(AllNamed.line([neckA, .pitchClass(4), .pitchClass(5), .muted], chords: false, offer: .watch,
                                     notKept: nil),
                       "3 aren't on the neck yet: they won't light, and the tab has gaps.")
    }

    func testAPieceNamedAllByEarIsToldWhereTheTabComesFrom() {
        XCTAssertEqual(AllNamed.line([.pitchClass(4), .pitchClass(5)], chords: false, offer: .playThrough,
                                     notKept: nil),
                       "All by ear. Place them on the neck for tab you can watch.")
    }

    func testAChordsLoopsBannerSaysNothingAboutTheNeck() {
        XCTAssertNil(AllNamed.line([.chord(root: 2, suffix: "")], chords: true, offer: .playThrough, notKept: nil))
    }

    func testInAnotherKeyTheBannerSaysTheNamesArentKept() {
        let notKept = HeardKey(recording: .gMinor, shift: 3).namesNotKept
        XCTAssertEqual(AllNamed.line([neckA], chords: false, offer: .playThrough, notKept: notKept),
                       "Names you make in B♭ minor aren't kept.")
    }
}
