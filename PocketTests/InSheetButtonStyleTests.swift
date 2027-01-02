import SwiftUI
import XCTest
@testable import Pocket

/// A button a scroll can't press looks exactly as it did (ADR 0432 D2): each in-sheet style is drawn beside the one it
/// stands for, and the two pictures are the same to the pixel.
@MainActor
final class InSheetButtonStyleTests: XCTestCase {
    private var window: UIWindow!

    override func setUp() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 320, height: 120)
    }

    override func tearDown() async throws {
        window.isHidden = true
        window = nil
    }

    func testEachLooksAsTheOneItStandsFor() throws {
        try looksTheSame(button.buttonStyle(.plain), button.buttonStyle(.plainInSheet), "plain")
        try looksTheSame(button.buttonStyle(.borderless), button.buttonStyle(.borderlessInSheet), "borderless")
        try looksTheSame(button.buttonStyle(.bordered), button.buttonStyle(.borderedInSheet), "bordered")
        try looksTheSame(button.buttonStyle(.filled), button.buttonStyle(.filledInSheet), "filled")
        try looksTheSame(button.buttonStyle(NeckSpotButtonStyle()), button.buttonStyle(.inSheet(NeckSpotButtonStyle())),
                         "one the app draws")
    }

    /// The app's filled button is iOS's with its words in the page's colour, where iOS's are white, and grey while it's off
    /// (ADR 0440 D2).
    func testTheFilledButtonIsIOSsWithTheAppsWords() throws {
        func iOSs(words colour: Color) -> some View {
            Button {} label: { Label("Undo clear", systemImage: "arrow.uturn.backward").foregroundStyle(colour) }
                .buttonStyle(.borderedProminent)
        }
        try looksTheSame(iOSs(words: PocketColor.background), button.buttonStyle(.filled), "filled")
        try looksTheSame(iOSs(words: PocketColor.textSecondary).disabled(true),
                         button.buttonStyle(.filled).disabled(true), "off")
        let white = try picture(of: button.buttonStyle(.borderedProminent))
        XCTAssertNotEqual(white, try picture(of: button.buttonStyle(.filled)))
    }

    /// Most of a page's small words are buttons with no style at all, which `.borderlessInSheet` stands for as well.
    func testAButtonWithNoStyleLooksAsItDid() throws {
        try looksTheSame(button, button.buttonStyle(.borderlessInSheet), "a word")
        try looksTheSame(button.tint(.purple).font(.title3), button.buttonStyle(.borderlessInSheet).tint(.purple)
            .font(.title3), "tinted, in a font of its own")
        try looksTheSame(button.foregroundStyle(.green), button.buttonStyle(.borderlessInSheet).foregroundStyle(.green),
                         "coloured")
        try looksTheSame(button.disabled(true), button.buttonStyle(.borderlessInSheet).disabled(true), "off")
        let delete = Button("Delete", role: .destructive) {}
        try looksTheSame(delete, delete.buttonStyle(.borderlessInSheet), "one that deletes")
        let link = Link("Terms of Use", destination: URL(string: "https://example.com")!)
        try looksTheSame(link.tint(.purple), link.buttonStyle(.borderlessInSheet).tint(.purple), "a link")
    }

    /// If two styles that differ came out the same, the pictures above would prove nothing.
    func testThePicturesTellStylesApart() throws {
        let word = try picture(of: button.buttonStyle(.borderlessInSheet))
        XCTAssertNotEqual(word, try picture(of: button.buttonStyle(.plain)))
        XCTAssertNotEqual(word, try picture(of: button.buttonStyle(.bordered)))
        XCTAssertNotEqual(word, try picture(of: button.disabled(true)))
        XCTAssertNotEqual(word, try picture(of: button.tint(.purple)))
    }

    // MARK: - Drawing

    private var button: some View { Button {} label: { Label("Undo clear", systemImage: "arrow.uturn.backward") } }

    private func looksTheSame(_ own: some View, _ ours: some View, _ name: String,
                              file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertEqual(try picture(of: own), try picture(of: ours), "\(name) looks different", file: file, line: line)
    }

    /// In a scroll view, where these are used and where a button with no style is drawn as a word.
    private func picture(of view: some View) throws -> Data {
        window.rootViewController = UIHostingController(rootView: ScrollView { view.padding(30) })
        window.isHidden = false
        window.layoutIfNeeded()
        RunLoop.main.run(until: .now + 0.05)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let image = UIGraphicsImageRenderer(size: window.bounds.size, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        return try XCTUnwrap(image.pngData())
    }
}
