import SwiftUI

/// **Settings ▸ Help & About** (ADR 0162 D2) — version, the help catalog, the way to reach us, and the
/// two legal links, under the wordmark.
///
/// Help & FAQs in `AboutSection` stays a `NavigationLink` rather than a sheet (ADR 0145 D1): it pushes onto
/// the same stack and backs out to here, which is still true one level deeper.
///
/// **The contact form is presented here, once, and not by `AboutSection`.** SwiftUI hands a `Section`'s
/// modifiers to every row in it, so a `.sheet` there gave one form eight presenters. It slid up and closed
/// itself half a second later, before the player had typed anything.
struct AboutSettingsView: View {
    /// Injected so previews drive a `RecordingSupportSender` rather than the live endpoint. The
    /// default is the real one.
    var sender: SupportSending = SupportServerSender()

    @State private var showingContactSupport = false

    /// Optional on purpose. The recorder is a `@State` at the `PocketApp` root and reaches here
    /// through the environment; the non-optional form **traps** in every preview and in the settings
    /// UI tests, which build this screen without an app root above it (ADR 0183).
    @Environment(DiagnosticsRecorder.self) private var recorder: DiagnosticsRecorder?

    /// The literal is `AppSettings.attachDiagnosticsDefault`, not `false`, because a `@AppStorage`
    /// uses the value it declares for an unset key and does not consult the accessor beside it.
    @AppStorage(AppSettings.Key.attachDiagnostics)
    private var attachDiagnostics = AppSettings.attachDiagnosticsDefault

    /// What travels with a support message, and the **only** route a diagnostic ever takes off the
    /// device: the setting is on, and there is something to report. Read here rather than inside the
    /// sheet so the sheet stays presentable with neither the recorder nor the preference present.
    private var diagnosticLine: String? {
        guard attachDiagnostics else { return nil }
        return recorder?.supportLine
    }

    var body: some View {
        Form {
            AboutSection { showingContactSupport = true }
        }
        .settingsScreen(title: "Help & About")
        .sheet(isPresented: $showingContactSupport) {
            ContactSupportSheet(sender: sender, diagnosticLine: diagnosticLine)
        }
    }
}

#Preview {
    NavigationStack { AboutSettingsView(sender: RecordingSupportSender()) }
        .preferredColorScheme(.dark)
}
