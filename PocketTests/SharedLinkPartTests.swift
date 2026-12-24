import UIKit
import XCTest
@testable import Pocket

/// What each app is handed when a link is sent (ADR 0392 D5): never the words without the address.
@MainActor
final class SharedLinkPartTests: XCTestCase {

    private func message() throws -> PracticeLinkMessage {
        let payload = SharedPracticeBuilder.exercise(ReceivedRoutineFixture.exercise(), appVersion: "1.7 (16)")
        return try XCTUnwrap(PracticeLinkMessage(payload))
    }

    private func handed(_ message: PracticeLinkMessage, to app: UIActivity.ActivityType?) -> [String] {
        [SharedLinkPart.Part.words, .address].compactMap { part in
            let item = SharedLinkPart.item(part, of: message, for: app)
            return (item as? String) ?? (item as? URL)?.absoluteString
        }
    }

    func testMessagesAndMailTakeTheWordsAndTheAddress() throws {
        let message = try message()
        for app in [UIActivity.ActivityType.message, .mail] {
            XCTAssertEqual(handed(message, to: app), [message.words, message.url.absoluteString], app.rawValue)
        }
    }

    /// Words dropped on another iPhone open as a note, and pasted into a browser open nothing.
    func testAirDropAndCopyTakeTheAddressAlone() throws {
        let message = try message()
        for app in [UIActivity.ActivityType.airDrop, .copyToPasteboard, .addToReadingList] {
            XCTAssertEqual(handed(message, to: app), [message.url.absoluteString], app.rawValue)
        }
    }

    /// An app that keeps one item of two may keep the words and lose the link, so it's given one.
    func testAnAppNobodyHasHeardOfTakesOnePieceOfTextWithTheAddressInIt() throws {
        let message = try message()
        XCTAssertEqual(handed(message, to: UIActivity.ActivityType("com.example.chat")), [message.text])
        XCTAssertEqual(handed(message, to: nil), [message.text])
    }

    /// Only one half names the sheet: with two, iOS 26 titles it *2 Links*.
    func testTheSubjectAndTheSheetsTitleAreItsName() throws {
        let message = try message()
        let words = SharedLinkPart(.words, of: message), address = SharedLinkPart(.address, of: message)
        let sheet = UIActivityViewController(activityItems: [], applicationActivities: nil)
        XCTAssertEqual(words.activityViewController(sheet, subjectForActivityType: .mail), "Spider Walk")
        XCTAssertEqual(address.activityViewControllerLinkMetadata(sheet)?.title, "Spider Walk")
        XCTAssertNil(words.activityViewControllerLinkMetadata(sheet))
    }
}
