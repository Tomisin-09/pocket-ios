import SwiftUI

/// The stopped metronome's **band** (ADR 0353 D3, D4): a tile for each part, Ramp, Drone, Chords
/// (ADR 0358 D8) and Groove (ADR 0361 D9).
extension MetronomeView {

    var bandSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("THE BAND")
                .font(.futura(.footnote, weight: .bold))
                .tracking(2)
                .foregroundStyle(PocketColor.textSecondary)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                BandTile(name: "Ramp", symbol: "stairs", value: rampSummary,
                         isOn: engine.automatorMode != .off,
                         open: { showingRamp = true }, toggle: toggleRamp)
                if let drone = engine.drone {
                    BandTile(name: "Drone", symbol: "waveform", value: drone.settings.summary,
                             isOn: drone.settings.isOn,
                             open: { bandPage = .drone }, toggle: { drone.change { $0.isOn.toggle() } })
                }
                if let chords = engine.chords {
                    BandTile(name: "Chords", symbol: chords.settings.loop.sound == .guitar ? "guitars" : "pianokeys",
                             value: chords.settings.loop.summary,
                             isOn: chords.settings.isOn,
                             open: { bandPage = .chords }, toggle: { chords.change { $0.isOn.toggle() } })
                }
                if let groove = engine.groove {
                    BandTile(name: "Groove", symbol: "music.quarternote.3",
                             value: groove.summary(meter: engine.timeSignature), isOn: groove.settings.isOn,
                             open: { bandPage = .groove }, toggle: { groove.change { $0.isOn.toggle() } })
                }
            }
        }
    }

    /// What the Ramp tile says while armed.
    private var rampSummary: String {
        Self.rampSummary(step: engine.automatorStepBPM, every: engine.automatorIntervalCount,
                         unit: engine.automatorUnit, upTo: engine.automatorNoLimit ? nil : engine.automatorCeiling)
    }

    /// "+5 every 4 bars, to 110"; "+2 every 30 sec, no limit".
    nonisolated static func rampSummary(step: Int, every count: Int, unit: MetronomeIntervalUnit,
                                        upTo ceiling: Int?) -> String {
        let limit = ceiling.map { "to \($0)" } ?? "no limit"
        return "+\(step) every \(unit.interval(count: count)), \(limit)"
    }

    /// The power button arms the ramp or turns it off, as the sheet's switch does. Armed again, it keeps
    /// the unit it had.
    private func toggleRamp() {
        engine.setRampOn(engine.automatorMode == .off)
    }
}

/// The ramp in a sheet of its own (ADR 0353 D4): the panel that sat on the metronome screen, under
/// the sheet's title rather than its own heading. It changes the tempo, not the band, so it isn't a
/// page of the band sheet. The screen stays live behind it, so the tempo the ramp starts from can
/// still be set, and **Start ramp** is pinned to the bottom edge, where a half-height sheet still
/// shows it.
struct MetronomeRampSheet: View {
    let engine: StandaloneMetronomeEngine
    /// The screen's own start, so a ramp that starts the click also begins an armed take (ADR 0287).
    let startRamp: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                MetronomeAutomatorPanel(engine: engine)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                if engine.automatorMode != .off {
                    RampStartButton(engine: engine, startRamp: startRamp)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(PocketColor.background)
                }
            }
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle("Ramp")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .tint(PocketColor.metronome)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
}
