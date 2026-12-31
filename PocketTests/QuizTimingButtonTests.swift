import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// The stopwatch is there to see, on, off and greyed out (ADR 0435 D1). Its lit wash once lay over it, and the button was blank
/// while it was on. And the line over Start says what there is to beat as it stands.
@MainActor
final class QuizTimingButtonTests: XCTestCase {
    func testItsStopwatchShowsWhateverItSays() throws {
        for (isOn, isOffered) in [(false, true), (true, true), (true, false)] {
            let button = QuizTimingButton(isOn: isOn, isOffered: isOffered, turn: {})
            XCTAssertGreaterThan(try colours(inTheMiddleOf: button), 2,
                                 "nothing to see: on \(isOn), offered \(isOffered)")
        }
        XCTAssertEqual(try colours(inTheMiddleOf: PocketColor.toolkitCircleWash), 1, "one colour is one colour")
    }

    /// The line has the times itself, so one set while its screen is up shows there, with nothing else on it drawn again.
    func testTheLineOverStartHasATimeAsSoonAsItsSet() async throws {
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: .init(isStoredInMemoryOnly: true))
        let round = try XCTUnwrap(QuizTimedRound(quizzes: [.nameTheNote], settings: QuizSettings(), length: 10,
                                                 instrument: .guitar))
        let line = QuizToBeatLine(round: round).modelContainer(container)
        let window = try window(showing: line)
        defer { window.isHidden = true }
        let unset = picture(of: window)
        XCTAssertEqual(picture(of: window), unset, "it can't be told from itself")

        XCTAssertNil(QuizTimeKeeper.keep(72, for: round, at: .now, in: container.mainContext))
        try container.mainContext.save()
        for _ in 0..<60 where picture(of: window) == unset { try await Task.sleep(for: .milliseconds(50)) }
        XCTAssertNotEqual(picture(of: window), unset, "it still says there's no time to beat")
        let opened = try self.window(showing: line)
        defer { opened.isHidden = true }
        XCTAssertEqual(picture(of: window), picture(of: opened), "it isn't what a screen opened now would say")
    }

    private func window(showing view: some View) throws -> UIWindow {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        return window
    }

    private func picture(of window: UIWindow) -> Data? {
        UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }.pngData()
    }

    /// How many colours there are in the middle of a button's 44 points, where its picture is.
    private func colours(inTheMiddleOf view: some View) throws -> Int {
        let renderer = ImageRenderer(content: view.frame(width: 44, height: 44))
        renderer.scale = 2
        let image = try XCTUnwrap(renderer.cgImage?.cropping(to: CGRect(x: 24, y: 24, width: 40, height: 40)))
        var bytes = [UInt32](repeating: 0, count: 40 * 40)
        let drawn: Void? = bytes.withUnsafeMutableBytes { buffer in
            CGContext(data: buffer.baseAddress, width: 40, height: 40, bitsPerComponent: 8, bytesPerRow: 160,
                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
                .map { $0.draw(image, in: CGRect(x: 0, y: 0, width: 40, height: 40)) }
        }
        XCTAssertNotNil(drawn)
        return Set(bytes).count
    }
}
