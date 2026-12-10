import SwiftUI

/// **Start today's session** — the one door to the question screen (`PlannerView`), drawn the same on
/// Home and on Practice (ADR 0354 D7, amending ADR 0257 D2).
///
/// One view for both, so the two can't drift: the same filled card, the same words, and the same
/// accessibility label, which is the UI tests' contract (ADR 0102 §1). The subtitle says what the
/// next screen asks, not what it builds from, because since ADR 0354 the goals are a line on that
/// screen rather than something to read on the way in.
struct TodaySessionButton: View {
    /// Draw the lock instead of the chevron (ADR 0256 D3). Home passes the plan's state; Practice is
    /// itself behind the plan, so it never shows one.
    var showsLock = false

    static let title = "Start today\u{2019}s session"
    static let subtitle = "Choose how long you have"

    var body: some View {
        NavigationLink { PlannerView() } label: { label }
            .buttonStyle(.plain)
            .accessibilityLabel("Start today's session")
            .accessibilityHint(Self.subtitle)
            .planLockedValue(showsLock)
    }

    private var label: some View {
        HStack(spacing: 14) {
            Image(systemName: "sparkles")
                .font(.futura(.title2))
                .foregroundStyle(PocketColor.background)
            VStack(alignment: .leading, spacing: 2) {
                Text(Self.title)
                    .font(.futura(.headline))
                    .foregroundStyle(PocketColor.background)
                Text(Self.subtitle)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.background.opacity(0.85))
            }
            Spacer(minLength: 8)
            // The chevron says "goes somewhere"; the lock says where it goes is the plan's (ADR 0256 D3).
            Image(systemName: showsLock ? "lock.fill" : "chevron.right")
                .font(.futura(.footnote, weight: .semibold))
                .foregroundStyle(PocketColor.background.opacity(0.85))
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 16).fill(PocketColor.practiceCTA))
        .contentShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview("Start today's session") {
    NavigationStack {
        VStack(spacing: 16) {
            TodaySessionButton()
            TodaySessionButton(showsLock: true)
        }
        .padding()
        .background(PocketColor.background)
    }
    .preferredColorScheme(.dark)
}
