import XCTest
@testable import Pocket

/// **Link | File** on the send screens (ADR 0392 D4, D5): what's lit, and the line under it.
final class SendWayTests: XCTestCase {

    func testTooLongForALinkGoesAsAFileWhateverWasTapped() {
        for chosen in SendWay.allCases {
            XCTAssertEqual(SendWay.used(chosen: chosen, fitsInALink: false), .file)
            XCTAssertEqual(SendWay.used(chosen: chosen, fitsInALink: true), chosen)
        }
    }

    func testTheLineSaysWhatTheChosenOneIs() {
        XCTAssertEqual(SendWay.note(.routine, chosen: .link, fitsInALink: true),
                       "The routine is packed inside the link itself. Nothing is uploaded, and Red Moon keeps no copy.")
        XCTAssertEqual(SendWay.note(.routine, chosen: .file, fitsInALink: true),
                       "A Red Moon file, for AirDrop, Mail and Files. Use it for a routine too big for a link.")
        XCTAssertEqual(SendWay.note(.song, chosen: .link, fitsInALink: true),
                       "The loops and markers are packed inside the link itself. Nothing is uploaded, and Red Moon "
                       + "keeps no copy.")
    }

    func testTooLongSaysSoAndSaysWhenTheSongsAreWhy() {
        XCTAssertEqual(SendWay.note(.routine, chosen: .link, fitsInALink: false),
                       "This routine is too big for a link, so it goes as a file.")
        XCTAssertEqual(SendWay.note(.routine, chosen: .link, fitsInALink: false, fitsWithoutSongs: true),
                       "This routine is too big for a link, so it goes as a file. Without its songs it would fit.")
        XCTAssertEqual(SendWay.note(.song, chosen: .link, fitsInALink: false),
                       "This song’s loops are too big for a link, so they go as a file.")
    }
}
