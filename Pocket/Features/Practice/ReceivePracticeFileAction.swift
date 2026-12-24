import SwiftUI

/// Open a `.redmoonpractice` file, from anywhere in the app (ADR 0188 S2, ADR 0209 D4).
///
/// Defaults to a no-op so a view in an Xcode preview or a test does nothing rather than trapping on
/// a host that isn't there — the reason it is an environment action rather than a shared singleton.
private struct ReceivePracticeFileKey: EnvironmentKey {
    static let defaultValue: @MainActor (URL) -> Void = { _ in }
}

extension EnvironmentValues {
    /// Hand a `.redmoonpractice` file to the app's one receiving door, whatever it holds.
    /// `@MainActor` — it mutates view state.
    var receivePracticeFile: @MainActor (URL) -> Void {
        get { self[ReceivePracticeFileKey.self] }
        set { self[ReceivePracticeFileKey.self] = newValue }
    }
}
