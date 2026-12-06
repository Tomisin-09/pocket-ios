import SwiftUI

/// **Leave without saving?** (ADR 0342 D2): asked by the control that leaves a screen which keeps its work
/// only on *Done* or *Save*, when leaving would drop some. With nothing changed it leaves at once, so opening
/// a screen and closing it again never asks.
///
/// The dialog hangs from the button itself: on iOS 26 a confirmation dialog is a popover pointing at the view
/// it's attached to, so it points at the Cancel or Back that opened it.
struct LeaveButton<Content: View>: View {
    /// Whether leaving now would drop work.
    let unsaved: Bool
    /// What leaving loses, said under the question: *This tab won't be kept.*
    let losing: String
    let leave: () -> Void
    @ViewBuilder let label: () -> Content
    @State private var asking = false

    var body: some View {
        Button {
            if unsaved { asking = true } else { leave() }
        } label: {
            label()
        }
        .confirmationDialog(LeaveWarning.title, isPresented: $asking, titleVisibility: .visible) {
            Button(LeaveWarning.leave, role: .destructive) { leave() }
            Button(LeaveWarning.stay, role: .cancel) {}
        } message: {
            Text(losing)
        }
    }
}

extension LeaveButton where Content == Text {
    /// *Cancel* on a sheet, or any other leaving control that's a word.
    init(_ title: String, unsaved: Bool, losing: String, leave: @escaping () -> Void) {
        self.init(unsaved: unsaved, losing: losing, leave: leave) { Text(title) }
    }
}

/// The words, in one place for the tests and the manual.
enum LeaveWarning {
    static let title = "Leave without saving?"
    static let leave = "Leave"
    static let stay = "Keep editing"
}

extension View {
    /// A pushed screen's **Back** while there's work to lose. The system's Back can't ask first, and nor can
    /// its swipe from the edge, so while `unsaved` both give way to a Back that asks. With nothing to lose
    /// the system's own is back, swipe and all.
    func leaveWarningBack(unsaved: Bool, losing: String, leave: @escaping () -> Void) -> some View {
        navigationBarBackButtonHidden(unsaved)
            .toolbar {
                if unsaved {
                    ToolbarItem(placement: .topBarLeading) {
                        LeaveButton(unsaved: true, losing: losing, leave: leave) {
                            Label("Back", systemImage: "chevron.backward")
                        }
                    }
                }
            }
    }
}
