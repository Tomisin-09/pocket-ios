import SwiftData
import SwiftUI

/// An *Update*, as it was tapped (ADR 0346 D4): the preset, and the setting that goes over it.
struct PresetUpdate: Identifiable {
    let id = UUID()
    let preset: MetronomePreset
    let setting: MetronomePresetSetting
}

/// The metronome with a preset on it (ADR 0346, ADR 0364): loading one, the chip that names it, and
/// *Update*, which needs the plan (ADR 0415 D1).
extension MetronomeView {

    /// Everything a preset keeps, as the metronome stands right now: the tempo, the bar, the subdivision,
    /// the swing and the band.
    var screenSetting: MetronomePresetSetting { engine.presetSetting }

    /// Put a preset on the metronome: its tempo, its bar, its feel and its band (ADR 0364 D4).
    func load(_ preset: MetronomePreset) {
        loadedPreset = preset
        engine.load(preset.setting)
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

    /// The same beside an iPad's tempo, in one row, so *Update* coming or going as a ramp climbs moves nothing.
    @ViewBuilder
    var loadedPresetRow: some View {
        if let preset = loadedPreset {
            HStack(spacing: 10) {
                loadedChip(preset.name.isEmpty ? "Untitled" : preset.name)
                if let change = MetronomePresetChange(preset: preset.setting, screen: screenSetting) {
                    updateButton(preset, change: change).lineLimit(1).minimumScaleFactor(0.7)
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
            .buttonStyle(.plainInSheet)
            .symbolButton("Unload preset", "xmark")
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
            let update = PresetUpdate(preset: preset, setting: screenSetting)
            if plan.planIsOn { write(update) } else { updateWaiting = update }
        } label: {
            HStack(spacing: 8) {
                Text("Update: \(change.summary)")
                    .font(.futura(.subheadline, weight: .semibold))
                    .foregroundStyle(PocketColor.textPrimary)
                    .multilineTextAlignment(.center)
                if plan.showsPlanLocks { PlanLockBadge() }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(minHeight: 44)
            .background(RoundedRectangle(cornerRadius: 14).fill(PocketColor.metronomeCardWash))
        }
        .buttonStyle(.plainInSheet)
        .accessibilityLabel("Update preset: \(change.spokenSummary)")
        .planLockedValue(plan.showsPlanLocks)
    }

    /// Write an *Update* over its preset, at once with the plan and as the wall closes without it.
    func write(_ update: PresetUpdate) {
        update.preset.write(update.setting)
        updateFailed = !modelContext.saveOrLog()
        haptic(.medium)
    }
}
