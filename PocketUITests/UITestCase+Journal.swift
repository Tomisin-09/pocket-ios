import XCTest

/// Getting to the Journal and through its ＋ menu, shared by `JournalNewMenuUITests` and
/// `SaveFailedUITests`, and picking something with a tap that's tried again, shared by anyone.
extension UITestCase {
    /// Tap a menu item until `revealed` appears — re-tapping **only while the item is still on
    /// screen**, i.e. while the menu is still open and nothing ran. Once the item has gone, the menu
    /// closed on a tap that landed, and a second tap would be aimed at whatever is underneath.
    @MainActor
    func tapItem(_ item: XCUIElement, revealing revealed: XCUIElement, attempts: Int = 3) -> Bool {
        for attempt in 1...attempts {
            item.tap()
            let patience: TimeInterval = attempt == attempts ? Self.uiTimeout : 3
            if revealed.waitForExistence(timeout: patience) { return true }
            guard item.exists else { return false }
        }
        return false
    }

    /// Tap something a tap picks, a segment or a chip, until it says it's picked, as `turnOn` does a switch. Now and
    /// then one tap does nothing: the simulator drops it, or the app gets to it after the finger has lifted.
    @MainActor
    func pick(_ choice: XCUIElement) -> Bool {
        for _ in 0..<3 where !choice.isSelected {
            choice.tap()
            let picked = expectation(for: NSPredicate(format: "isSelected == true"), evaluatedWith: choice)
            _ = XCTWaiter().wait(for: [picked], timeout: 3)
        }
        return choice.isSelected
    }

    /// Home → Journal.
    @MainActor
    func openJournal(in app: XCUIApplication) throws {
        let journalCard = app.buttons["Journal, your notes and practice takes"]
        XCTAssertTrue(journalCard.waitForExistence(timeout: Self.uiTimeout), "Journal card missing")
        XCTAssertTrue(scrollIntoView(journalCard, in: app), "Journal card not reachable by scrolling")
        journalCard.tap()
    }
}
