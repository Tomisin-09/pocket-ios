import XCTest
@testable import Pocket

/// The widgets as they're built into the app (ADR 0396 D7). A target nothing embeds is built by nothing, and says so to
/// nobody, so this reads the extension out of the app the tests run in.
final class WidgetExtensionTests: XCTestCase {

    private func info() throws -> [String: Any] {
        let plugIns = try XCTUnwrap(Bundle.main.builtInPlugInsURL, "the app carries its extensions")
        let plist = plugIns.appending(path: "PocketWidgets.appex/Info.plist")
        let info = NSDictionary(contentsOf: plist) as? [String: Any]
        return try XCTUnwrap(info, "PocketWidgets.appex is embedded in the app")
    }

    func testTheAppCarriesItsWidgetsUnderItsOwnName() throws {
        let info = try info()
        XCTAssertEqual((info["NSExtension"] as? [String: Any])?["NSExtensionPointIdentifier"] as? String,
                       "com.apple.widgetkit-extension")
        XCTAssertEqual(info["CFBundleDisplayName"] as? String, "Red Moon")
    }

    /// App Store Connect refuses an extension whose version isn't the app's.
    func testItsVersionIsTheApps() throws {
        let info = try info()
        for key in ["CFBundleShortVersionString", "CFBundleVersion"] {
            XCTAssertEqual(info[key] as? String, Bundle.main.object(forInfoDictionaryKey: key) as? String, key)
        }
    }

    /// The colours are a catalog of their own, which each target has to carry (0186's trap 4).
    func testItCarriesTheColoursItDrawsIn() throws {
        let plugIns = try XCTUnwrap(Bundle.main.builtInPlugInsURL)
        let widgets = try XCTUnwrap(Bundle(url: plugIns.appending(path: "PocketWidgets.appex")))
        for name in ["Background", "Ink", "TextSecondary", MoonTheme.standard.colorSet(.metronomeCardWash)] {
            XCTAssertNotNil(UIColor(named: name, in: widgets, compatibleWith: nil), name)
        }
    }
}
