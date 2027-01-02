import SwiftUI

/// **The five dots you rate a drill with** (ADR 0070: you set it, and the app never measures how well you played), in its
/// details and when a run ends.
///
/// To VoiceOver they're one thing, *Mastery, 3 of 5*, which a swipe up or down changes (ADR 0440 D8). They were five, each
/// *Set mastery to 1* and no more, with nothing to say they could be pressed, or which was set.
struct MasteryRating: View {
    @Binding var mastery: Int?
    private let spacing: CGFloat
    private let onChange: () -> Void
    @ScaledMetric private var dot: CGFloat

    /// `dot` and `spacing` are what they measure at the ordinary text size. The dots grow with the text, up to where five of them
    /// fill a small iPhone.
    init(mastery: Binding<Int?>, dot: CGFloat, spacing: CGFloat, onChange: @escaping () -> Void = {}) {
        _mastery = mastery
        _dot = ScaledMetric(wrappedValue: dot, relativeTo: .body)
        self.spacing = spacing
        self.onChange = onChange
    }

    var body: some View {
        let side = min(dot, 32)
        HStack(spacing: spacing) {
            ForEach(1...5, id: \.self) { value in
                Circle()
                    .fill(value <= (mastery ?? 0) ? PocketColor.mastery : PocketColor.barDefault)
                    .frame(width: side, height: side)
                    // Up to the next dot and no further, or it would take the next one's taps.
                    .roomToTouch(width: side + spacing)
                    .onTapGesture { set(Self.tapped(value, from: mastery)) }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Mastery")
        .accessibilityValue(mastery.map { "\($0) of 5" } ?? "Unrated")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: set(Self.stepped(1, from: mastery))
            case .decrement: set(Self.stepped(-1, from: mastery))
            @unknown default: break
            }
        }
        .accessibilityIdentifier(UITestHooks.masteryRating)
    }

    private func set(_ value: Int?) {
        guard value != mastery else { return }
        mastery = value
        onChange()
    }

    /// A tap sets the rating. On the dot it's at it goes one down, and from the first to none: always a deliberate rating.
    nonisolated static func tapped(_ value: Int, from mastery: Int?) -> Int? {
        guard mastery == value else { return value }
        return value == 1 ? nil : value - 1
    }

    /// One up, to five, or one down, to none.
    nonisolated static func stepped(_ step: Int, from mastery: Int?) -> Int? {
        let value = min(5, max(0, (mastery ?? 0) + step))
        return value == 0 ? nil : value
    }
}
