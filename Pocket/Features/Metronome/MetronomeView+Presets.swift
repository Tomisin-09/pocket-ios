import SwiftData
import SwiftUI

/// The metronome with a preset on it (ADR 0346): loading one, the chip that names it, and *Update*.
extension MetronomeView {

    /// The tempo and bar on the click right now.
    var screenSetting: MetronomePresetSetting {
        MetronomePresetSetting(bpm: engine.bpm, signature: engine.timeSignature,
                               beats: engine.beatStates, grouping: engine.grouping)
    }

    /// Put a preset on the click: its tempo and its bar, and nothing else (ADR 0346 D3). A running
    /// ramp stops, so it doesn't climb away from what was just loaded; the automator stays armed.
    func load(_ preset: MetronomePreset) {
        loadedPreset = preset
        let setting = preset.setting
        engine.stopAutomatorRun()
        engine.setBar(setting.signature, beats: setting.beats, grouping: setting.grouping)
        engine.setBPM(setting.bpm)
    }

    /// A preset about to be deleted comes off the click first.
    func unloadIfLoaded(_ preset: MetronomePreset) {
        if loadedPreset?.uid == preset.uid { loadedPreset = nil }
    }

    /// The loaded preset's name with its ✕, and *Update* under it when the screen has moved away from
    /// the preset (ADR 0346 D4). Nothing at all with no preset loaded.
    @ViewBuilder
    var loadedPresetControls: some View {
        if let preset = loadedPreset {
            let name = preset.name.isEmpty ? "Untitled" : preset.name
            VStack(spacing: 8) {
                loadedChip(name)
                if let change = MetronomePresetChange(preset: preset.setting,
                                                      screen: screenSetting) {
                    updateButton(preset, change: change)
                }
            }
        }
    }

    private func loadedChip(_ name: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "bookmark.fill")
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.metronome)
                .accessibilityHidden(true)
            Text(name)
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .lineLimit(1)
                .accessibilityLabel("Preset \(name)")
            Button { loadedPreset = nil; haptic(.light) } label: {
                Image(systemName: "xmark")
                    .font(.futura(.caption, weight: .bold))
                    .foregroundStyle(PocketColor.textSecondary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Unload preset")
        }
        .padding(.leading, 16)
        .frame(minHeight: 44)
        .background(Capsule().strokeBorder(PocketColor.metronome.opacity(0.5)))
    }

    /// The label says what will change, not the name: the chip above has that. The tempo written is
    /// the one on screen at the tap, as *Save as exercise*'s is: during a ramp the live tempo is the
    /// discovery.
    private func updateButton(_ preset: MetronomePreset, change: MetronomePresetChange) -> some View {
        Button {
            preset.write(screenSetting)
            updateFailed = !modelContext.saveOrLog()
            haptic(.medium)
        } label: {
            Text("Update: \(change.summary)")
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 14).fill(PocketColor.metronomeCardWash))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Update preset: \(change.spokenSummary)")
    }
}
