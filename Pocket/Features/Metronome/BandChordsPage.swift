import SwiftData
import SwiftUI

/// **The Chords page** (ADR 0358 D1, D2, D5, D8): the loop as a strip of bars, each with its chord.
/// Tapping a bar opens the picker under the strip. Under the bars sit Bars, *Start from* and Key, which
/// moves the chords with it, then the sound and the rhythm (ADR 0362). Playing, every change is heard from
/// the next downbeat. Stopped, a chord, a sound or a rhythm is heard as it's tapped, and **Listen** plays the
/// loop once through (ADR 0430 D4).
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
    let previews: BandPreviewPlayer
    /// The tempo *Listen* and the rhythms are heard at: the metronome's, or an exercise's.
    let bpm: Int

    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var panel: Panel = .controls
    /// Said under the strip after *Start from* fills only the first 64 bars.
    @State private var notice: String?
    /// The bars as they were before **Clear**, while Undo can bring them back: until a bar is given a chord.
    @State private var cleared: ChordLoop?
    /// The progressions the player wrote, newest first, as *Use a progression* lists them (ADR 0218 D10).
    @Query(sort: \SavedProgression.createdAt, order: .reverse) private var saved: [SavedProgression]
    @Environment(\.bandTint) private var tint
    @Environment(\.bandCardWash) private var wash

    private var settings: ChordsSettings { chords.settings }
    /// What plays: the drill's chords while an exercise follows them (ADR 0369 D1), the loop otherwise.
    private var loop: ChordLoop { chords.playedLoop }
    private var following: Bool { chords.followsDrillChords }

    var body: some View {
        ScrollViewReader { reader in
            // Back from a panel, up to the bars it changed and **Listen** over them: a panel can be longer than the page.
            page.onChange(of: panel) { _, now in
                guard now == .controls else { return }
                withAnimation { reader.scrollTo(Self.top, anchor: .top) }
            }
        }
    }

    private static let top = "chordsPage"

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                power
                BandChordsDrillFollow(engine: engine, chords: chords)
                BandChordsStrip(loop: loop, selected: selectedBar, heard: heardBar, fromTheDrill: following,
                                clear: clearBars, tap: openPicker) { listen }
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
                    BandChordPicker(engine: engine, chords: chords, previews: previews, bar: bar,
                                    move: openPicker, done: { open(.controls) })
                case .startFrom: startFrom
                case .key: keys
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            .id(Self.top)
        }
        .scrollsPastItsButtons()
        .onChange(of: loop.hasChords) { _, has in if has { cleared = nil } }
        // A key, a bar more or *Start from*: what's sounding isn't these chords any more. A chord picked is heard already.
        .onChange(of: loop.bars) { _, _ in if previews.subject != .chord { previews.stop() } }
        // The drill's chords aren't changed here (ADR 0369 D3): following them closes a panel left open.
        .onChange(of: following) { _, _ in open(.controls) }
    }

    // MARK: - Listen

    /// **Listen**, for the loop once through. Playing, the metronome is what's heard.
    @ViewBuilder private var listen: some View {
        if !engine.isPlaying, loop.hasChords {
            let isSounding = previews.subject == .loop
            BandListenButton(what: "the chords", isSounding: isSounding) {
                previews.hear(isSounding ? nil : .loop(loop, in: engine.feel, bpm: bpm), under: engine)
            }
        }
    }

    /// The bar being heard, from *Listen* or a tap, or with the metronome.
    private var heardBar: Int? {
        guard engine.isPlaying else { return previews.bar }
        return settings.isOn ? engine.stage.loopBar?.bar : nil
    }

    /// Change a bar's chord, and hear what's in it now.
    private func openPicker(bar: Int) {
        open(.picker(bar: bar))
        previews.hear(.bar(bar, of: loop, in: engine.feel), under: engine)
    }

    // MARK: - Clear

    private func clearBars() {
        previews.stop()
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
            .buttonStyle(.borderlessInSheet)
            .font(.futura(.body, weight: .bold))
            .tint(tint)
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
            HStack(spacing: typeSize.isAccessibilitySize ? 10 : 0) {
                Text("Play chords")
                    .font(.futura(.body))
                    .accessibilityHidden(true)
                InfoPopoverButton(subject: "Play chords",
                                  info: engine.bandHost == .exercise
                                      ? "Comes in on bar 1, after the count-in, and keeps the drill's bars."
                                      : "Comes in at the next downbeat, and plays on when the click drops out.")
                Spacer(minLength: 8)
                Toggle("Play chords", isOn: Binding(get: { settings.isOn },
                                                    set: { isOn in chords.change { $0.isOn = isOn } }))
                    .labelsHidden()
                    .tint(tint)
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
            if !following { loopControls }
            BandChordsRhythm(engine: engine, chords: chords, previews: previews, bpm: bpm)
        }
    }

    /// Bars, *Start from* and Key, for a loop of its own: hidden while the drill's chords play (ADR 0369 D3).
    @ViewBuilder private var loopControls: some View {
        Text(loop.bars.count == 1 ? "Tap the bar to change its chord. It goes round and round."
             : "Tap a bar to change its chord. After the last, they go round again.")
            .font(.futura(.footnote))
            .foregroundStyle(PocketColor.textSecondary)
        row("Bars") {
            BandChordStepper(value: "\(loop.bars.count)", less: "One bar fewer", more: "One bar more",
                             range: 1...ChordLoop.mostBars, current: loop.bars.count) { change in
                chords.change { $0.loop.setBarCount($0.loop.bars.count + change) }
            }
        }
        // One above the other at the largest text sizes, where *Key* broke in two and its letter was cut.
        let pair = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 10))
            : AnyLayout(HStackLayout(spacing: 10))
        pair {
            Button { open(.startFrom) } label: {
                rowLabel("Start from") { Image(systemName: "chevron.right") }
            }
            .buttonStyle(.plainInSheet)
            if let key = chords.drillKey {
                BandChordsDrillKey(key: key)
            } else {
                Button { open(.key) } label: {
                    rowLabel("Key") {
                        HStack(spacing: 6) {
                            Text(DroneSettings.keyName(pitchClass: loop.key))
                            Image(systemName: "chevron.down")
                        }
                    }
                }
                .buttonStyle(.plainInSheet)
                .accessibilityLabel("Key, \(DroneSettings.keyName(pitchClass: loop.key))")
            }
        }
        if let key = chords.drillKey {
            Text(BandChordsDrillKey.line(key: key))
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Start from

    private var startFrom: some View {
        VStack(alignment: .leading, spacing: 8) {
            panelHeader("START FROM", action: "Cancel")
            Text(chords.drillKey == nil ? "Fills every bar. Yours open in the key you wrote them in."
                 : "Fills every bar, in the drill's key.")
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
            Text(engine.bandHost == .metronome && engine.drone?.settings.followsChords == true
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
                .buttonStyle(.borderlessInSheet)
                .font(.futura(.body, weight: .bold))
                .tint(tint)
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
            .multilineTextAlignment(.leading)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .padding(.horizontal, 14)
            .background(RoundedRectangle(cornerRadius: 12).fill(wash))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plainInSheet)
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
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(RoundedRectangle(cornerRadius: 12).fill(wash))
        .contentShape(Rectangle())
    }
}
