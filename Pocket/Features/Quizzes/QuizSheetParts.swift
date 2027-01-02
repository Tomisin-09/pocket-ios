import SwiftUI

/// A heading over a group in a puzzle's sheet: *Intervals*, *How it plays*, *Start from*.
struct QuizSheetHeading: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.futura(.footnote, weight: .bold))
            .foregroundStyle(PocketColor.textSecondary)
            .padding(.horizontal, 4)
            .padding(.top, 10)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Rows together on the sheet's quiet surface.
struct QuizSheetGroup<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(spacing: 0) { content() }
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(PocketColor.surfaceSubtle))
    }
}

/// The rule between two rows of a group.
struct QuizSheetDivider: View {
    var body: some View {
        Rectangle().fill(PocketColor.surfaceStandard).frame(height: 1).padding(.leading, 14)
    }
}

/// A row's name and the value it holds (ADR 0258): side by side, or at the accessibility sizes the value
/// under the name. Side by side at those sizes, the two shared a line and broke mid-word (*maj/or*), as the
/// run editors' rows did before `LabeledControlRow`.
struct QuizRowText: View {
    let title: String
    var value = ""

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            // A frame, not a Spacer: beside a Spacer the stack still broke words (LabeledControlRow).
            VStack(alignment: .leading, spacing: 2) {
                name
                if !value.isEmpty { held }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(spacing: 8) {
                name.layoutPriority(1)
                Spacer(minLength: 8)
                if !value.isEmpty { held.multilineTextAlignment(.trailing) }
            }
        }
    }

    private var name: some View {
        Text(title).font(.futura(.callout)).foregroundStyle(PocketColor.textPrimary)
    }

    private var held: some View {
        Text(value).font(.futura(.callout)).foregroundStyle(PocketColor.textSecondary)
    }
}

/// A choice in a group: its name, what it holds where that helps (ADR 0258), and a tick when it's chosen.
struct QuizCheckRow: View {
    let title: String
    var value = ""
    let isOn: Bool
    var spoken: String?
    let choose: () -> Void

    var body: some View {
        Button {
            haptic(.light)
            choose()
        } label: {
            HStack(spacing: 8) {
                QuizRowText(title: title, value: value)
                Image(systemName: "checkmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(PocketColor.toolkit)
                    .opacity(isOn ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plainInSheet)
        .accessibilityLabel(spoken ?? (value.isEmpty ? title : "\(title), \(value)"))
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }
}

/// A switch on the sheet's quiet surface, with a line under it saying what it does.
struct QuizSwitchRow: View {
    let title: String
    let detail: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.futura(.callout))
                    .foregroundStyle(PocketColor.textPrimary)
                Text(detail)
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .tint(PocketColor.confirm)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(PocketColor.surfaceSubtle))
    }
}

/// A number set a step at a time: the player's own range of frets (ADR 0379 D1). A step that can't be taken
/// is greyed.
struct QuizStepperRow: View {
    let title: String
    let value: Int
    let canLower: Bool
    let canRaise: Bool
    let step: (Int) -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.futura(.callout))
                .foregroundStyle(PocketColor.textPrimary)
            Spacer(minLength: 8)
            Text("\(value)")
                .font(.pocketMono(.body).weight(.bold))
                .foregroundStyle(PocketColor.textPrimary)
                .frame(minWidth: 28, alignment: .trailing)
            button("minus", enabled: canLower, spoken: "\(title): lower") { step(-1) }
            button("plus", enabled: canRaise, spoken: "\(title): higher") { step(1) }
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .frame(minHeight: 52)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue("\(value)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: if canRaise { step(1) }
            case .decrement: if canLower { step(-1) }
            @unknown default: break
            }
        }
    }

    private func button(_ symbol: String, enabled: Bool, spoken: String,
                        action: @escaping () -> Void) -> some View {
        Button {
            haptic(.light)
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(enabled ? PocketColor.textPrimary : PocketColor.textSecondary.opacity(0.5))
                .frame(width: 44, height: 44)
                .background(Circle().fill(PocketColor.surfaceStandard))
        }
        .buttonStyle(.plainInSheet)
        .disabled(!enabled)
        .symbolButton(spoken, symbol)
    }
}
