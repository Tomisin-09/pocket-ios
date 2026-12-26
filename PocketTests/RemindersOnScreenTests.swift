import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// Draws each text as it is, and keeps where its lines begin, by how long the text is.
@available(iOS 18.0, *)
private struct ReadsWhereLinesBegin: TextRenderer {
    final class Page: @unchecked Sendable { var begins: [Int: [Int]] = [:] }
    let page: Page

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        let lines = layout.map { $0.flatMap(\.characterIndices) }.filter { !$0.isEmpty }
        if let first = lines.first?.min(), let last = lines.last?.max() {
            page.begins[first.distance(to: last) + 1] = lines.compactMap { $0.min() }.map { first.distance(to: $0) }
        }
        for line in layout { context.draw(line) }
    }
}

/// The screens that show a reminder, with a stand-in for iOS behind them (ADR 0409).
@MainActor
final class RemindersOnScreenTests: XCTestCase {

    /// From the switch itself, as a finger has it: iOS asks, and once it's allowed it's holding the reminder.
    func testSwitchingItOnIsAllItTakes() async throws {
        let iOS = StandInForIOS(says: .notDetermined, answer: .granted), routine = UUID()
        let reminder = PracticeReminder(defaults: try defaults(), centre: iOS) { _ in ("Chords", 4) }
        let sheet = RoutineReminderSheet(routineUID: routine, routineName: "Chords", blockCount: 4)
        let window = try hosted(sheet, reminder)
        defer { window.isHidden = true }
        var toggle: UISwitch?
        for _ in 0..<40 where toggle == nil {
            try await Task.sleep(for: .milliseconds(50))
            toggle = self.toggle(in: window)
        }
        let remindMe = try XCTUnwrap(toggle, "no switch on the page")
        remindMe.isOn = true
        remindMe.sendActions(for: .valueChanged)
        for _ in 0..<40 where iOS.held.isEmpty { try await Task.sleep(for: .milliseconds(50)) }
        XCTAssertEqual(iOS.timesAsked, 1)
        XCTAssertEqual(iOS.waiting(for: routine).count, 5, "weekdays, until somebody picks others")
    }

    /// They follow what iOS says while they're open (D3), read off their pictures. Where a reminder is set, a yes, a question
    /// still to be answered and a no each look different. Its card in Practice names a time or doesn't.
    func testTheScreensFollowWhatIOSSays() async throws {
        let store = try ModelContainer(for: Schema(PocketStore.models),
                                       configurations: .init(isStoredInMemoryOnly: true))
        let routine = Routine(name: "Chords")
        store.mainContext.insert(routine)
        let iOS = StandInForIOS(says: .granted)
        let reminder = PracticeReminder(defaults: try defaults(), centre: iOS) { _ in ("Chords", 4) }
        reminder.setSchedule(.init(isOn: true, weekdays: [2], hour: 18, minute: 30), for: routine.uid,
                             name: "Chords", blockCount: 4)
        await reminder.look()
        // Not in its sheet: the Done button there is glass, which goes on changing for a while once it's drawn.
        let section = ReminderSection(schedule: .constant(reminder.schedule(for: routine.uid)))
        let screens: [(String, AnyView)] = [
            ("its own", AnyView(Form { section })),
            ("Settings", AnyView(Form { PracticeReminderSection(editing: .constant(nil)) })),
            ("Practice", AnyView(NavigationStack { PracticeView() }))
        ]
        for (name, screen) in screens {
            let window = try hosted(screen.modelContainer(store), reminder)
            defer { window.isHidden = true }
            var seen = [try await picture(of: window, unlike: nil)]
            for says in [NotificationPermission.notDetermined, .granted, .denied, .granted] {
                iOS.says = says
                await reminder.look()
                seen.append(try await picture(of: window, unlike: seen.last))
            }
            for (look, png) in seen.enumerated() {      // kept only with a failure, to see what it saw
                let kept = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
                kept.name = "\(name) \(look)"
                add(kept)
            }
            XCTAssertEqual(Set(seen).count, name == "Practice" ? 2 : 3, "the looks \(name) has")
            XCTAssertEqual(seen.first, seen.last, "\(name), allowed again, doesn't look as it did")
        }
    }

    /// Every word of the note is whole at every text size, its button's too. Beside the bell, at the largest, *notifications*
    /// broke in two.
    func testTheNoteBreaksNoWord() async throws {
        guard #available(iOS 18.0, *) else { throw XCTSkip("only from iOS 18 can a text's lines be read") }
        let message = "Notifications are off for Red Moon, so this reminder can't be delivered."
        let buttons = [(NotificationPermission.notDetermined, "Allow notifications"), (.denied, "Open Settings")]
        for (says, button) in buttons {
            let reminder = PracticeReminder(defaults: try defaults(), centre: StandInForIOS(says: says)) { _ in nil }
            await reminder.look()
            for size in DynamicTypeSize.allCases {
                for width in [303.0, 330] {     // a row on the narrowest iPhone, and on an iPhone 17
                    let page = ReadsWhereLinesBegin.Page()
                    let note = NotificationsOffNote(message: message).frame(width: width).environment(reminder)
                        .environment(\.dynamicTypeSize, size).textRenderer(ReadsWhereLinesBegin(page: page))
                    XCTAssertNotNil(ImageRenderer(content: note).cgImage)
                    for said in [message, button] {
                        let begins = try XCTUnwrap(page.begins[said.count], "\(said) isn't all there at \(size)")
                        let broken = begins.filter { $0 > 0 && Array(said)[$0 - 1] != " " }
                        XCTAssertEqual(broken, [], "\(said) at \(size), \(width) wide, breaks inside a word")
                    }
                }
            }
        }
    }

    private func toggle(in view: UIView) -> UISwitch? {
        view as? UISwitch ?? view.subviews.lazy.compactMap(toggle(in:)).first
    }

    private func defaults() throws -> UserDefaults {
        let name = "RemindersOnScreenTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        addTeardownBlock { defaults.removePersistentDomain(forName: name) }
        return defaults
    }

    private func hosted(_ page: some View, _ reminder: PracticeReminder) throws -> UIWindow {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        // On the plan, or Practice is only its wall.
        let paid = page.environment(reminder).environment(PlanStore(preview: .payOnce))
        window.rootViewController = UIHostingController(rootView: paid)
        window.frame = CGRect(x: 0, y: 0, width: 393, height: 852)
        window.isHidden = false
        return window
    }

    /// What's drawn, once two looks are the same and it's no longer `before`. Forty looks at most, each at a pixel a point,
    /// which is plenty to tell words apart by and a ninth of the work.
    private func picture(of window: UIWindow, unlike before: Data?) async throws -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        var last: Data?
        for _ in 0..<40 {
            let next = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
                window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
            }.pngData()
            if next == last, next != before { break }
            last = next
            try await Task.sleep(for: .milliseconds(100))
        }
        return try XCTUnwrap(last)
    }
}
