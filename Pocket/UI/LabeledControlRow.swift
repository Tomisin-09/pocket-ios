import SwiftUI

/// A row's label beside its control, as a form row has it, or, at the **accessibility text sizes**, the
/// control **under** the label. Beside each other at those sizes the two shared one line and neither had
/// room: a run editor's menus broke words in two, *Repea/ts* beside *Eighth/s*, and Practice Settings
/// cut a tempo of 90 to *…* (both pre-dating ADR 0367, and found in its shots, 2026-12-14). Under the
/// label, each has the row's width.
///
/// At the standard sizes it is exactly the `HStack` it replaced: the label, a `Spacer`, the control. The
/// same move as the song card's speed, which takes a line of its own at those sizes.
struct LabeledControlRow<Label: View, Control: View>: View {
    /// The row's spacing, and the least gap between the label and the control. `nil` is SwiftUI's own.
    var spacing: CGFloat?
    /// Measure instead: side by side whenever the two fit on one line, at any text size, and stacked
    /// whenever they don't. For a wide control that can run out of room at the standard sizes too: the
    /// triads editor's two fret steppers broke *Frets* as *Fr/et/s* on a 375-point phone. Only for a label
    /// and control that each want one line: the measure takes each at its one-line width, so a caption that
    /// wraps would stack a row that fits.
    var stacksWhenTight = false
    @ViewBuilder let label: Label
    @ViewBuilder let control: Control
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if stacksWhenTight {
            ViewThatFits(in: .horizontal) {
                sideBySide
                stacked
            }
        } else if typeSize.isAccessibilitySize {
            stacked
        } else {
            sideBySide
        }
    }

    private var sideBySide: some View {
        HStack(spacing: spacing) {
            label
            Spacer(minLength: spacing)
            control
        }
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 8) {
            label
            HStack(spacing: spacing) { control }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The value between a stepper row's − and +, pinned to one width so every row's −/+ line up down the
/// panel: 56 points at the standard text sizes, and at the accessibility sizes as much wider as the
/// value's own text grows, where 56 cut a tempo of 90 to *…* and a hold of 15 bars to *……*.
struct StepperValueWidth: ViewModifier {
    /// The value's text style: `pocketMono(.title3)`, in both rows that use it.
    @ScaledMetric(relativeTo: .title3) private var grown: CGFloat = 56
    @Environment(\.dynamicTypeSize) private var typeSize

    func body(content: Content) -> some View {
        content.frame(width: typeSize.isAccessibilitySize ? grown : 56)
    }
}
