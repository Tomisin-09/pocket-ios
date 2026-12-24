import SwiftUI

/// Sends one drill: on its details, and on the page of one somebody sent (ADR 0399). A link or a file (ADR 0392), or the
/// file alone while links are off. A menu rather than a send screen of its own: a drill has nothing to leave out, and
/// goes without a name (ADR 0236 D7), so the way it goes is the only question.
struct ExerciseSendControl: View {
    let file: SharedPracticeFile
    /// The drill's name as its screen shows it, for the share sheet. A drill can be saved unnamed.
    let name: String
    /// Set when the drill is too long for a link. The screen says so (`saysTooBigForALink`), not this button.
    @Binding var tooBig: Bool

    var body: some View {
        if PracticeLinkSending.isOn {
            menu
        } else {
            ShareLink(item: file, preview: preview) {
                Image(systemName: "square.and.arrow.up")
            }
            .tint(PocketColor.practice)
        }
    }

    private var preview: SharePreview<Never, Never> {
        let title = name.trimmingCharacters(in: .whitespaces)
        return SharePreview(title.isEmpty ? "Practice exercise" : title)
    }

    /// A `ShareLink` works in a menu, as in the take menus; the link goes through `SharePresenter`, which gives each app
    /// the right half.
    private var menu: some View {
        Menu {
            Button("Send a link", systemImage: "link") {
                if let link = PracticeLinkMessage(file.payload) {
                    SharePresenter.present(link)
                } else {
                    tooBig = true
                }
            }
            ShareLink(item: file, preview: preview) {
                Label("Send a file", systemImage: "doc")
            }
        } label: {
            Image(systemName: "square.and.arrow.up")
        }
        .accessibilityLabel("Send this exercise")
        .tint(PocketColor.practice)
    }
}

extension View {
    func saysTooBigForALink(_ tooBig: Binding<Bool>) -> some View {
        alert("Too big for a link", isPresented: tooBig) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("This exercise is too big for a link. Choose Send a file instead.")
        }
    }
}

extension SharedPracticeFile {
    /// One drill's file. `name` and `notes` are for the details sheet, which holds both until Done (ADR 0209 D3, 0339 D3).
    @MainActor
    static func exercise(_ exercise: Exercise, name: String? = nil, notes: String? = nil) -> SharedPracticeFile {
        SharedPracticeFile(
            payload: SharedPracticeBuilder.exercise(
                exercise, appVersion: SupportDiagnostics.currentAppVersion(bundle: Bundle.main),
                name: name, notes: notes),
            fileName: fileName(for: name ?? exercise.name, fallback: "exercise"))
    }
}
