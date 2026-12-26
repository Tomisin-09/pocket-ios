import SwiftUI

/// The band sheet's **Drone** (ADR 0352 D9, 0353 D5): on or off, its key, sound, voice and register. A
/// change is heard at the next downbeat.
///
/// Its key: on the metronome, the chords' while it follows them (ADR 0358 D5). On an exercise (ADR 0368
/// D4), the drill's while it follows the drill, which it does unless turned off; the grid then shows the
/// drill's key, the others faded. A drill that marks no root has no switch, and its drone keeps its own key.
struct BandDronePage: View {
    let engine: StandaloneMetronomeEngine
    let drone: MetronomeDrone

    private var settings: DroneSettings { drone.settings }
    private var tint: Color { engine.bandHost.tint }
    private var onExercise: Bool { engine.bandHost == .exercise }
    /// Whether the key is the drill's now: on an exercise, following a drill that marks one.
    private var holdsTheDrillsKey: Bool { onExercise && settings.followsDrill && drone.drillKey != nil }

    var body: some View {
        List {
            Section {
                Toggle("Play a drone", isOn: Binding(get: { settings.isOn },
                                                     set: { isOn in drone.change { $0.isOn = isOn } }))
                    .tint(tint)
            } footer: {
                Text(onExercise ? "Comes in on bar 1, after the count-in, and holds under the drill."
                                : "Comes in at the next downbeat, and plays on when the click drops out.")
            }
            Section {
                follow
                keys
            } header: {
                Text("Key")
            } footer: {
                Text(keyLine)
            }
            Section {
                picker("Sound", DroneSound.allCases, \.sound, label: \.label)
            } header: {
                Text("Sound")
            } footer: {
                Text(settings.sound.blurb)
            }
            Section("Voice") {
                picker("Voice", DroneVoicing.allCases, \.voicing, label: \.label)
            }
            Section {
                picker("Register", DroneRegister.allCases, \.register, label: \.label)
            } header: {
                Text("Register")
            } footer: {
                Text("The built-in speaker plays the low register quietly: headphones bring it out.")
            }
        }
        .scrollContentBackground(.hidden)
    }

    /// The key's switch: the chords' on the metronome, the drill's on an exercise with a drill that marks a
    /// key, and none on one without.
    @ViewBuilder private var follow: some View {
        if !onExercise {
            Toggle("Follow the chords' key",
                   isOn: Binding(get: { settings.followsChords }, set: { engine.setDroneFollowsChords($0) }))
                .tint(tint)
        } else if drone.drillKey != nil {
            Toggle("Follow the drill's key",
                   isOn: Binding(get: { settings.followsDrill }, set: { engine.setDroneFollowsDrill($0) }))
                .tint(tint)
        }
    }

    private var keyLine: String {
        guard onExercise else {
            return settings.followsChords ? "One key for the band: changing it here moves the chords to it too."
                                          : "The drone keeps a key of its own."
        }
        guard drone.drillKey != nil else {
            return "This drill doesn't mark a key, so the drone keeps one of its own."
        }
        guard settings.followsDrill else { return "The drone keeps a key of its own." }
        return "From the drill: \(DroneSettings.keyName(pitchClass: drone.playedKey)). Move it to another key "
            + "in Edit shape and the drone goes with it."
    }

    private var keys: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
            ForEach(0..<12, id: \.self) { pitchClass in
                let chosen = drone.playedKey == pitchClass
                Button {
                    engine.setDroneKey(pitchClass)
                    haptic(.light)
                } label: {
                    // One line, shrunk to fit: at the largest text sizes a sixth of the row is narrower
                    // than *D♭*, which otherwise broke the flat onto a line of its own.
                    Text(DroneSettings.keyName(pitchClass: pitchClass))
                        .font(.futura(.subheadline))
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                        .foregroundStyle(chosen ? PocketColor.background : PocketColor.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 10)
                            .fill(chosen ? tint : engine.bandHost.cardWash))
                }
                .buttonStyle(KeyCellStyle())
                // While the drone holds the drill's key the others fade, and the one it plays stays as
                // clear as ever: faded with them, it was the hardest key on the page to read.
                .opacity(holdsTheDrillsKey && !chosen ? 0.45 : 1)
                .accessibilityLabel("Key of \(DroneSettings.keyName(pitchClass: pitchClass))")
                .accessibilityAddTraits(chosen ? [.isSelected] : [])
            }
        }
        // The drill's key, shown and not set here while the drone follows it: a tap, even on the key it
        // plays, would quietly set the drone's own key.
        .disabled(holdsTheDrillsKey)
        .padding(.vertical, 4)
    }

    private func picker<Choice: Hashable>(_ title: String, _ choices: [Choice],
                                          _ path: WritableKeyPath<DroneSettings, Choice>,
                                          label: KeyPath<Choice, String>) -> some View {
        Picker(title, selection: Binding(get: { settings[keyPath: path] },
                                         set: { choice in drone.change { $0[keyPath: path] = choice } })) {
            ForEach(choices, id: \.self) { Text($0[keyPath: label]).tag($0) }
        }
        .pickerStyle(.segmented)
    }
}

/// A key's cell: it dims a moment while pressed, and nothing more. `.plain` also fades a disabled
/// button's label, which faded the key the drone plays along with the keys it can't be set to.
private struct KeyCellStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.6 : 1)
    }
}
