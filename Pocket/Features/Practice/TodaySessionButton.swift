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

    /// The words, between the two symbols while there's room for their longest: large text lets go of the sparkles, and then
    /// of the chevron or the lock, sooner than it breaks a word (ADR 0440 D7).
    private var label: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) {
                Image(systemName: "sparkles")
                    .font(.futura(.title2))
                words
                wayIn
            }
            HStack(spacing: 14) {
                words
                wayIn
            }
            words
        }
        .foregroundStyle(PocketColor.background)
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 16).fill(PocketColor.practiceCTA))
        .contentShape(RoundedRectangle(cornerRadius: 16))
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 2) {
            WholeWords(Self.title)
                .font(.futura(.headline))
            WholeWords(Self.subtitle)
                .font(.futura(.subheadline))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The chevron says "goes somewhere"; the lock says where it goes is the plan's (ADR 0256 D3).
    private var wayIn: some View {
        Image(systemName: showsLock ? "lock.fill" : "chevron.right")
            .font(.futura(.footnote, weight: .semibold))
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
