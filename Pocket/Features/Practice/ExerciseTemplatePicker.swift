import SwiftUI

/// The **template chooser** — step one of creating an exercise (ADR 0068, revised). A drill's
/// template is a deliberate, first-class choice (not a buried setting), because it decides the
/// authoring UI, the runtime surface, and the library section, and it can't be changed later. Each
/// row is a curated `ExerciseTemplate`: icon, name and a one-line blurb.
///
/// **No "Editor" badge and no footer under the list** (ADR 0257 D7). The badge once marked the one
/// template with its own editor; by the time nine of ten carried it, it marked nothing. The footer
/// repeated what the list's position in the flow already says.
///
/// **T10** — colours resolve through semantic `PocketColor` roles; the practice tint carries the
/// icons.
struct ExerciseTemplatePicker: View {
    /// The Guitar/Bass axis for the drill about to be created (ADR 0116 S6) — hoisted here from the
    /// configure form so the form stays uncrowded; seeded from the profile's preferred instrument and
    /// fixed once a template is chosen. Fretboard-family templates open on this neck; the rest ignore it.
    @Binding var instrument: Instrument
    /// Reports the template **and the instrument it was chosen on**. The instrument rides along rather
    /// than being read back out of the binding by the host: the host reads it from a deferred
    /// navigation closure, which never sees a segment change (see `NewExerciseSheet.TemplateChoice`).
    /// Here it is read at tap time, on screen, so it is always the current selection.
    let onSelect: (ExerciseTemplate, Instrument) -> Void

    var body: some View {
        List {
            Section {
                Picker("Instrument", selection: $instrument) {
                    ForEach(Instrument.allCases) { option in
                        Text(option.displayName).tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .listRowBackground(PocketColor.background)
            } footer: {
                Text("Guitar or bass — sets the neck for scale, arpeggio and fretboard drills. Other "
                     + "drills ignore it. Fixed after creating.")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            Section {
                ForEach(ExerciseTemplate.creatable(for: instrument)) { template in
                    // Every creatable template is buildable now — the "Coming Soon" (Ear Training /
                    // Theory) rows were removed 2026-07-22 (ear training shipped as a loop mode, ADR 0104).
                    Button { select(template) } label: { ExerciseTemplateRow(template: template) }
                        .listRowBackground(PocketColor.background)
                        // Identified, not label-matched: the Exercises library sits behind this sheet
                        // and has its own "Scales"/"Chords" section rows, so a label query finds the
                        // covered one and taps nothing.
                        .accessibilityIdentifier("template.\(template.rawValue)")
                }
            }
        }
        .scrollContentBackground(.hidden)
        .readableRows()
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle("New exercise")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Route a tap on to the configure step.
    private func select(_ template: ExerciseTemplate) {
        onSelect(template, instrument)
        haptic(.light)
    }
}

/// A kind of exercise: its symbol, its name and a line about it.
struct ExerciseTemplateRow: View {
    let template: ExerciseTemplate
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: template.iconName)
                .font(.futura(.title3))
                .foregroundStyle(PocketColor.practice)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its column doesn't grow
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 2) {
                RowTitle(template.displayName)
                    .font(.futura(.body, weight: .semibold))
                    .foregroundStyle(PocketColor.textPrimary)
                RowTitle(template.blurb, symbol: nil)
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: textSize.isAccessibilitySize)
            Spacer(minLength: 0)
            if !textSize.isAccessibilitySize {
                Image(systemName: "chevron.right")
                    .font(.futura(.caption, weight: .semibold))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

#Preview("Template picker") {
    NavigationStack {
        ExerciseTemplatePicker(instrument: .constant(.guitar)) { _, _ in }
    }
    .preferredColorScheme(.dark)
}
