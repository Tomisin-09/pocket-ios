import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// When the app writes what the widgets draw (ADR 0396 D2): as it's left, and at no other time.
@MainActor
final class WidgetHostTests: XCTestCase {

    @Observable
    @MainActor
    final class Scene {
        var phase = ScenePhase.background
    }

    private struct Root: View {
        let scene: Scene
        let folder: URL

        var body: some View {
            Color.clear.widgetHost(writingTo: { folder }).environment(\.scenePhase, scene.phase)
        }
    }

    /// A press of the click's button launches Red Moon in the background (ADR 0405), with nothing to write and nobody leaving.
    func testALaunchInTheBackgroundWritesNothingAndLeavingDoes() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "host-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: .init(isStoredInMemoryOnly: true))
        let shown = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: shown), scene = Scene()
        defer { window.isHidden = true }
        window.rootViewController = UIHostingController(rootView: Root(scene: scene, folder: folder)
            .modelContainer(container))
        window.isHidden = false
        for phase in [ScenePhase.inactive, .active] {
            try await Task.sleep(for: .milliseconds(200))
            XCTAssertNil(WidgetSnapshot.read(from: folder), "it wrote before it was \(phase)")
            scene.phase = phase
        }
        try await Task.sleep(for: .milliseconds(200))
        XCTAssertNil(WidgetSnapshot.read(from: folder), "it wrote in front")
        scene.phase = .background
        for _ in 0..<40 where WidgetSnapshot.read(from: folder) == nil { try await Task.sleep(for: .milliseconds(50)) }
        XCTAssertNotNil(WidgetSnapshot.read(from: folder), "leaving it wrote nothing")
    }
}
