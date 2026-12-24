import SwiftUI

/// **Hand this drill over** (ADR 0209 S1) — the share control on the exercise detail sheet, and the
/// payload it builds. Split into its own file to keep `ExerciseDetailSheet.swift` under the 400-line
/// cap, the same reason `RoutineDetailView+Share.swift` exists.
///
/// This is the sending half of ADR 0209, and it ships first for ADR 0188 S1's reason: it writes a
/// file and reads none, so nothing here can damage a library, and the file it produces is the
/// fixture the receiving door is built against.
///
/// **Why this sheet.** It is the drill's read-only reference surface (ADR 0077) — the place you go to
/// see what an exercise *is*. A drill is handed over deliberately, usually after looking at it, which
/// is the same argument ADR 0188 made for putting the routine's share on its detail screen rather
/// than in the library's hold menu. That menu is where the bulk verbs live (details, duplicate,
/// favourite, delete), and a share buried among them is a share nobody finds at the moment they want
/// it.
extension ExerciseDetailSheet {

    /// The share control.
    ///
    /// Unconditional, unlike the routine's — which hides itself while editing, because a routine
    /// handed over mid-edit could contain blocks the sender then cancelled. This sheet has no edit
    /// mode and no Cancel: its two editable fields commit on Done and are otherwise the model's, so
    /// there is no provisional state a file could capture. What it does have is the in-flight
    /// description, which `handover` reads rather than ignores.
    @ToolbarContentBuilder
    var shareToolbarItem: some ToolbarContent {
        // Leading, so the bar's title can centre between it and Done (ADR 0339 D1).
        ToolbarItem(placement: .topBarLeading) {
            if PracticeLinkSending.isOn {
                sendMenu
            } else {
                ShareLink(item: handover, preview: SharePreview(shareTitle)) {
                    Image(systemName: "square.and.arrow.up")
                }
                .tint(PocketColor.practice)
            }
        }
    }

    /// A link or a file (ADR 0392). A menu rather than a send screen of its own: a drill has nothing to leave out,
    /// and goes without a name (ADR 0236 D7), so the way it goes is the only question. A `ShareLink` works in a
    /// menu, as in the take menus; the link goes through `SharePresenter`, which gives each app the right half.
    private var sendMenu: some View {
        Menu {
            Button("Send a link", systemImage: "link") {
                if let link = PracticeLinkMessage(handover.payload) {
                    SharePresenter.present(link)
                } else {
                    tooBigForALink = true
                }
            }
            ShareLink(item: handover, preview: SharePreview(shareTitle)) {
                Label("Send a file", systemImage: "doc")
            }
        } label: {
            Image(systemName: "square.and.arrow.up")
        }
        .accessibilityLabel("Send this exercise")
        .tint(PocketColor.practice)
    }

    /// What the share sheet calls it: the name **on screen** (ADR 0339 D3). Falls back rather than
    /// showing an empty preview title — a drill can legitimately be saved unnamed, the same way a
    /// routine can.
    var shareTitle: String {
        let title = sharedName.trimmingCharacters(in: .whitespaces)
        return title.isEmpty ? "Practice exercise" : title
    }

    /// The name as the sheet shows it: the field, or the stored name while the field is empty, which is
    /// what Done would keep.
    var sharedName: String { ExerciseRename.onScreen(typed: name, stored: exercise.name) }

    /// The file, built from the drill as it stands **on screen**.
    ///
    /// `name:` and `notes:` are the point of this line. The name and the description are `@State` until
    /// Done (see `ExerciseDetailSheet.notes`), so building the payload from the model alone would hand
    /// over a drill whose description, or name (ADR 0339 D3), is the one the sender just replaced —
    /// silently, with no way to tell from the file. Mastery is the sheet's other uncommitted field and
    /// needs no such care: a share drops it either way (ADR 0188 D5).
    ///
    /// Rebuilt on every pass of the view's body, which is why `SharedPracticeFile` holds the payload
    /// rather than encoded bytes: this maps one drill and stops. The JSON is written once, later,
    /// only if the player actually picks a destination.
    var handover: SharedPracticeFile {
        SharedPracticeFile(
            payload: SharedPracticeBuilder.exercise(
                exercise,
                appVersion: SupportDiagnostics.currentAppVersion(bundle: Bundle.main),
                name: sharedName,
                notes: notes),
            fileName: SharedPracticeFile.fileName(for: sharedName, fallback: "exercise"))
    }
}
