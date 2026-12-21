import XCTest
@testable import Pocket

/// **The window's size picks the layout, and the iPhone gets the answers it always got** (ADR 0382 D2).
///
/// `WindowLayout` replaced `verticalSizeClass == .compact` as the practice screen's landscape switch,
/// because an iPad never reports a compact vertical size class. So the first thing pinned here is
/// that nothing moved on the phone. Every iPhone size iOS 17 runs on is `.phone` in portrait and
/// `.short` in landscape, the split the size class made.
///
/// Then the iPad sizes ADR 0382 names, full screen and in narrower windows, and the edges of each band.
/// Sizes are in points, as a window measures them: the whole window, safe areas included.
final class WindowLayoutTests: XCTestCase {

    /// iOS 17's iPhones, portrait, in points: SE (2nd, 3rd), XS and the minis, 12 to 14, 15 and 16,
    /// 16 Pro and 17 Pro, XR and 11, the Plus and Pro Max sizes, and 17 Pro Max.
    private let iPhones: [(width: CGFloat, height: CGFloat)] = [
        (375, 667), (375, 812), (390, 844), (393, 852), (402, 874),
        (414, 896), (428, 926), (430, 932), (440, 956)
    ]

    func testAnIPhoneInPortraitIsPhone() {
        for phone in iPhones {
            XCTAssertEqual(WindowLayout(width: phone.width, height: phone.height), .phone,
                           "\(phone.width) × \(phone.height)")
        }
    }

    /// The practice screen's side rail (ADR 0042). A Pro Max in landscape is 956 pt wide, wider than
    /// an 11-inch iPad in portrait, and it is still short: height is checked first.
    func testAnIPhoneInLandscapeIsShort() {
        for phone in iPhones {
            XCTAssertEqual(WindowLayout(width: phone.height, height: phone.width), .short,
                           "\(phone.height) × \(phone.width)")
        }
    }

    /// Full-screen iPads in portrait: the minis (744 and the 8.5-inch's 756) and the 11-inch (834)
    /// get one wide column; the 13-inch (1024, 1032) is past the sidebar's edge.
    func testIPadsInPortrait() {
        XCTAssertEqual(WindowLayout(width: 744, height: 1133), .wideColumn)
        XCTAssertEqual(WindowLayout(width: 756, height: 1158), .wideColumn)
        XCTAssertEqual(WindowLayout(width: 834, height: 1194), .wideColumn)
        XCTAssertEqual(WindowLayout(width: 834, height: 1210), .wideColumn)
        XCTAssertEqual(WindowLayout(width: 1024, height: 1366), .sidebar)
        XCTAssertEqual(WindowLayout(width: 1032, height: 1376), .sidebar)
    }

    func testIPadsInLandscapeGetTheSidebar() {
        XCTAssertEqual(WindowLayout(width: 1133, height: 744), .sidebar)
        XCTAssertEqual(WindowLayout(width: 1194, height: 834), .sidebar)
        XCTAssertEqual(WindowLayout(width: 1210, height: 834), .sidebar)
        XCTAssertEqual(WindowLayout(width: 1376, height: 1032), .sidebar)
    }

    /// The point of measuring the window: a narrow iPad window is a phone, whatever device it is on.
    func testANarrowIPadWindowIsAPhone() {
        XCTAssertEqual(WindowLayout(width: 375, height: 1100), .phone, "Slide Over")
        XCTAssertEqual(WindowLayout(width: 592, height: 834), .phone, "half of an 11-inch in landscape")
        XCTAssertEqual(WindowLayout(width: 790, height: 834), .wideColumn, "two thirds of it")
        XCTAssertEqual(WindowLayout(width: 1194, height: 480), .short, "a wide, short window")
    }

    func testTheEdgesOfEachBand() {
        XCTAssertEqual(WindowLayout(width: 699.5, height: 800), .phone)
        XCTAssertEqual(WindowLayout(width: 700, height: 800), .wideColumn)
        XCTAssertEqual(WindowLayout(width: 999.5, height: 800), .wideColumn)
        XCTAssertEqual(WindowLayout(width: 1000, height: 800), .sidebar)
        XCTAssertEqual(WindowLayout(width: 1194, height: 499.5), .short)
        XCTAssertEqual(WindowLayout(width: 1194, height: 500), .sidebar)
    }

    /// One owner for 700: the wide column starts where ADR 0105's readable column is full.
    func testTheWideColumnStartsAtTheReadableWidth() {
        XCTAssertEqual(WindowLayout.wideColumnFromWidth, PocketLayout.readableContentWidth)
    }
}
