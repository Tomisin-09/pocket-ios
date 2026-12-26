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

    /// The App Store's build is for the iPad from 1.7, and so is what's inside it (ADR 0413 D1). An extension left at the
    /// iPhone's isn't there on an iPad at all: no Red Moon in the share sheet, or no widgets.
    func testTheAppAndItsExtensionsAreForBoth() throws {
        XCTAssertEqual(try builtInfoPlist()["UIDeviceFamily"] as? [Int], [1, 2], "the app")
        let plugIns = try XCTUnwrap(Bundle.main.builtInPlugInsURL)
        let extensions = try FileManager.default.contentsOfDirectory(at: plugIns, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "appex" }
        XCTAssertEqual(Set(extensions.map(\.lastPathComponent)), ["PocketShare.appex", "PocketWidgets.appex"])
        for url in extensions {
            let data = try Data(contentsOf: url.appendingPathComponent("Info.plist"))
            let plist = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
            XCTAssertEqual(plist?["UIDeviceFamily"] as? [Int], [1, 2], url.lastPathComponent)
        }
    }

    /// An iPad reads an icon list of its own, which the build writes only for an app that's for the iPad. A moon left out
    /// of it can still be picked there, and the Home Screen's icon doesn't change.
    func testEveryMoonsIconIsOfferedOnBoth() throws {
        let plist = try builtInfoPlist(), moons = Set(MoonTheme.allCases.compactMap(\.alternateIconName))
        for key in ["CFBundleIcons", "CFBundleIcons~ipad"] {
            let icons = try XCTUnwrap(plist[key] as? [String: Any], key)
            let alternates = try XCTUnwrap(icons["CFBundleAlternateIcons"] as? [String: Any], key)
            XCTAssertEqual(Set(alternates.keys), moons, key)
        }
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

    /// D1 as declared: the key itself, read from the built file, so a flip fails on any simulator.
    /// This is the check the required job's iPhone runs.
    func testTheBuildDeclaresOneWindow() throws {
        let manifest = try XCTUnwrap(builtInfoPlist()["UIApplicationSceneManifest"] as? [String: Any])
        XCTAssertEqual(manifest["UIApplicationSupportsMultipleScenes"] as? Bool, false)
    }

    /// D1 as iPadOS reads it, from the running app. **Only an iPad proves anything here:** an iPhone
    /// reports `false` whatever the key says. A build with the key flipped to `true` passed this on the
    /// iPhone 17 simulator (2026-12-20), which is why `testTheBuildDeclaresOneWindow` exists.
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
