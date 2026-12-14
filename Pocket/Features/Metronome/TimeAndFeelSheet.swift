import SwiftUI

/// **Time & feel** (ADR 0326): how the metronome's bar is counted and filled, in one sheet. The meter,
/// its grouping, the subdivision, a pattern for the beat row, swing, and click withdrawal, each a grid
/// of chips. It was the *Metronome* settings sheet, which replaced a nav-bar menu that had grown to
/// fifteen rows; the rows became chips when three more sections arrived, so the sheet still fits
/// without scrolling past what you came for.
///
/// **Click withdrawal keeps its footer.** It moved here from Settings (ADR 0132 §4, as amended) and
/// briefly arrived without the prose that explained it, which is a bad trade for this feature above all
/// others: a metronome that stops clicking is indistinguishable from one that has broken, and the
/// sentence saying otherwise has to sit beside the control.
///
/// Live edits, applied straight to the engine: the metronome has no commit step and changing the meter
/// mid-play is a normal thing to do. A meter, subdivision or grouping lands on the next downbeat; the
/// rest at once (ADR 0326 D3).
///
/// **An exercise has its chips too** (ADR 0365 D3), as the Click page of its Backing sheet since ADR
/// 0368 D2: `TimeAndFeelForm`, below, is the chips without the sheet.
struct TimeAndFeelSheet: View {
    @Environment(\.dismiss) private var dismiss
    let engine: StandaloneMetronomeEngine

    var body: some View {
        NavigationStack {
            TimeAndFeelForm(engine: engine)
                .background(PocketColor.background.ignoresSafeArea())
                .navigationTitle("Time & feel")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Done") { dismiss() }
                            .font(.futura(.body, weight: .bold))
                            .tint(PocketColor.metronome)
                    }
                }
        }
    }
}

/// Time & feel's chips, in a form: the metronome's sheet, and an exercise's Click page in its Backing
/// sheet (ADR 0368 D3), on the run screen's engine, which holds the edits until Start or Save. An
/// exercise's has the beat row to tap on top, since nothing else draws it while the exercise is set up,
/// and no click withdrawal, which stays the metronome's (ADR 0132).
struct TimeAndFeelForm: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let engine: StandaloneMetronomeEngine
    /// Whose click it sets.
    var host: Host = .metronome

    /// Whose click the sheet sets.
    enum Host: Equatable {
        /// The metronome's, live, with click withdrawal.
        case metronome
        /// An exercise's (ADR 0365 D3), in Practice's colour. A strum drill whose click plays its
        /// pattern sets only the meter: the pattern is the rest (D4).
        case exercise(playsStrumPattern: Bool)
    }

    private var tint: Color { host == .metronome ? PocketColor.metronome : PocketColor.practice }
    private var playsStrumPattern: Bool { host == .exercise(playsStrumPattern: true) }

    @AppStorage(AppSettings.Key.clickWithdrawal)
    private var withdrawalRaw = ClickWithdrawal.default.rawValue

    private var withdrawal: ClickWithdrawal {
        AppSettings.resolvedClickWithdrawal(storedValue: withdrawalRaw)
    }

    /// Four chips a row, two at the accessibility sizes, so no label wraps or shrinks out of reach.
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 8), count: typeSize >= .accessibility1 ? 2 : 4)
    }

    var body: some View {
        Form {
            if host == .exercise(playsStrumPattern: false) { beatRowSection }
            chipSection("Time signature", detail: engine.timeSignature.context, footer: meterFooter) {
                ForEach(TimeSignature.presets) { signature in
                    chip(signature.name, isOn: signature == engine.timeSignature) {
                        engine.setTimeSignature(signature)
                    }
                    .accessibilityHint(signature.context)
                }
            }
            if !playsStrumPattern { feelSections }
            if host == .metronome { withdrawalSection }
        }
        .scrollContentBackground(.hidden)
    }

    // MARK: - Sections

    /// The grouping, the subdivision, the pattern and the swing: everything but the meter and withdrawal.
    @ViewBuilder private var feelSections: some View {
        if !engine.timeSignature.groupings.isEmpty {
            chipSection("Grouping", footer: Text("The first beat of each group is accented.")) {
                ForEach(engine.timeSignature.groupings, id: \.self) { grouping in
                    groupingChip(grouping)
                }
            }
        }
        chipSection("Subdivision",
                    footer: Text("Extra clicks between the beats, quieter than the beat itself.")) {
            ForEach(Subdivision.pickerOrder) { subdivision in
                chip(isOn: subdivision == engine.subdivision) {
                    engine.setSubdivision(subdivision)
                } content: {
                    VStack(spacing: 0) {
                        Text(subdivision.glyph).font(.futura(.body))
                        Text(subdivision.label).font(.futura(.caption2))
                    }
                }
                .accessibilityLabel(subdivision.label)
            }
        }
        patternSection
        swingSection
    }

    /// An exercise's beat row (ADR 0365 D3): the metronome's editor, since on an exercise nothing else
    /// draws the row while it is set up.
    private var beatRowSection: some View {
        Section {
            VStack(spacing: 2) {
                BeatIndicator(engine: engine, tint: tint, editable: true)
                Text("Tap a beat to change it")
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
                    .accessibilityHidden(true)   // each beat's hint says it
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
            .listRowBackground(PocketColor.background)
        } header: {
            Text("Beats")
        }
    }

    /// Under the meters, on a strum drill whose click plays its pattern (ADR 0365 D4): why the rest is
    /// gone. What is stored stays, and plays when the setting is off.
    @ViewBuilder private var meterFooter: some View {
        if playsStrumPattern {
            Text("The click plays the strum pattern, so the pattern sets its beats. To set a subdivision "
                 + "and swing here, turn off Strumming click follows the pattern in Settings.")
        }
    }

    private var patternSection: some View {
        chipSection("Pattern", detail: engine.beatPattern == nil ? "Custom" : nil,
                    footer: Text("A pattern fills the beat row. Tap any beat afterwards to change it. "
                                 + "2 & 4 needs 4/4; Offbeats needs a subdivision.")) {
            ForEach(BeatPattern.allCases) { pattern in
                chip(pattern.label, isOn: pattern == engine.beatPattern,
                     enabled: pattern.isAvailable(in: engine.timeSignature, subdivision: engine.subdivision)) {
                    engine.applyPattern(pattern)
                }
            }
        }
    }

    private var swingSection: some View {
        let swings = Swing.applies(to: engine.subdivision)
        let footer = swings
            ? "How late the second note of each pair lands: Light is 55 : 45, Medium 60 : 40, "
                + "and Hard 67 : 33, a triplet feel."
            : "Swing needs Eighths or Sixteenths."
        return chipSection("Swing", footer: Text(footer)) {
            ForEach(Swing.allCases) { swing in
                chip(swing.label, isOn: swing == engine.swing, enabled: swings) {
                    engine.setSwing(swing)
                }
                .accessibilityValue(swing.ratioLabel)
            }
        }
    }

    private var withdrawalSection: some View {
        chipSection("Click withdrawal", footer: VStack(alignment: .leading, spacing: 6) {
            Text(withdrawal.detail)
            Text("Every eight bars the click thins out and then comes back, so you carry "
                 + "the pulse yourself and hear for yourself what happened when it returns. "
                 + "Nothing is measured or scored. It applies to this metronome only, and "
                 + "pauses while a tempo ramp is climbing.")
        }) {
            ForEach(ClickWithdrawal.allCases, id: \.self) { tier in
                chip(tier.label, isOn: tier == withdrawal) { withdrawalRaw = tier.rawValue }
                    .accessibilityHint(tier.detail)
            }
        }
    }

    // MARK: - Pieces

    /// A section of chips with no footer.
    private func chipSection<Chips: View>(_ title: String, detail: String? = nil,
                                          @ViewBuilder chips: () -> Chips) -> some View {
        chipSection(title, detail: detail, footer: EmptyView(), chips: chips)
    }

    /// A section of chips: a header (with the current choice's detail beside it), the grid, a footer.
    private func chipSection<Chips: View, Footer: View>(
        _ title: String, detail: String? = nil, footer: Footer, @ViewBuilder chips: () -> Chips
    ) -> some View {
        Section {
            LazyVGrid(columns: columns, spacing: 8) { chips() }
                .padding(.vertical, 4)
                .listRowBackground(PocketColor.background)
        } header: {
            Text(detail.map { "\(title) · \($0)" } ?? title)
        } footer: {
            footer.font(.futura(.caption))
        }
    }

    private func chip(_ title: String, isOn: Bool, enabled: Bool = true,
                      action: @escaping () -> Void) -> some View {
        chip(isOn: isOn, enabled: enabled, action: action) {
            Text(title).font(.futura(.subheadline))
        }
    }

    private func chip<Content: View>(isOn: Bool, enabled: Bool = true, action: @escaping () -> Void,
                                     @ViewBuilder content: () -> Content) -> some View {
        let label = content()
        return ToggleChip(isOn: isOn, tint: tint, horizontalPadding: 4, action: action) {
            label
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: 32)
        }
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
    }

    /// A grouping's chip: its name over its shape, the first beat of each group a larger dot.
    private func groupingChip(_ grouping: [Int]) -> some View {
        chip(isOn: grouping == engine.grouping) {
            engine.setGrouping(grouping)
        } content: {
            VStack(spacing: 4) {
                Text(BeatGrouping.label(grouping)).font(.futura(.subheadline))
                // Small enough that 2+2+3's seven dots fit a quarter of the sheet's width.
                HStack(spacing: 0) {
                    ForEach(Array(grouping.enumerated()), id: \.offset) { group in
                        HStack(spacing: 2) {
                            ForEach(0..<group.element, id: \.self) { beat in
                                Circle().frame(width: beat == 0 ? 6 : 3, height: beat == 0 ? 6 : 3)
                            }
                        }
                        .padding(.leading, group.offset == 0 ? 0 : 4)
                    }
                }
                .accessibilityHidden(true)
            }
        }
        .accessibilityLabel("Group as \(BeatGrouping.label(grouping))")
    }
}

#Preview("Time & feel") {
    TimeAndFeelSheet(engine: StandaloneMetronomeEngine())
}

#Preview("Time & feel, an exercise's") {
    TimeAndFeelForm(engine: StandaloneMetronomeEngine(), host: .exercise(playsStrumPattern: false))
        .background(PocketColor.background)
}
