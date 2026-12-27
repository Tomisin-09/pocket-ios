import StoreKit
import SwiftUI

/// **A screen behind the plan** (ADR 0256 D3). The gated screen wraps its own body in this, so
/// every route to it meets the same wall: a Home tile, a song's link, a reminder's tap, a shared
/// exercise, and any door added later that nobody remembered to gate. Its callers don't change. A routine
/// or an exercise somebody sent has a page to read in front of its wall (`SentRoutineGate`, ADR 0393; `SentExerciseGate`,
/// ADR 0399).
///
/// Without the plan it draws the wall **in place of** the screen, and builds nothing behind it: the
/// content closure is never called, so no audio starts, no task runs and no row is written. With the
/// plan, it is the screen and nothing else. A purchase swaps one for the other where the player
/// stands, so they arrive where they were going (D3).
///
/// **It also outlives the wall**, which is why Apple's manage sheet hangs here rather than on the
/// wall: after Pay once over a renewing monthly (D5 step 2) the wall is already gone, replaced by
/// the screen it was guarding, and only this view is left to present from.
struct PlanGated<Content: View>: View {
    /// How the gated screen was reached, which decides what frames its wall.
    enum Presentation {
        /// Pushed, or the root of a cover the caller already gave a navigation bar: the wall uses
        /// the bar that is there.
        case pushed
        /// The root of a sheet, or of a cover with no bar: the wall brings its own, with *Not now*.
        case modal
    }

    let door: PlanDoor
    let presentation: Presentation
    /// The wall's title where it's more particular than the door's (ADR 0378 D9: the quiz tapped).
    let title: String?
    /// What the player keeps without the plan, drawn above the wall's words (ADR 0393 D5). Erased, so the other places
    /// that use this don't carry a second type for it.
    let kept: AnyView?
    let content: () -> Content

    @Environment(PlanStore.self) private var plan: PlanStore?
    @Environment(\.dismiss) private var dismiss
    @State private var managingSubscriptions = false

    init(_ door: PlanDoor, presentation: Presentation = .pushed, title: String? = nil, kept: AnyView? = nil,
         @ViewBuilder content: @escaping () -> Content) {
        self.door = door
        self.presentation = presentation
        self.title = title
        self.kept = kept
        self.content = content
    }

    var body: some View {
        Group {
            if plan.planIsOn {
                content()
            } else if plan?.hasResolved == false {
                // StoreKit hasn't answered yet: a paying player must not meet the wall in that moment. It can take a while,
                // and a cover can't be swiped away, so there's a way out here too.
                framed {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(PocketColor.background.ignoresSafeArea())
                }
            } else {
                framed { PlanWallView(door: door, title: title, kept: kept) { managingSubscriptions = true } }
            }
        }
        .background {
            SubscriptionManagement(isPresented: $managingSubscriptions, groupID: plan?.subscriptionGroupID)
        }
    }

    /// What stands in for the screen, under the bar that's there or one of its own.
    @ViewBuilder private func framed(@ViewBuilder _ inside: () -> some View) -> some View {
        switch presentation {
        case .pushed:
            inside()
        case .modal:
            NavigationStack {
                inside()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Not now") { dismiss() }
                        }
                    }
            }
        }
    }
}

extension View {
    /// **The wall in front of something to do**, on a screen that's open to everyone (ADR 0415 D1): up while `asked` holds
    /// what was asked for. With the plan it closes and does it; *Not now* does nothing. The caller asks only while the
    /// plan is off.
    func planWall<Asked: Identifiable>(_ door: PlanDoor, for asked: Binding<Asked?>,
                                       then act: @escaping (Asked) -> Void) -> some View {
        modifier(PlanWallBeforeActing(door: door, asked: asked, act: act))
    }
}

private struct PlanWallBeforeActing<Asked: Identifiable>: ViewModifier {
    let door: PlanDoor
    @Binding var asked: Asked?
    let act: (Asked) -> Void
    /// What to do once the wall has gone. Not as it goes: iOS drops an alert or a sheet raised while one is closing, and
    /// what's done here can raise either.
    @State private var due: Asked?

    func body(content: Content) -> some View {
        content.sheet(item: $asked, onDismiss: goOn) { wanted in
            PlanGated(door, presentation: .modal) { ThemeArrives { due = wanted } }
        }
    }

    private func goOn() {
        guard let wanted = due else { return }
        due = nil
        act(wanted)
    }
}

/// Apple's subscription management (D5), presented from a view of its own.
///
/// The group id arrives after launch, read off a transaction or the monthly product. Choosing the
/// sheet by `if let` on the gated screen itself would swap that screen's identity the moment the id
/// landed, and throw away whatever the player had typed into it. Down here the swap costs nothing.
struct SubscriptionManagement: View {
    @Binding var isPresented: Bool
    let groupID: String?

    var body: some View {
        if let groupID {
            Color.clear.manageSubscriptionsSheet(isPresented: $isPresented, subscriptionGroupID: groupID)
        } else {
            Color.clear.manageSubscriptionsSheet(isPresented: $isPresented)
        }
    }
}

/// The small lock a gated door draws while the plan is off (D3: locked, not hidden). VoiceOver
/// hears it as the door's **value**, never its label: the labels are the UI tests' contract
/// (ADR 0102 §1), and the tests run on the plan, where no lock is drawn. A menu's row is the one
/// exception (`planLockedRow`).
struct PlanLockBadge: View {
    var body: some View {
        Image(systemName: "lock.fill")
            .font(.futura(.caption, weight: .semibold))
            .foregroundStyle(PocketColor.textSecondary)
            .accessibilityHidden(true)
    }
}

extension View {
    /// Says a door is locked to VoiceOver, as a value, and only while it is (`PlanLockBadge`).
    func planLockedValue(_ locked: Bool) -> some View {
        accessibilityValue(locked ? "Needs the plan" : "")
    }

    /// The same on a row of a menu. iOS hands VoiceOver a menu row's label and drops its value, so the words go there.
    func planLockedRow(_ label: String, locked: Bool) -> some View {
        accessibilityLabel(locked ? "\(label), needs the plan" : label)
    }
}
