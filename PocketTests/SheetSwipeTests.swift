import SwiftUI
import UIKit
import XCTest
@testable import Pocket

/// **A sheet won't swipe away while something in it would be lost** (ADR 0343 D3, ADR 0400 D1): on the sheet itself, or on
/// a page open inside it. Read off the sheet UIKit put up, since the fault was in what SwiftUI makes of two views that
/// both say whether it can be swiped away: it took the sheet's *yes* over its page's *no*.
@MainActor
final class SheetSwipeTests: XCTestCase {

    func testAPageInASheetHoldsItsSwipe() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let work = Work(), root = RootNavigation()
        let window = UIWindow(windowScene: scene)
        let host = UIHostingController(rootView: UnderIt(work: work).environment(root))
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        work.isUp = true
        try await settle { host.presentedViewController != nil }
        let sheet = try XCTUnwrap(host.presentedViewController, "the sheet never came up")

        try await settle { self.swipesAway(sheet) }
        XCTAssertTrue(swipesAway(sheet), "nothing in it to lose, and it won't go")
        work.onSheet = true
        try await settle { !self.swipesAway(sheet) }
        XCTAssertFalse(swipesAway(sheet), "it goes with what's on the sheet")
        work.onSheet = false
        try await settle { self.swipesAway(sheet) }
        XCTAssertTrue(swipesAway(sheet))

        work.path = [1]
        try await settle { root.isBusy(with: work.page) }
        XCTAssertTrue(swipesAway(sheet), "a page with nothing on it to lose holds it")
        work.onPage = true
        try await settle { !self.swipesAway(sheet) }
        XCTAssertFalse(swipesAway(sheet), "it goes with what's on the page")
        work.path = []
        try await settle { self.swipesAway(sheet) }
        XCTAssertTrue(swipesAway(sheet), "the page has gone, and still holds it")
    }

    /// Both of UIKit's ways to hold a sheet, so this doesn't depend on which one SwiftUI uses.
    private func swipesAway(_ sheet: UIViewController) -> Bool {
        guard !sheet.isModalInPresentation, let controller = sheet.presentationController else { return false }
        return controller.delegate?.presentationControllerShouldDismiss?(controller) ?? true
    }

    @MainActor @Observable fileprivate final class Work {
        let page = UUID()
        var isUp = false
        var path: [Int] = []
        var onSheet = false
        var onPage = false
    }

    private struct UnderIt: View {
        @Bindable var work: Work
        var body: some View {
            Text("Under it").sheet(isPresented: $work.isUp) {
                NavigationStack(path: $work.path) {
                    Text("Sheet").navigationDestination(for: Int.self) { _ in
                        Text("Page")
                            .leaveWarningBack(unsaved: work.onPage, losing: "page") {}
                            .asksBeforeLeaving(nil, in: work.page)      // says that it's up
                    }
                }
                .sheetHoldsWork(work.onSheet, losing: "sheet")
            }
        }
    }
}

@MainActor
private func settle(_ done: () -> Bool) async throws {
    for _ in 0..<60 where !done() { try await Task.sleep(for: .milliseconds(50)) }
}
