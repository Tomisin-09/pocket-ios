import SwiftData
import SwiftUI
import WidgetKit

/// **The app's half of the widgets** (ADR 0396 D2), applied once at the root: it writes what they draw as the app is
/// left, which is the only time anyone can look at one. A click stopped from the Lock Screen changes it with the app
/// already away, so that writes it too. Whether the click is going, `LoneClick` says as it happens (ADR 0405).
private struct WidgetHost: ViewModifier {
    let folder: () -> URL?
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var phase
    /// The theme the app draws in, as `MoonThemeHost` above it sets it.
    @Environment(\.moonTheme) private var theme
    @Environment(PracticeReminder.self) private var reminder: PracticeReminder?
    @Environment(PlanStore.self) private var plan: PlanStore?
    @AppStorage(AppSettings.Key.lastPlayedClick) private var lastPlayedClick: Data?

    func body(content: Content) -> some View {
        content
            // Never `initial`: a launch that's already in the background, as one for the click's button is, leaves nothing.
            .onChange(of: phase) {
                if phase == .background { write() }
            }
            .onChange(of: lastPlayedClick) {
                if phase == .background { write() }
            }
    }

    private func write() {
        guard let folder = folder() else { return }
        writePuzzles(in: folder)
        var snapshot = WidgetSnapshot(context: context, theme: theme)
        snapshot.click = LoneClick.shared.whatTheButtonsSay
        if let reminder {
            typealias Reminders = WidgetSnapshot.Reminders
            let before = WidgetSnapshot.read(from: folder)?.reminders, planHasAnswered = plan?.hasResolved ?? true
            snapshot.reminders = Reminders(
                reminder, in: context,
                isLocked: Reminders.answered(planHasAnswered ? !plan.planIsOn : nil, before: before?.isLocked),
                isSilent: Reminders.answered(reminder.isSilent, before: before?.isSilent))
                .dated(from: before, at: .now)
        }
        if (try? snapshot.write(to: folder)) == true {
            WidgetCenter.shared.reloadAllTimelines()
            // The switch in Control Center says the tempo too, and it isn't one of the timelines.
            if #available(iOS 18.0, *) { ControlCenter.shared.reloadControls(ofKind: ClickButton.control) }
        }
    }

    /// New questions for the puzzle's widget, when its puzzle has been set another way or it's half way through the ones it
    /// has (ADR 0407 D2).
    private func writePuzzles(in folder: URL) {
        let before = WidgetPuzzles.read(from: folder)
        var generator = SystemRandomNumberGenerator()
        let puzzles = WidgetPuzzles.refreshed(
            before, answers: PuzzleAnswers.read(from: folder) ?? PuzzleAnswers(),
            offering: WidgetPuzzles.offered(planIsOn: plan.planIsOn, isKnown: plan?.hasResolved ?? true,
                                            before: before),
            from: WidgetPuzzles.Source(in: context), using: &generator)
        if (try? puzzles.write(to: folder)) == true {
            WidgetCenter.shared.reloadTimelines(ofKind: WidgetPuzzles.widget)
        }
    }
}

extension View {
    /// Install the widgets' app half (once, at the root). A test hands it a folder.
    func widgetHost(writingTo folder: @escaping () -> URL? = { WidgetSnapshot.folder() }) -> some View {
        modifier(WidgetHost(folder: folder))
    }
}
