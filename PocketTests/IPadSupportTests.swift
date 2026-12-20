import UIKit
import XCTest
@testable import Pocket

/// **What the iPad build declares, read from the app that is running** (ADR 0382 D1, D5).
///
/// Hosted tests run inside the app, so `Bundle.main` is its built Info.plist and `UIApplication.shared`
/// is the app. On the iPhone simulator these check the declarations; on an iPad simulator, the
/// device that reads them.
@MainActor
final class IPadSupportTests: XCTestCase {

    /// The raw built file, with both lists in it. Read as a file rather than through `infoDictionary`,
    /// which may resolve a `~ipad` key into the plain one on an iPad.
    private func builtInfoPlist() throws -> [String: Any] {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "Info", withExtension: "plist"))
        let data = try Data(contentsOf: url)
        return try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
    }

    private let allFour: Set<String> = [
        "UIInterfaceOrientationPortrait", "UIInterfaceOrientationPortraitUpsideDown",
        "UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"
    ]

    /// D5, and App Store validation 90474: an iPad window can be turned every way.
    func testTheIPadListsAllFourOrientations() throws {
        let list = try XCTUnwrap(builtInfoPlist()["UISupportedInterfaceOrientations~ipad"] as? [String])
        XCTAssertEqual(Set(list), allFour)
    }

    /// The iPhone's list is the one ADR 0042 wrote: never upside down.
    func testTheIPhoneListIsUnchanged() throws {
        let list = try XCTUnwrap(builtInfoPlist()["UISupportedInterfaceOrientations"] as? [String])
        XCTAssertEqual(Set(list), ["UIInterfaceOrientationPortrait",
                                   "UIInterfaceOrientationLandscapeLeft",
                                   "UIInterfaceOrientationLandscapeRight"])
    }

    /// D1: one Red Moon window at a time. Read from the running app, which is what iPadOS asks.
    func testOnlyOneWindowAtATime() {
        XCTAssertFalse(UIApplication.shared.supportsMultipleScenes)
    }

    /// D5, on the device the tests run on: an iPad's app holds every orientation from launch; an
    /// iPhone's holds portrait until a screen claims landscape (the lease's own tests count claims).
    func testTheRunningAppHoldsItsDevicesMask() {
        if OrientationLease.onPad {
            XCTAssertEqual(AppDelegate.orientationMask, .all)
        } else {
            XCTAssertEqual(AppDelegate.orientationMask,
                           OrientationLease.mask(holders: OrientationLease.holderCount))
        }
    }
}
