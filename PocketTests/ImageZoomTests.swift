import CoreGraphics
import XCTest
@testable import Pocket

/// The double tap's arithmetic for a reference picture (ADR 0331 D2).
final class ImageZoomTests: XCTestCase {
    private let view = CGSize(width: 400, height: 800)

    func testATapInTheMiddleZoomsAboutTheMiddle() {
        let rect = ImageZoom.rect(centredOn: CGPoint(x: 200, y: 400), scale: 2, in: view)
        XCTAssertEqual(rect, CGRect(x: 100, y: 200, width: 200, height: 400))
    }

    /// Near a corner the rect is pushed back inside, so the zoom never shows past the picture.
    func testATapNearACornerStaysInsideThePicture() {
        let topLeft = ImageZoom.rect(centredOn: CGPoint(x: 5, y: 5), scale: 2.5, in: view)
        XCTAssertEqual(topLeft.origin, .zero)

        let bottomRight = ImageZoom.rect(centredOn: CGPoint(x: 399, y: 799), scale: 2.5, in: view)
        XCTAssertEqual(bottomRight.maxX, view.width, accuracy: 0.001)
        XCTAssertEqual(bottomRight.maxY, view.height, accuracy: 0.001)
    }

    /// The rect's size is the view divided by the scale; a scale below 1 is treated as 1, the whole
    /// picture, rather than a rect bigger than the picture.
    func testTheRectIsTheViewOverTheScale() {
        XCTAssertEqual(ImageZoom.rect(centredOn: CGPoint(x: 200, y: 400), scale: 4, in: view).size,
                       CGSize(width: 100, height: 200))
        XCTAssertEqual(ImageZoom.rect(centredOn: CGPoint(x: 10, y: 10), scale: 0.5, in: view),
                       CGRect(origin: .zero, size: view))
    }

    /// At rest a double tap goes in; zoomed by any amount it comes back out.
    func testADoubleTapGoesInFromRestAndOutFromAnywhereElse() {
        XCTAssertTrue(ImageZoom.doubleTapZoomsIn(currentScale: 1, minimumScale: 1))
        XCTAssertFalse(ImageZoom.doubleTapZoomsIn(currentScale: 1.2, minimumScale: 1))
        XCTAssertFalse(ImageZoom.doubleTapZoomsIn(currentScale: ImageZoom.doubleTapScale, minimumScale: 1))
    }

    /// The double tap must land inside what a pinch can reach.
    func testTheDoubleTapScaleIsWithinThePinchLimit() {
        XCTAssertGreaterThan(ImageZoom.doubleTapScale, 1)
        XCTAssertLessThanOrEqual(ImageZoom.doubleTapScale, ImageZoom.maximumScale)
    }
}
