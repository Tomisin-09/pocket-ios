import SwiftData
import SwiftUI

/// **The Chords page** (ADR 0358 D1, D2, D5, D8): the loop as a strip of bars, each with its chord.
/// Tapping a bar opens the picker under the strip. Under the bars sit Bars, *Start from* and Key, which
/// moves the chords with it, then the sound and the rhythm (ADR 0362). Every change is heard from the
/// next downbeat.
///
/// The page's panels take turns under the strip: the controls, the picker, the *Start from* list or
/// the keys. The band sheet is full height (D8), so they have the room.
struct BandChordsPage: View {

    enum Panel: Equatable {
        case controls
        case picker(bar: Int)
        case startFrom
        case key
    }

    let engine: StandaloneMetronomeEngine
    let chords: MetronomeChords

    @State private var panel: Panel = .controls
    /// Said under the strip after *Start from* fills only the first 64 bars.
    @State private var notice: String?
    /// The bars as they were before **Clear**, while Undo can bring them back: until a bar is given a chord.
    @State private var cleared: ChordLoop?
    /// The progressions the player wrote, newest first, as *Use a progression* lists them (ADR 0218 D10).
    @Query(sort: \SavedProgression.createdAt, order: .reverse) private var saved: [SavedProgression]

    private var settings: ChordsSettings { chords.settings }
    private var loop: ChordLoop { settings.loop }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                power
                BandChordsStrip(loop: loop, selected: selectedBar, clear: clearBars) { bar in open(.picker(bar: bar)) }
                if let notice {
                    Text(notice)
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                if let cleared, !loop.hasChords { undoClear(cleared) }
                #if DEBUG
                BandChordsReadings(chords: chords)
                #endif
                switch panel {
                case .controls: controls
                case .picker(let bar):
                    BandChordPicker(chords: chords, bar: bar, beatsPerBar: engine.timeSignature.beats,
                                    move: { open(.picker(bar: $0)) }, done: { open(.controls) })
                case .startFrom: startFrom
                case .key: keys
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
        }
        .onChange(of: loop.hasChords) { _, has in if has { cleared = nil } }
    }

    // MARK: - Clear

    private func clearBars() {
        cleared = loop
        notice = nil
        chords.change { $0.loop.clear() }
        haptic(.light)
    }

    private func undoClear(_ before: ChordLoop) -> some View {
        HStack {
            Text("Every bar is empty: tap one to give it a chord.")
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
            Spacer(minLength: 8)
            Button("Undo") {
                chords.change { $0.loop = before }
                cleared = nil
            }
            .font(.futura(.body, weight: .bold))
            .tint(PocketColor.metronome)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
            .accessibilityIdentifier("chordsUndoClear")
        }
    }

    private var selectedBar: Int? {
        if case .picker(let bar) = panel { return bar }
        return nil
    }

    private func open(_ next: Panel) {
        if next != .controls { notice = nil }
        panel = next
    }

    // MARK: - On or off

    /// The switch, with when the chords come in behind an ⓘ beside its name: the page is full of
    /// controls, and that's read once.
    private var power: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 0) {
                Text("Play chords")
                    .font(.futura(.body))
                    .accessibilityHidden(true)
                InfoPopoverButton(subject: "Play chords",
                                  info: "Comes in at the next downbeat, and plays on when the click drops out.")
                Spacer(minLength: 8)
                Toggle("Play chords", isOn: Binding(get: { settings.isOn },
                                                    set: { isOn in chords.change { $0.isOn = isOn } }))
                    .labelsHidden()
                    .tint(PocketColor.metronome)
            }
            if settings.isOn && !chords.isLoaded {
                Text(settings.loop.sound == .guitar ? "Getting the guitar ready…" : "Getting the keys ready…")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        }
    }

    // MARK: - The controls under the bars

    private var controls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Tap a bar to change its chord.")
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
            row("Bars") {
                BandChordStepper(value: "\(loop.bars.count)", less: "One bar fewer", more: "One bar more",
                                 range: 1...ChordLoop.mostBars, current: loop.bars.count) { change in
                    chords.change { $0.loop.setBarCount($0.loop.bars.count + change) }
                }
            }
            HStack(spacing: 10) {
                Button { open(.startFrom) } label: {
                    rowLabel("Start from") { Image(systemName: "chevron.right") }
                }
                .buttonStyle(.plain)
                Button { open(.key) } label: {
                    rowLabel("Key") {
                        HStack(spacing: 6) {
                            Text(DroneSettings.keyName(pitchClass: loop.key))
                            Image(systemName: "chevron.down")
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Key, \(DroneSettings.keyName(pitchClass: loop.key))")
            }
            BandChordsRhythm(engine: engine, chords: chords)
        }
    }

    // MARK: - Start from

    private var startFrom: some View {
        VStack(alignment: .leading, spacing: 8) {
            panelHeader("START FROM", action: "Cancel")
            Text("Fills every bar. Yours open in the key you wrote them in.")
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
            if !saved.isEmpty {
                listHeader("Your progressions")
                ForEach(saved) { progression in
                    listRow(title: progression.name, detail: writtenIn(progression)) {
                        fill(progression.steps, tonic: progression.payload.tonic)
                    }
                }
            }
            listHeader("Built in")
            ForEach(ProgressionTemplate.catalog) { template in
                listRow(title: template.displayTitle, detail: template.loopDetail) {
                    fill(template.steps, tonic: nil)
                }
            }
        }
    }

    private func writtenIn(_ progression: SavedProgression) -> String {
        let steps = progression.steps
        guard let tonic = progression.payload.tonic else { return steps.numerals }
        let key = ProgressionKey(tonic: tonic, isMinor: steps.readsAsMinor)
        return steps.numerals + " · written in " + key.label(preference: AppSettings.accidentalPreference)
    }

    private func fill(_ steps: [ProgressionStep], tonic: Int?) {
        var cut = false
        chords.change(restart: true) { settings in
            cut = settings.loop.fill(from: steps, tonic: tonic, preference: AppSettings.accidentalPreference)
        }
        haptic(.light)
        open(.controls)
        notice = cut ? "Only the first \(ChordLoop.mostBars) bars fit." : nil
    }

    // MARK: - Key

    private var keys: some View {
        VStack(alignment: .leading, spacing: 10) {
            panelHeader("KEY", action: "Done")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
                ForEach(0..<12, id: \.self) { pitchClass in
                    BandChordChip(label: DroneSettings.keyName(pitchClass: pitchClass), isOn: loop.key == pitchClass,
                                  fills: true) {
                        chords.change { $0.loop.setKey(pitchClass, preference: AppSettings.accidentalPreference) }
                    }
                    .accessibilityLabel("Key of \(DroneSettings.keyName(pitchClass: pitchClass))")
                }
            }
            Text(engine.drone?.settings.followsChords == true
                 ? "Your chords move to the key you pick, and the drone holds its note."
                 : "Your chords move to the key you pick.")
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
        }
    }
}

// MARK: - Pieces

extension BandChordsPage {
    private func panelHeader(_ title: String, action: String) -> some View {
        HStack {
            Text(title)
                .font(.futura(.footnote, weight: .bold))
                .tracking(2)
                .foregroundStyle(PocketColor.textSecondary)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button(action) { open(.controls) }
                .font(.futura(.body, weight: .bold))
                .tint(PocketColor.metronome)
                .frame(minHeight: 44)
                .accessibilityIdentifier("chordsPanelClose")
        }
    }

    private func listHeader(_ title: String) -> some View {
        Text(title)
            .font(.futura(.subheadline, weight: .bold))
            .foregroundStyle(PocketColor.textPrimary)
            .padding(.top, 6)
            .accessibilityAddTraits(.isHeader)
    }

    private func listRow(title: String, detail: String, pick: @escaping () -> Void) -> some View {
        Button(action: pick) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.futura(.body))
                    .foregroundStyle(PocketColor.textPrimary)
                Text(detail)
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .padding(.horizontal, 14)
            .background(RoundedRectangle(cornerRadius: 12).fill(PocketColor.metronomeCardWash))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func row<Trailing: View>(_ title: String, @ViewBuilder trailing: () -> Trailing) -> some View {
        rowLabel(title, trailing: trailing)
    }

    private func rowLabel<Trailing: View>(_ title: String, @ViewBuilder trailing: () -> Trailing) -> some View {
        HStack {
            Text(title)
                .font(.futura(.body))
            Spacer(minLength: 8)
            trailing()
                .font(.futura(.body))
        }
        .foregroundStyle(PocketColor.textPrimary)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(RoundedRectangle(cornerRadius: 12).fill(PocketColor.metronomeCardWash))
        .contentShape(Rectangle())
    }
}

/// − and + for Bars, with the count between them.
struct BandChordStepper: View {
    let value: String
    let less: String
    let more: String
    let range: ClosedRange<Int>
    let current: Int
    let step: (Int) -> Void

    var body: some View {
        HStack(spacing: 0) {
            // A plain button answers only where its label draws: the minus alone is a hairline.
            Button { step(-1); haptic(.light) } label: {
                Image(systemName: "minus").frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .disabled(current <= range.lowerBound)
            .accessibilityLabel(less)
            // The value never breaks: *beat 3* on two lines reads as two things (ADR 0372).
            Text(value)
                .font(.pocketMono(.body))
                .lineLimit(1)
                .fixedSize()
                .frame(minWidth: 28)
                .accessibilityHidden(true)
            Button { step(1); haptic(.light) } label: {
                Image(systemName: "plus").frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .disabled(current >= range.upperBound)
            .accessibilityLabel(more)
            .accessibilityValue(value)
        }
        .buttonStyle(.plain)
        .foregroundStyle(PocketColor.metronome)
    }
}

/// A choice drawn as a chip: the rhythms, the keys and the chord types.
struct BandChordChip: View {
    let label: String
    let isOn: Bool
    var fills = false
    let pick: () -> Void

    var body: some View {
        Button {
            pick()
            haptic(.light)
        } label: {
            Text(label)
                .font(.futura(.subheadline))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(isOn ? PocketColor.background : PocketColor.textPrimary)
                .padding(.horizontal, fills ? 0 : 12)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 12)
                    .fill(isOn ? PocketColor.metronome : PocketColor.metronomeCardWash))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? [.isSelected] : [])
    }
}

#if DEBUG
/// The keys' readings while they play, for a phone pass with the screen off (`docs/audio-gotchas.md`):
/// strikes this play, how many were placed late, the slice the phone last asked for, the look-ahead
/// that called for and the most it reached this play (with the screen off). Under them the fills
/// (`FillProbe`): the longest wait between two, the most the render head jumped, the click's clock against
/// the engine's, and the latest late strikes with what their fills saw. Debug builds only.
struct BandChordsReadings: View {
    let chords: MetronomeChords

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { _ in
            let readings = chords.readings
            let rate = chords.voice.sampleRate
            let milliseconds = { (frames: Int64) in Int((Double(frames) / rate * 1_000).rounded()) }
            VStack(alignment: .leading, spacing: 2) {
                Text("Debug · late \(readings.late) of \(readings.strikes) strikes · slice \(readings.latestSlice)"
                     + " · look-ahead \(milliseconds(readings.horizon)) ms,"
                     + " most \(milliseconds(readings.mostHorizon)) ms")
                Text(Self.fills(readings.probe))
                ForEach(Array(readings.probe.late.enumerated()), id: \.offset) { _, late in
                    Text(Self.line(late))
                }
            }
            .font(.pocketMono(.caption2))
            .foregroundStyle(PocketColor.textSecondary)
        }
    }

    private static func fills(_ probe: FillProbe.Readings) -> String {
        let drift = probe.drift.map { "\($0.lowerBound) to \($0.upperBound)" } ?? "none"
        let ahead = probe.chordsAhead.map { "\($0.lowerBound) to \($0.upperBound) ms" } ?? "none"
        let waking = String(format: "%d ms at %.2f s", probe.longestWaitWaking,
                            Double(probe.longestWaitWakingAfter) / 1_000)
        return "Fills · longest wait \(probe.longestWait) ms, waking \(waking)"
            + " · most idle \(probe.longestIdle), lock \(probe.longestLockWait), click \(probe.longestClick),"
            + " band \(probe.longestBand) ms · jump \(probe.largestJump) ms · drift \(drift) · chords ahead \(ahead)"
    }

    private static func line(_ late: FillProbe.Late) -> String {
        let since = late.since.map {
            String(format: "%.2f s after %@", Double($0.milliseconds) / 1_000, $0.woke ? "waking" : "sleeping")
        } ?? "before sleeping"
        return "Late \(late.howLate) ms, \(since) · wait \(late.wait) ms (idle \(late.idle), lock \(late.lockWait)),"
            + " head moved \(late.moved) ms, slice \(late.slice) ms"
    }
}
#endif
