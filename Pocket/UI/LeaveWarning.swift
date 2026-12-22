import SwiftUI

/// **Leave without saving?** (ADR 0342 D2, ADR 0343): asked by the control that leaves a screen which keeps its
/// work only on *Done* or *Save*, when leaving would drop some. With nothing changed it leaves at once, so
/// opening a screen and closing it again never asks.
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
    /// Under the question, leaving an edit.
    static let changes = "Your changes won’t be kept."
    /// Leaving words written: a note, a line, a message.
    static let writing = "What you’ve written won’t be kept."
    /// Leaving something new: *This chord won't be kept.*
    static func new(_ thing: String) -> String { "This \(thing) won’t be kept." }
}

/// A form's fields, as it opened or as they are now (ADR 0343 D2): any one different, and leaving would lose
/// it. Taken from the form's own state rather than read back from what's stored, so a value the form shows in
/// its own way (a year as text, a tempo rounded) can't look changed when it isn't.
struct FormFields: Equatable {
    private let values: [any Equatable]

    init(_ values: any Equatable...) { self.values = values }

    static func == (lhs: FormFields, rhs: FormFields) -> Bool {
        lhs.values.count == rhs.values.count && zip(lhs.values, rhs.values).allSatisfy { $0.isEqual(to: $1) }
    }
}

private extension Equatable {
    func isEqual(to other: any Equatable) -> Bool { (other as? Self) == self }
}

extension View {
    /// A pushed screen's **Back** while there's work to lose. The system's Back can't ask first, and nor can
    /// its swipe from the edge, so while `unsaved` both give way to a Back that asks. With nothing to lose
    /// the system's own is back, swipe and all.
    func leaveWarningBack(unsaved: Bool, losing: String, leave: @escaping () -> Void) -> some View {
        navigationBarBackButtonHidden(unsaved)
            // The sidebar is the other way out on an iPad, and it asks too (ADR 0382 D3).
            .holdsUnsavedWork(unsaved, losing: losing)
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
