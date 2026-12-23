import XCTest
@testable import Pocket

/// **A run in two panes, on an iPad on its side** (ADR 0382 D4): the numbers every size comes from, at each
/// iPad's own window. The boards Tomisin accepted on 2026-12-22 were drawn at 1194 by 834.
///
/// A screen's size is what a run measured on the simulator the same day: the window less 86 pt of status and
/// navigation bar and the home indicator's 25 (iPadOS 26.5).
final class RunPanesTests: XCTestCase {

    private func screen(_ width: CGFloat, _ height: CGFloat) -> CGSize {
        CGSize(width: width, height: height - 86 - 25)
    }

    private func panes(_ width: CGFloat, _ height: CGFloat, chordCard: Bool = false) throws -> RunPanes {
        var panes = try XCTUnwrap(RunPanes(screen: screen(width, height), bottomInset: 25),
                                  "\(width) by \(height) has one column")
        panes.hasChordCard = chordCard
        return panes
    }

    /// A fretboard's card at this scale: the board, its title and the line under it, and the card's padding.
    private func boardCard(_ panes: RunPanes) -> CGFloat {
        2 * RunPanes.cardPadding + RunPanes.cardTitle + RunPanes.cardNote + RunPanes.boardHeight * panes.shapeScale
    }

    private let onTheirSides: [(width: CGFloat, height: CGFloat)] = [
        (1194, 834), (1210, 834), (1180, 820), (1133, 744), (1080, 810), (1024, 768), (1366, 1024), (1376, 1032)
    ]

    // MARK: - Which screens

    func testAnIPadOnItsSideHasTwoPanes() {
        for each in onTheirSides {
            XCTAssertNotNil(RunPanes(screen: screen(each.width, each.height), bottomInset: 25), "\(each)")
        }
        XCTAssertNotNil(RunPanes(screen: screen(924, 834), bottomInset: 25), "an 11-inch with its sidebar")
    }

    func testAnIPadUprightHasOneColumn() {
        for each in onTheirSides {
            XCTAssertNil(RunPanes(screen: screen(each.height, each.width), bottomInset: 25), "\(each) upright")
        }
        XCTAssertNil(RunPanes(screen: screen(863, 744), bottomInset: 25), "a mini on its side with its sidebar")
    }

    func testAnIPhoneNeverHas() {
        for phone in [(402, 874), (440, 956), (375, 667)] as [(CGFloat, CGFloat)] {
            XCTAssertNil(RunPanes(screen: screen(phone.0, phone.1)))
            XCTAssertNil(RunPanes(screen: screen(phone.1, phone.0)))
        }
        XCTAssertNil(RunPanes(screen: .zero), "not measured yet")
    }

    /// The keyboard takes about 400 pt, which leaves a 13-inch upright wider than it is tall. It changes nothing.
    func testTheKeyboardDoesntChangeTheLayout() {
        XCTAssertNil(RunPanes(screen: CGSize(width: 1032, height: 1290 - 400), bottomInset: 400), "upright")
        XCTAssertNotNil(RunPanes(screen: CGSize(width: 1194, height: 748 - 440), bottomInset: 440), "on its side")
        XCTAssertEqual(RunScreenLayout(screen: CGSize(width: 1032, height: 890)), .panes, "without the inset it would")
    }

    // MARK: - The two panes

    /// The boards: 722 pt of drill and 404 beside it at 1194, with 24 pt around and 20 between them. Between them
    /// it is 24 here, so the drill's content keeps the run screen's own padding.
    func testTheDrillTakesAboutSixtyPercent() throws {
        for each in onTheirSides {
            let panes = try panes(each.width, each.height)
            XCTAssertEqual(panes.drillWidth + panes.sideWidth + 72, each.width, accuracy: 0.001)
            let share = panes.drillWidth / each.width
            XCTAssertGreaterThan(share, 0.5, "\(each): half")
            XCTAssertLessThan(share, 2.0 / 3, "\(each): to two thirds")
        }
        XCTAssertEqual(try panes(1194, 834).drillWidth, 716, accuracy: 0.1)
        XCTAssertEqual(try panes(1194, 834).sideWidth, 406, accuracy: 0.1)
    }

    /// One iPad's drill: the shape's scale, the height left under a fretboard's card, the tempo and the bars.
    private struct Drill {
        let width: CGFloat, height: CGFloat
        let scale: CGFloat, lower: CGFloat, tempo: CGFloat, bars: CGFloat
    }

    func testTheDrillsSizesOnEachIPad() throws {
        let cases = [
            Drill(width: 1194, height: 834, scale: 1.371, lower: 263, tempo: 116.5, bars: 191),  // the boards: 116, 190
            Drill(width: 1210, height: 834, scale: 1.392, lower: 260, tempo: 118.3, bars: 188),  // the room sets it
            Drill(width: 1133, height: 744, scale: 1.290, lower: 187, tempo: 92.6, bars: 115),   // so on a mini
            Drill(width: 1376, height: 1032, scale: 1.707, lower: 405, tempo: 145.1, bars: 239.7)
        ]
        for each in cases {
            var panes = try panes(each.width, each.height)
            XCTAssertEqual(panes.shapeScale, each.scale, accuracy: 0.001, "\(each.width)")
            panes.above = boardCard(panes)
            XCTAssertEqual(panes.lowerHeight, each.lower, "\(each.width)")
            XCTAssertEqual(panes.readout.figure, each.tempo, accuracy: 0.1, "\(each.width)")
            // The chart's own words take about 72 pt of the height under the card.
            let bars = RunScreenLayout.panes.stairsHeight(screen: panes.size, room: each.lower - 72)
            XCTAssertEqual(bars, each.bars, accuracy: 0.05, "\(each.width)")
        }
    }

    /// The tempo with its words is never taller than the room under the card, so it can stand in the middle of it.
    func testTheTempoFitsUnderTheCard() throws {
        for each in onTheirSides {
            for chordCard in [false, true] {
                var panes = try panes(each.width, each.height, chordCard: chordCard)
                let chords = chordCard ? RunPanes.chordCard : 0
                panes.above = chordCard ? chords + 2 * RunPanes.cardPadding + RunPanes.boardHeight * panes.shapeScale
                                        : boardCard(panes)
                XCTAssertGreaterThan(panes.shapeScale, 1, "\(each): the board is no larger than a phone's")
                XCTAssertGreaterThanOrEqual(panes.readout.figure, RunReadoutSize.phoneFigure, "\(each)")
                XCTAssertLessThanOrEqual(panes.readout.height, panes.lowerHeight + 1, "\(each), chords \(chordCard)")
            }
        }
    }

    /// A drill with no board, and a loop, have the pane to themselves.
    func testWithNoCardTheTempoHasTheWholePane() throws {
        let panes = try panes(1194, 834)
        XCTAssertEqual(panes.lowerHeight, panes.shown - RunPanes.margin - RunPanes.contentBottom)
        XCTAssertEqual(panes.readout.figure, 116.5, accuracy: 0.1, "the width sets it, as under a board")
    }

    /// The card, what stands under it and the padding come to the height the pane shows, less under a point: the
    /// screen has nothing to scroll.
    func testTheDrillFillsItsPaneWithoutScrolling() throws {
        for each in onTheirSides {
            var panes = try panes(each.width, each.height)
            for card: CGFloat in [0, 180, 299.3, 312.7, 368.9] {
                panes.above = card
                let above = card > 0 ? card + RunPanes.spacing : 0
                let content = RunPanes.margin + above + panes.lowerHeight + RunPanes.contentBottom
                XCTAssertLessThanOrEqual(content, panes.shown, "\(each), a \(card) pt card")
                XCTAssertGreaterThan(content, panes.shown - 1, "\(each), a \(card) pt card")
            }
        }
    }

    /// A short window: the board gives way first, down to a phone's, and then the tempo.
    func testAShortWindowGivesTheHeightToTheTempo() throws {
        var short = try panes(1194, 700)
        XCTAssertLessThan(short.shapeScale, try panes(1194, 834).shapeScale)
        short.above = boardCard(short)
        XCTAssertEqual(short.readout.figure, RunReadoutSize.phoneFigure, accuracy: 1)
        var shorter = try panes(1194, 620)
        XCTAssertEqual(shorter.shapeScale, 1)
        shorter.above = boardCard(shorter)
        XCTAssertEqual(shorter.readout, RunReadoutSize(), "never under a phone's: the screen scrolls")
    }

    /// The band's chord card takes its room from the shape on a small iPad, and none on a large one.
    func testTheChordCardTakesItsRoomFromTheBoard() throws {
        XCTAssertLessThan(try panes(1133, 744, chordCard: true).shapeScale, try panes(1133, 744).shapeScale)
        XCTAssertEqual(try panes(1376, 1032, chordCard: true).shapeScale, try panes(1376, 1032).shapeScale)
    }

    /// The transport can take more, with the line that says a take is being recorded, and the drill gets less.
    func testTheMeasuredHeightIsWhatCounts() throws {
        var panes = try panes(1194, 834)
        panes.above = 317
        let before = panes.lowerHeight
        panes.shown -= 30
        XCTAssertEqual(panes.lowerHeight, before - 30)
    }

    func testAPausedChartInTheSidePaneIsInProportion() throws {
        XCTAssertEqual(try panes(1376, 1032).sideStairsHeight, 384 / RunScreenLayout.stairsAspect, accuracy: 0.01)
        XCTAssertEqual(try panes(1024, 768).sideStairsHeight, 96, "never under a phone's")
    }

    // MARK: - The board's frets

    /// Four frets across a card this wide are five gaps wide each. Six are about three, as a phone's four are.
    func testABoardShowsEnoughNeckToKeepItsFretsInProportion() throws {
        for each in onTheirSides {
            let shape = try panes(each.width, each.height).shape
            XCTAssertEqual(shape.fewestFrets(strings: 6, gutter: 24), 6, "\(each)")
            XCTAssertEqual(shape.fewestFrets(strings: 4, gutter: 24), 4, "\(each): a bass")
            XCTAssertEqual(shape.fewestFrets(strings: 5, gutter: 24), 5, "\(each): a five-string")
        }
    }

    func testAPhonesBoardShowsWhatTheShapeNeeds() {
        XCTAssertEqual(RunShapeSize().fewestFrets(strings: 6, gutter: 24), 0)
        XCTAssertEqual(RunShapeSize().scale, 1)
        XCTAssertFalse(RunShapeSize().isInPanes)
        XCTAssertEqual(RunShapeSize(scale: 1.4, width: 684).fewestFrets(strings: 0, gutter: 24), 0)
    }

    // MARK: - Strumming and chords

    /// A lane by itself is as wide as its card, so it grows with the width. Over chords, with the shape.
    func testALaneKeepsAPhonesProportions() throws {
        let shape = try panes(1194, 834).shape
        XCTAssertEqual(shape.laneScale(withChords: false), 684 / 326, accuracy: 0.01)
        XCTAssertEqual(shape.laneScale(withChords: true), shape.scale)
        XCTAssertEqual(RunShapeSize().laneScale(withChords: false), 1)
        XCTAssertEqual(RunShapeSize().laneScale(withChords: true), 1)
    }

    /// A row of chords is as tall as a fretboard would be, and with a lane it shares a card no taller than the pane
    /// has room for.
    func testChordsTakeABoardsHeight() throws {
        for each in onTheirSides {
            let shape = try panes(each.width, each.height).shape
            let alone = shape.chordsHeight(withLane: false)
            XCTAssertEqual(alone, RunPanes.boardHeight * shape.scale, accuracy: 0.01, "\(each)")
            let beside = shape.chordsHeight(withLane: true)
            XCTAssertLessThanOrEqual(beside, alone, "\(each)")
            let lane = RunShapeSize.phoneLane * shape.scale + RunShapeSize.laneSpacing
            let room = max(shape.height, RunShapeSize.leastChords + lane)
            XCTAssertLessThanOrEqual(beside + lane, room + 0.01, "\(each)")
        }
    }

    func testAChordIsNoWiderThanItsRowIsTall() throws {
        let shape = try panes(1194, 834).shape
        let row = shape.chordsHeight(withLane: false)
        let tallest = (row - RunShapeSize.chordName) * RunShapeSize.chordAspect
        XCTAssertEqual(shape.chordWidth(count: 2, rowHeight: row), tallest, accuracy: 0.01, "the height sets it")
        XCTAssertEqual(shape.chordWidth(count: 5, rowHeight: row), (684 - 4 * 14) / 5, accuracy: 0.5, "the width does")
        XCTAssertEqual(shape.chordWidth(count: 12, rowHeight: row), 78 * shape.scale, accuracy: 0.01, "they scroll")
        XCTAssertEqual(RunShapeSize().chordWidth(count: 4, rowHeight: 200), 78, "a phone's")
    }

    func testTheChordPlayingIsLargerThanTheNext() throws {
        let shape = try panes(1194, 834).shape
        let row = shape.chordsHeight(withLane: false)
        let widths = shape.playingChordWidths(rowHeight: row)
        XCTAssertEqual(widths.now, (row - RunShapeSize.chordName) * RunShapeSize.chordAspect, accuracy: 0.01)
        XCTAssertEqual(widths.next / widths.now, 120.0 / 190, accuracy: 0.001)
        let phone = RunShapeSize().playingChordWidths(rowHeight: nil)
        XCTAssertEqual(phone.now, 190)
        XCTAssertEqual(phone.next, 120)
    }

    // MARK: - The tempo

    /// The figure a phone draws is the metronome's (ADR 0371 D5), which these sizes start from.
    func testAPhonesTempoIsTheMetronomes() {
        XCTAssertEqual(RunReadoutSize.phoneFigure, TempoReadout.stopped.size)
        XCTAssertEqual(RunReadoutSize().words, 1)
    }

    func testTheWordsGrowSlowerThanTheFigure() {
        let size = RunReadoutSize(figure: 152)
        XCTAssertEqual(size.words, 1.75)
        XCTAssertEqual(RunReadoutSize.figure(fitting: size.height), 152, accuracy: 0.001)
    }
}
