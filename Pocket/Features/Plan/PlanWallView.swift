import SwiftUI

/// **The wall** (ADR 0256 D3): what a gated screen draws while the plan is off.
///
/// It is titled with the door the player tapped, says in one sentence what is free and what the
/// plan adds, and then makes the offer. A returning player reads *"Everything you made is still
/// here."* first (D4), because the first thing a lapsed player fears is that it has gone.
struct PlanWallView: View {
    let door: PlanDoor
    /// The title, where it's more particular than the door's: a quiz's wall is titled with the quiz
    /// (ADR 0378 D9).
    var title: String?
    /// What the player keeps without the plan, first (ADR 0393 D5).
    var kept: AnyView?
    /// After Pay once over a renewing monthly (D5 step 2). The host presents Apple's manage sheet,
    /// because this view is replaced by the screen it guards the moment the purchase lands.
    let onPayOnceOverRenewal: () -> Void

    @Environment(PlanStore.self) private var plan: PlanStore?

    private var returning: Bool {
        PlanAccess.greetsReturningPlayer(access: plan?.access ?? .none,
                                         hasBoughtBefore: plan?.hasBoughtBefore ?? false)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if let kept { kept }
                VStack(alignment: .leading, spacing: 10) {
                    Text(PlanWallCopy.headline(returning: returning, door: door))
                        .font(.futura(.title, weight: .semibold))
                        .foregroundStyle(PocketColor.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier(UITestHooks.planWallHeadline)
                    Text(PlanWallCopy.explanation(returning: returning, door: door))
                        .font(.futura(.body))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                PlanOffer(onPayOnceOverRenewal: onPayOnceOverRenewal)
            }
            // Full width, leading: a short state (Pay once is one line) would otherwise shrink to its
            // text and sit centred in the scroll.
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .readableWidth()
        }
        .scrollsPastItsButtons()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle(title ?? door.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("Wall — first time") {
    NavigationStack { PlanWallView(door: .practice) {} }
        .environment(PlanStore(preview: .none,
                               prices: PlanStore.OfferPrices(monthly: "£0.99", payOnce: "£4.99",
                                                             trial: PlanTrial(unit: .week, value: 1))))
        .preferredColorScheme(.dark)
}

#Preview("Wall — free week already used") {
    NavigationStack { PlanWallView(door: .routine) {} }
        .environment(PlanStore(preview: .none, prices: PlanStore.OfferPrices(monthly: "£0.99", payOnce: "£4.99")))
        .preferredColorScheme(.dark)
}

#Preview("Wall — App Store unreachable") {
    NavigationStack { PlanWallView(door: .earTraining) {} }
        .environment(PlanStore(preview: .none))
        .preferredColorScheme(.dark)
}
