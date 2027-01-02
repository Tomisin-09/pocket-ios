#if DEBUG
import SwiftUI
import UniformTypeIdentifiers

/// **Settings ▸ Developer ▸ Audition recordings** (ADR 0327): hear the recording session's files on a
/// phone, in time against the metronome's click, with what each file measures beside it.
///
/// Debug-only, like everything behind the Developer row. It is for the day of the session: the test
/// batch is AirDropped to the phone, added here, and listened to before the rest is recorded.
struct SampleAuditionView: View {
    @MadeOnce private var model = SampleAuditionModel()
    @State private var picking = false
    @State private var confirmingRemove = false

    var body: some View {
        @Bindable var player = model.player
        Form {
            filesSection
            if !model.groups.isEmpty {
                Section {
                    Stepper("Tempo \(player.bpm) BPM", value: $player.bpm, in: 40...240, step: 5)
                    Picker("Rhythm", selection: $player.rhythm) {
                        ForEach(AuditionRhythm.allCases) { Text($0.label).tag($0) }
                    }
                    Toggle("Click", isOn: $player.clickOn)
                    LabeledContent("Recording level") {
                        Slider(value: $player.volume, in: 0...1)
                            .accessibilityLabel("Recording level")
                    }
                } header: {
                    Text("Play")
                } footer: {
                    Text("Play in time puts a group on the rhythm against the click: an accent plays the hard "
                         + "take, a beat the medium, a ghost the soft, and a missing level plays the nearest "
                         + "one there is. Tap a file to hear it alone.")
                }
            }
            ForEach(model.groups) { group in
                groupSection(group)
            }
            if !model.unreadable.isEmpty {
                Section("Couldn't read") {
                    ForEach(model.unreadable) { entry in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.id)
                            Text(entry.error ?? "").font(.footnote).foregroundStyle(PocketColor.dangerText)
                        }
                    }
                }
            }
        }
        .settingsScreen(title: "Audition recordings")
        .fileImporter(isPresented: $picking, allowedContentTypes: [.audio], allowsMultipleSelection: true) { result in
            guard case .success(let urls) = result else { return }
            Task { await model.add(urls) }
        }
        .alert("Remove every recording?", isPresented: $confirmingRemove) {
            Button("Remove", role: .destructive) { Task { await model.removeAll() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Only the copies here. The files you added them from stay where they are.")
        }
        .task { await model.reload() }
        .onDisappear { model.player.stop() }
    }

    private var filesSection: some View {
        Section {
            Button("Add recordings…") { picking = true }
                .accessibilityIdentifier("audition.add")
            if !model.groups.isEmpty || !model.unreadable.isEmpty {
                Button("Remove all", role: .destructive) { confirmingRemove = true }
            }
            if model.loading { ProgressView() }
            if let problem = model.problem {
                Text(problem).foregroundStyle(PocketColor.dangerText)
            }
        } header: {
            Text("Recordings")
        } footer: {
            Text("AirDrop the files to this device, where they land in Files ▸ Downloads, then add them "
                 + "here. They're copied in, so the originals can go. Name files as the brief does "
                 + "(kick_m_1, g3_m) and they group by drum or note.")
        }
    }

    private func groupSection(_ group: SampleGroup) -> some View {
        let playingThis = model.player.playing == .group(group.id)
        return Section {
            Button {
                if playingThis { model.player.stop() } else { model.player.play(group: group.id) }
            } label: {
                Label(playingThis ? "Stop" : "Play in time", systemImage: playingThis ? "stop.fill" : "play.fill")
            }
            .accessibilityIdentifier("audition.play.\(group.id)")
            ForEach(group.files, id: \.self) { file in
                if let entry = model.entries[file] { fileRow(entry) }
            }
        } header: {
            Text(group.title)
        }
    }

    private func fileRow(_ entry: SampleAuditionModel.Entry) -> some View {
        let playingThis = model.player.playing == .file(entry.id)
        return Button {
            if playingThis { model.player.stop() } else { model.player.playOnce(file: entry.id) }
        } label: {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(entry.id).foregroundStyle(PocketColor.textPrimary)
                    ForEach(AuditionReadout.lines(for: entry), id: \.self) { line in
                        Text(line).font(.footnote).foregroundStyle(PocketColor.textSecondary)
                    }
                    ForEach(AuditionReadout.warnings(for: entry), id: \.self) { warning in
                        Label(warning, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote)
                            .foregroundStyle(PocketColor.dangerText)
                    }
                }
                Spacer(minLength: 8)
                Image(systemName: playingThis ? "speaker.wave.2.fill" : "play.circle")
                    .foregroundStyle(PocketColor.textSecondary)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("audition.file.\(entry.id)")
        .accessibilityHint("Plays the file once, without the click.")
    }
}

/// The words a file row shows (ADR 0327). Pure, so the wording of a measurement can't drift from the
/// number it reports.
enum AuditionReadout {

    static func lines(for entry: SampleAuditionModel.Entry) -> [String] {
        var lines: [String] = []
        if let source = entry.source { lines.append(source.summary) }
        guard let analysis = entry.analysis, let onset = analysis.onset else { return lines }
        lines.append("Starts \(fixed(onset * 1000, 1)) ms · peak \(decibels(analysis.peakDecibels)) · "
                     + "body \(decibels(analysis.loudnessDecibels))")
        var length = "Lasts \(fixed(analysis.duration, 2)) s"
        if let ring = analysis.ring { length += " · rings \(fixed(ring, 2)) s" }
        lines.append(length)
        if let pitch = analysis.pitch, let cents = analysis.cents {
            lines.append("\(fixed(pitch, 1)) Hz · \(signed(cents, 1)) cents from \(entry.name.title)")
        }
        return lines
    }

    static func warnings(for entry: SampleAuditionModel.Entry) -> [String] {
        var warnings: [String] = []
        if !entry.name.isBriefName { warnings.append("Not a name the brief uses") }
        if let mismatches = entry.source?.briefMismatches, !mismatches.isEmpty {
            warnings.append("The brief asks for WAV, 44.1 kHz, 16-bit, mono: this is "
                            + mismatches.joined(separator: ", "))
        }
        for check in entry.checks { warnings.append(text(for: check)) }
        return warnings
    }

    static func text(for check: SampleAnalysis.Check) -> String {
        switch check {
        case .silent: "Silent"
        case .startsLate(let milliseconds): "Starts \(fixed(milliseconds, 1)) ms after the beat: trim to the attack"
        case .clipped(let samples): "Clipped: \(samples) samples at full scale"
        case .endsAbruptly(let level): "Ends while still sounding (\(decibels(level))): fade the last 0.1 s"
        case .outOfTune(let cents): "Out of tune by \(signed(cents, 1)) cents"
        case .pitchNotFound: "No clear pitch found"
        }
    }

    /// `value` to `digits` places with a true minus sign, and no sign on a value that rounds to zero
    /// (a peak a hair under full scale is *0.0 dB*, not *−0.0 dB*).
    static func fixed(_ value: Double, _ digits: Int) -> String {
        let text = String(format: "%.\(digits)f", value)
        guard text.hasPrefix("-") else { return text }
        let magnitude = String(text.dropFirst())
        return magnitude.contains(where: { $0 != "0" && $0 != "." }) ? "−" + magnitude : magnitude
    }

    static func signed(_ value: Double, _ digits: Int) -> String {
        (value >= 0 ? "+" : "") + fixed(value, digits)
    }

    static func decibels(_ value: Double) -> String {
        value.isFinite ? "\(fixed(value, 1)) dB" : "−∞ dB"
    }
}
#endif
