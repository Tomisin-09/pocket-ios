import SwiftUI

/// **Settings ▸ Sound & feel** (ADR 0162 D2) — what the app does to your ears and your hands: the
/// metronome's timbre (ADR 0114), gesture haptics, and the two haptics that follow a song (ADR 0441).
///
/// Haptics was a one-row "Feel" section stranded four places above the timbre picker on the flat
/// screen. They are the same idea — the app's non-visual feedback — so they share a destination, and
/// the hub row reports the chosen timbre so the common visit ends without opening this at all.
struct SoundFeelSettingsView: View {
    @AppStorage(AppSettings.Key.hapticsEnabled) private var hapticsEnabled = true
    @AppStorage(AppSettings.Key.hapticsEachBar) private var eachBar = AppSettings.hapticsEachBarDefault
    @AppStorage(AppSettings.Key.hapticsWhileDragging)
    private var whileDragging = AppSettings.hapticsWhileDraggingDefault

    var body: some View {
        Form {
            // An iPad has nothing to make them with (ADR 0441 D4).
            if !OrientationLease.onPad { haptics }

            // Timbre picker with tap-to-hear (ADR 0114, restyled by ADR 0162 D5/D6).
            MetronomeSoundSection()
        }
        .settingsScreen(title: "Sound & feel")
    }

    private var haptics: some View {
        Section {
            Toggle(isOn: $hapticsEnabled) {
                FieldInfoLabel(title: "Haptics", info: SettingsInfo.haptics)
            }
            Toggle(isOn: $eachBar) {
                FieldInfoLabel(title: "Feel each bar", info: SettingsInfo.hapticsEachBar)
            }
            .disabled(!hapticsEnabled)
            Toggle(isOn: $whileDragging) {
                FieldInfoLabel(title: "Feel the song as you drag", info: SettingsInfo.hapticsWhileDragging)
            }
            .disabled(!hapticsEnabled)
        }
    }
}

#Preview {
    NavigationStack { SoundFeelSettingsView() }
        .preferredColorScheme(.dark)
}
