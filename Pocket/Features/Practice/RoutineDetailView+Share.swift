import SwiftUI

/// **Hand this routine over** (ADR 0188 S1) — the share control on the routine detail screen. Split into its
/// own file to keep `RoutineDetailView.swift` under the 400-line cap.
///
/// **Why it is on the detail screen and not the library row.** A routine is handed over deliberately,
/// to one person, usually after looking at it — `docs/positioning.md` §5's teacher handing a session to
/// a student. The library's hold menu is where the *bulk* verbs live (duplicate, favourite, delete),
/// and a share buried among them is a share nobody finds at the moment they want it.
extension RoutineDetailView {

    /// The share control. Read-only mode only, and only once the routine is saved.
    ///
    /// Not while editing, because the sandbox's contents are provisional (`RoutineDetailView`'s
    /// Cancel/Save contract) and a file is not — a routine handed over mid-edit could contain blocks
    /// the sender then cancelled, and there is no taking it back. Not before the first Save, for the
    /// same reason: a provisional generated session is a proposal, not yet a routine. Nor on a
    /// temporary session (ADR 0243 D5), which is in the store but not yet one of your routines.
    ///
    /// **It opens the send screen**, for a link or a file (ADR 0392 D5), the name it's sent as and, where the
    /// routine plays some, *Include the songs* (ADR 0236 D6).
    @ToolbarContentBuilder
    var shareToolbarItem: some ToolbarContent {
        if !isEditing && isSaved {
            ToolbarItem(placement: .topBarTrailing) {
                RoutineSendControl { sendingRoutine = true }
            }
        }
    }
}

/// The send button, on the routine's own screen and on the page one you were sent is read on (ADR 0393): a routine goes on
/// to somebody else with or without the plan (ADR 0209 D3).
struct RoutineSendControl: View {
    /// Opens **Send this routine**.
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            Image(systemName: "square.and.arrow.up")
        }
        .accessibilityLabel("Send this routine")
        .tint(PocketColor.practice)
    }
}
