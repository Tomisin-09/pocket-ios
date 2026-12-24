import XCTest
@testable import Pocket

/// Which of the player's songs a sent one could be (ADR 0395 D2): by what it's called and how long it is, since an
/// import mints its own id.
@MainActor
final class SongMatchTests: XCTestCase {

    private func sent(_ title: String, by artist: String = "", lasting duration: TimeInterval = 81,
                      id: String = "theirs") -> SongRecord {
        SongRecord.sent(title, by: artist, lasting: duration, id: id)
    }

    private func mine(_ title: String, by artist: String = "", lasting duration: TimeInterval = 81,
                      id: String = "mine", hasAudio: Bool = true) -> SongMatch.Candidate {
        SongMatch.Candidate(sourceID: id, title: title, artist: artist, duration: duration, hasAudio: hasAudio)
    }

    func testARenamedStarterTrackStillMatches() {
        let found = SongMatch.matches(for: sent("Binta", by: "Jack Trader", id: "starter"),
                                      in: [mine("My jam", by: "Me", lasting: 200, id: "starter")])
        XCTAssertEqual(found, [.init(sourceID: "starter", isSure: true)])
    }

    func testTheSameTitleAndArtistMatchAtAnyLength() {
        let found = SongMatch.matches(for: sent("Binta", by: "Jack Trader"),
                                      in: [mine("Binta", by: "Jack Trader", lasting: 240)])
        XCTAssertEqual(found, [.init(sourceID: "mine", isSure: true)])
    }

    func testADifferentArtistIsNotAMatch() {
        XCTAssertEqual(SongMatch.matches(for: sent("Hallelujah", by: "Leonard Cohen"),
                                         in: [mine("Hallelujah", by: "Jeff Buckley")]), [])
    }

    func testCaseAccentsAndQuotesDontMatter() {
        let found = SongMatch.matches(for: sent("Don’t Stop  Déjà", by: "Beyoncé"),
                                      in: [mine("don't stop deja", by: "BEYONCE", lasting: 240)])
        XCTAssertEqual(found.map(\.isSure), [true])
    }

    /// An import is titled by its file's name.
    func testAFileNameTitleMatchesWhenTheLengthsAgree() {
        for title in ["Jack Trader - Slow Bend", "01 Slow Bend (Remastered 2011)", "Slow Bend - Jack Trader",
                      "slow_bend"] {
            let found = SongMatch.matches(for: sent("Slow Bend", by: "Jack Trader"), in: [mine(title, lasting: 81.8)])
            XCTAssertEqual(found.map(\.isSure), [true], title)
        }
    }

    func testAFileNameTitleIsNotAMatchWhenTheyDont() {
        XCTAssertEqual(SongMatch.matches(for: sent("Slow Bend", by: "Jack Trader"),
                                         in: [mine("Jack Trader - Slow Bend", lasting: 90)]), [])
    }

    func testAnUntitledSongNeverMatches() {
        XCTAssertEqual(SongMatch.matches(for: sent(" "), in: [mine("")]), [])
    }

    func testACommonTitleWithNoArtistIsNotSure() {
        let found = SongMatch.matches(for: sent("Blues in A", by: "Ade"), in: [mine("Blues in A", lasting: 200)])
        XCTAssertEqual(found.map(\.isSure), [false], "another length and nobody's name on one of them")
        XCTAssertEqual(SongMatch.matches(for: sent("Blues in A", by: "Ade"), in: [mine("Blues in A")]).map(\.isSure),
                       [true], "the same length settles it")
    }

    func testASongWithAudioComesFirst() {
        let found = SongMatch.matches(for: sent("Binta"), in: [mine("Binta", id: "a-silent", hasAudio: false),
                                                               mine("Binta", id: "b-heard")])
        XCTAssertEqual(found.map(\.sourceID), ["b-heard", "a-silent"])
    }

    func testAtMostThreeAreOffered() {
        let library = (1...5).map { mine("Binta", lasting: 81 + Double($0), id: "copy \($0)") }
        XCTAssertEqual(SongMatch.matches(for: sent("Binta"), in: library.reversed()).map(\.sourceID),
                       ["copy 1", "copy 2", "copy 3"], "the nearest in length first")
    }

    func testLiningUpIsForMoreThanASecond() {
        XCTAssertFalse(SongMatch.needsLineUp(theirs: 81, mine: 82))
        XCTAssertTrue(SongMatch.needsLineUp(theirs: 81, mine: 82.1))
        XCTAssertTrue(SongMatch.needsLineUp(theirs: 84, mine: 81))
        XCTAssertFalse(SongMatch.needsLineUp(theirs: 0, mine: 81), "a length nobody knows isn't a difference")
        XCTAssertFalse(SongMatch.needsLineUp(theirs: 81, mine: 0))
    }
}
