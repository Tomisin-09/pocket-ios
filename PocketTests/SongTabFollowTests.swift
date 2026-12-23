import XCTest
@testable import Pocket

/// The song's tab beside an iPad's player (ADR 0386): which line is marked, when the tab moves, and where a tap
/// on a line sends the song. Pure arithmetic over a tab's lines (AGENTS.md).
final class SongTabFollowTests: XCTestCase {

    // MARK: - Fixtures

    private func row(_ start: TimeInterval, _ end: TimeInterval) -> SongTab.Row {
        SongTab.Row(start: start, end: end, widthFraction: 1, ticks: [], lines: [], pieces: [])
    }

    private func section(_ heading: SongMap.SectionHeading, _ rows: [SongTab.Row],
                         as sameAs: SongMap.SectionRef? = nil) -> SongTab.Section {
        SongTab.Section(heading: heading, start: rows[0].start, end: rows[rows.count - 1].end, bars: nil,
                        rows: rows, sameAs: sameAs)
    }

    /// 40 s: an opening of two lines, a verse of two, and a second verse with nothing of its own to write out.
    private func song() -> SongTabFollow {
        let verse = UUID()
        return SongTabFollow(SongTab(scale: .seconds, sections: [
            section(.start, [row(0, 8), row(8, 16)]),
            section(.marker(uid: verse, label: "Verse 1"), [row(16, 24), row(24, 32)]),
            section(.marker(uid: UUID(), label: "Verse 2"), [row(32, 40)],
                    as: SongMap.SectionRef(uid: verse, label: "Verse 1", start: 16))
        ]))
    }

    private func playing(_ time: TimeInterval, loop: Range<TimeInterval>? = nil) -> SongTab.Place? {
        song().now(at: time, loop: loop)?.playing
    }

    // MARK: - The lines

    func testASectionWithNothingToWriteOutIsItsName() {
        XCTAssertEqual(song().lines.map(\.place),
                       [.row(0), .row(8), .row(16), .row(24), .heading(32)])
        XCTAssertEqual(song().lines.map(\.end), [8, 16, 24, 32, 40])
    }

    /// Moving to a section's first line brings its name with it.
    func testTheFirstLineOfASectionComesWithItsName() {
        XCTAssertEqual(song().lines.map(\.top),
                       [.heading(0), .row(8), .heading(16), .row(24), .heading(32)])
        let unnamed = SongTabFollow(SongTab(scale: .seconds, sections: [section(.none, [row(0, 8), row(8, 16)])]))
        XCTAssertEqual(unnamed.lines.map(\.top), [.row(0), .row(8)], "a song with no sections has no name to show")
    }

    // MARK: - What's playing

    func testTheLineUnderThePlayheadAndTheOneAfter() {
        let now = song().now(at: 10)
        XCTAssertEqual(now?.playing, .row(8))
        XCTAssertEqual(now?.next, .row(16))
        XCTAssertEqual(now?.top, .row(8))
        XCTAssertEqual(playing(0), .row(0))
        XCTAssertEqual(playing(39.9), .heading(32), "a section that's only its name plays too")
        XCTAssertNil(song().now(at: 39.9)?.next, "nothing plays after the last")
    }

    /// Seeking to a line's start reads back up to a frame short of it.
    func testAPlayheadAHairShortOfALineIsOnIt() {
        XCTAssertEqual(playing(7.9999), .row(8))
        XCTAssertEqual(playing(7.95), .row(0))
    }

    func testASongWithNoLinesHasNothingPlaying() {
        XCTAssertNil(SongTabFollow(SongTab(scale: .seconds, sections: [])).now(at: 3))
    }

    // MARK: - In a loop

    /// A full bar broken in four can be lines of a third of a second (ADR 0386 D5). Each is still the loop's own.
    func testLinesShorterThanASliverAreStillTheLoopsOwn() {
        let quick = SongTabFollow(SongTab(scale: .seconds, sections: [
            section(.none, (0..<8).map { row(Double($0) * 0.3, Double($0 + 1) * 0.3) })]))
        XCTAssertEqual(quick.lines(in: 0.6..<1.8), 2..<6)
        XCTAssertEqual(quick.lines(in: 0.5..<1.8), 2..<6, "a third of the line before isn't enough")
        XCTAssertEqual(quick.now(at: 1.6, loop: 0.6..<1.8)?.playing, .row(1.5))
    }

    /// The line after a loop's last isn't next: the loop goes back up.
    func testTheLastLineOfALoopHasNoneAfterIt() {
        let loop: Range<TimeInterval> = 8..<24
        XCTAssertEqual(song().now(at: 9, loop: loop)?.next, .row(16))
        XCTAssertEqual(playing(17, loop: loop), .row(16))
        XCTAssertNil(song().now(at: 17, loop: loop)?.next)
    }

    /// A loop drawn a little early would otherwise mark the line before for a moment on every pass.
    func testALoopDrawnALittleEarlyOrLateKeepsToItsOwnLines() {
        let early: Range<TimeInterval> = 7.7..<16.2
        XCTAssertEqual(song().lines(in: early), 1..<2)
        XCTAssertEqual(playing(7.75, loop: early), .row(8))
        XCTAssertEqual(playing(16.1, loop: early), .row(8))
        XCTAssertNil(song().now(at: 12, loop: early)?.next)
        XCTAssertEqual(song().lines(in: 7..<17), 0..<3, "a second of a line is played, not a slip")
    }

    /// A loop shorter than that is still somewhere: on the line it's mostly in.
    func testAVeryShortLoopIsOnTheLineItsMostlyIn() {
        XCTAssertEqual(song().lines(in: 7.8..<8.3), 1..<2)
        XCTAssertEqual(playing(7.85, loop: 7.8..<8.3), .row(8))
        XCTAssertEqual(song().lines(in: 50..<51), 0..<0, "past the last line")
        XCTAssertEqual(playing(50.5, loop: 50..<51), .heading(32), "and there the song's own last line is marked")
    }

    /// Stopped, a tap on the waveform can put the playhead anywhere, whatever loop is armed.
    func testAPlayheadPutOutsideTheLoopIsReadWhereItIs() {
        let now = song().now(at: 3, loop: 16..<32)
        XCTAssertEqual(now?.playing, .row(0))
        XCTAssertEqual(now?.next, .row(8))
    }

    // MARK: - Moving

    func testTheTabMovesOnlyWhenALineItNeedsIsntAllOnShow() throws {
        let now = try XCTUnwrap(song().now(at: 10))
        XCTAssertFalse(SongTabFollow.moves(for: now, showing: [.row(8), .row(16)]))
        XCTAssertTrue(SongTabFollow.moves(for: now, showing: [.row(0), .row(8)]), "the one coming next is cut off")
        XCTAssertTrue(SongTabFollow.moves(for: now, showing: [.row(16), .row(24)]), "the one playing is")
        XCTAssertTrue(SongTabFollow.moves(for: now, showing: []))
    }

    /// Pass after pass, a loop whose lines fit is read where it stands.
    func testALoopWhoseLinesFitNeverMovesTheTab() {
        let showing: Set<SongTab.Place> = [.row(8), .row(16)]
        for time in stride(from: 8.0, to: 24, by: 0.5) {
            let now = song().now(at: time, loop: 8..<24)
            XCTAssertFalse(now.map { SongTabFollow.moves(for: $0, showing: showing) } ?? true, "at \(time)")
        }
    }

    // MARK: - A tap

    func testATapGoesToTheLinesStart() {
        XCTAssertEqual(song().jump(to: .row(24), loop: nil, canLeave: false), .seek(24))
        XCTAssertEqual(song().jump(to: .heading(32), loop: nil, canLeave: true), .seek(32))
        XCTAssertNil(song().jump(to: .row(25), loop: nil, canLeave: true), "no such line")
    }

    /// Inside the loop's own lines the loop stays, from where it begins if the line starts before it.
    func testATapInsideTheLoopStaysInIt() {
        XCTAssertEqual(song().jump(to: .row(16), loop: 10..<30, canLeave: true), .seek(16))
        XCTAssertEqual(song().jump(to: .row(8), loop: 10..<30, canLeave: true), .seek(10))
    }

    /// Anywhere else it lets a saved loop go. One that isn't saved is kept: letting it go would lose it.
    func testATapOutsideTheLoopLeavesItOnlyWhenItsSaved() {
        XCTAssertEqual(song().jump(to: .row(0), loop: 10..<30, canLeave: true), .leaveLoop(0))
        XCTAssertEqual(song().jump(to: .row(0), loop: 10..<30, canLeave: false), .seek(0))
        XCTAssertEqual(song().jump(to: .row(0), loop: 7.8..<16, canLeave: true), .leaveLoop(0),
                       "a sliver of a line isn't the loop's")
    }
}
