import SwiftUI

/// **The band** (ADR 0353 D5): one sheet with a page per part. Mix, Click and Drone now; Groove and
/// Chords join with their slices.
///
/// Half height, and the screen behind it isn't dimmed (`presentationBackgroundInteraction`), so the
/// beat row and the tempo stay in reach above it and the click plays on while the drone is changed.
/// It covers TAP and Start; Done brings them back. Pulled up, it's the full screen.
struct MetronomeBandSheet: View {

    enum Page: String, CaseIterable, Identifiable {
        case mix, click, drone

        var id: String { rawValue }

        var title: String {
            switch self {
            case .mix: "Mix"
            case .click: "Click"
            case .drone: "Drone"
            }
        }
    }

    let engine: StandaloneMetronomeEngine
    let drone: MetronomeDrone
    @State private var page: Page
    @Environment(\.dismiss) private var dismiss

    init(engine: StandaloneMetronomeEngine, drone: MetronomeDrone, page: Page) {
        self.engine = engine
        self.drone = drone
        _page = State(initialValue: page)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Part", selection: $page) {
                    ForEach(Page.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                switch page {
                case .mix: BandMixPage(engine: engine, drone: drone)
                case .click: BandClickPage(engine: engine)
                case .drone: BandDronePage(drone: drone)
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle("The band")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .tint(PocketColor.metronome)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackgroundInteraction(.enabled(upThrough: .medium))
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Mix

/// A fader and a power button for each part. Levels set the parts against each other; the phone's
/// volume sets the whole band.
private struct BandMixPage: View {
    let engine: StandaloneMetronomeEngine
    let drone: MetronomeDrone

    var body: some View {
        VStack(spacing: 12) {
            Text("Set each part against the others. Your phone's volume sets the whole band.")
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(alignment: .top, spacing: 8) {
                MixFader(name: "Click", level: engine.clickLevel, isOn: !engine.clickMuted,
                         set: engine.setClickLevel, toggle: { engine.setClickMuted(!engine.clickMuted) })
                MixFader(name: "Drone", level: drone.settings.level, isOn: drone.settings.isOn,
                         set: { level in drone.change { $0.level = level } },
                         toggle: { drone.change { $0.isOn.toggle() } })
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }
}

/// One part's level, as a vertical fader, with its power button and name under it.
private struct MixFader: View {
    let name: String
    let level: Float
    let isOn: Bool
    let set: (Float) -> Void
    let toggle: () -> Void

    private let height: CGFloat = 150
    private let thumb: CGFloat = 28
    private var percent: Int { Int((level * 100).rounded()) }

    var body: some View {
        VStack(spacing: 6) {
            Text("\(percent)%")
                .font(.pocketMono(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
            fader
            Button(action: toggle) {
                Image(systemName: "power")
                    .font(.futura(.caption, weight: .bold))
                    .foregroundStyle(isOn ? PocketColor.background : PocketColor.textSecondary)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(isOn ? PocketColor.metronome : .clear))
                    .overlay(Circle().strokeBorder(isOn ? .clear : PocketColor.textPrimary.opacity(0.35),
                                                   lineWidth: 1.5))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(name)
            .accessibilityValue(isOn ? "On" : "Off")
            .accessibilityAddTraits(.isToggle)
            Text(name)
                .font(.futura(.subheadline))
                .foregroundStyle(isOn ? PocketColor.textPrimary : PocketColor.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var fader: some View {
        let travel = height - thumb
        return ZStack(alignment: .bottom) {
            Capsule().fill(PocketColor.textPrimary.opacity(0.12)).frame(width: 6)
            Capsule()
                .fill(isOn ? PocketColor.metronome : PocketColor.textSecondary)
                .frame(width: 6, height: max(6, height * CGFloat(level)))
            Circle()
                .fill(Color.white)
                .overlay(Circle().strokeBorder(PocketColor.textPrimary.opacity(0.15), lineWidth: 1.5))
                .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                .frame(width: thumb, height: thumb)
                .offset(y: -travel * CGFloat(level))
        }
        .frame(width: 44, height: height)
        .opacity(isOn ? 1 : 0.4)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onChanged { value in
            set(Float(min(1, max(0, (travel + thumb / 2 - value.location.y) / travel))))
        })
        .accessibilityElement()
        .accessibilityLabel("\(name) level")
        .accessibilityValue("\(percent) percent")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: set(min(1, level + 0.05))
            case .decrement: set(max(0, level - 0.05))
            @unknown default: break
            }
        }
    }
}

// MARK: - Click

/// The click's sound: the same setting as Settings ▸ Sound & feel, a second door to it. Playing, a new
/// sound is heard from the next click; stopped, a tap plays two bars of it.
private struct BandClickPage: View {
    let engine: StandaloneMetronomeEngine

    var body: some View {
        List {
            MetronomeSoundSection(liveClick: engine)
            Section {
            } footer: {
                Text("Accents, subdivision and swing stay in Time & feel: they change the bar, not the sound.")
            }
        }
        .scrollContentBackground(.hidden)
    }
}

// MARK: - Drone

/// The drone (ADR 0352 D9, 0353 D5): on or off, its key, sound, voice and register. A change is heard
/// at the next downbeat.
private struct BandDronePage: View {
    let drone: MetronomeDrone

    private var settings: DroneSettings { drone.settings }

    var body: some View {
        List {
            Section {
                Toggle("Play a drone", isOn: Binding(get: { settings.isOn },
                                                     set: { isOn in drone.change { $0.isOn = isOn } }))
                    .tint(PocketColor.metronome)
            } footer: {
                Text("Comes in at the next downbeat, and plays on when the click drops out.")
            }
            Section("Key") {
                keys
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
                Text("A phone's speaker plays the low register quietly: headphones bring it out.")
            }
        }
        .scrollContentBackground(.hidden)
    }

    private var keys: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
            ForEach(0..<12, id: \.self) { pitchClass in
                let chosen = settings.pitchClass == pitchClass
                Button {
                    drone.change { $0.pitchClass = pitchClass }
                    haptic(.light)
                } label: {
                    Text(DroneSettings.keyName(pitchClass: pitchClass))
                        .font(.futura(.subheadline))
                        .foregroundStyle(chosen ? PocketColor.background : PocketColor.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 10)
                            .fill(chosen ? PocketColor.metronome : PocketColor.metronomeCardWash))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Key of \(DroneSettings.keyName(pitchClass: pitchClass))")
                .accessibilityAddTraits(chosen ? [.isSelected] : [])
            }
        }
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
