import SwiftUI

/// The loop's bars, four to a row, each with its chord or a dash where it's empty (ADR 0358 D1), and
/// **Clear** beside their count. Past three rows (the blues' twelve bars) the strip scrolls in place, so
/// the picker under it stays put, and it keeps the bar being changed in view. The drill's chords, followed on
/// an exercise (ADR 0369 D3), are shown and not changed here: no Clear, and the bars don't open the picker.
struct BandChordsStrip: View {
    let loop: ChordLoop
    let selected: Int?
    var fromTheDrill = false
    let clear: () -> Void
    let tap: (Int) -> Void
    @Environment(\.bandTint) private var tint
    @Environment(\.bandCardWash) private var wash

    private static let rowHeight: CGFloat = 56
    private static let spacing: CGFloat = 6
    /// The most bars shown without scrolling: three rows, now the band sheet is full height (D8).
    private static let shownWhole = 12
    /// Three rows and a glimpse of the fourth, so it shows there is more.
    private static let scrollingHeight: CGFloat = 3.4 * rowHeight + 3 * spacing

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .center, spacing: 8) {
                Text(heading)
                    .font(.futura(.footnote, weight: .bold))
                    .tracking(2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(PocketColor.textSecondary)
                Spacer(minLength: 0)
                if !fromTheDrill { clearButton }
            }
            if loop.bars.count > Self.shownWhole {
                ScrollViewReader { reader in
                    ScrollView { grid }
                        .frame(height: Self.scrollingHeight)
                        .onChange(of: selected) { _, bar in
                            guard let bar else { return }
                            withAnimation { reader.scrollTo(BarID(index: bar), anchor: .center) }
                        }
                }
            } else {
                grid
            }
        }
    }

    private var heading: String {
        let bars = loop.bars.count == 1 ? "1 BAR" : "\(loop.bars.count) BARS"
        return bars + (fromTheDrill ? ", FROM THE DRILL" : ", THEN AROUND AGAIN")
    }

    private var clearButton: some View {
        Button("Clear", action: clear)
            .font(.futura(.subheadline, weight: .bold))
            .tint(tint)
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
            .disabled(!loop.hasChords)
            .accessibilityHint("Empties every bar")
            .accessibilityIdentifier("chordsClear")
    }

    /// A bar's place in the strip, typed so it can't collide with another `Int` id.
    private struct BarID: Hashable { let index: Int }

    private var grid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Self.spacing), count: 4),
                  spacing: Self.spacing) {
            ForEach(Array(loop.bars.enumerated()), id: \.offset) { index, bar in
                let chosen = selected == index
                if fromTheDrill {
                    cell(index: index, bar: bar, chosen: false)
                        .id(BarID(index: index))
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Bar \(index + 1), \(bar.spoken)")
                        .accessibilityIdentifier("chordsBar\(index)")
                } else {
                    Button { tap(index) } label: { cell(index: index, bar: bar, chosen: chosen) }
                        .buttonStyle(.plain)
                        .id(BarID(index: index))
                        .accessibilityLabel("Bar \(index + 1), \(bar.spoken)")
                        .accessibilityHint("Changes its chord")
                        .accessibilityAddTraits(chosen ? [.isSelected] : [])
                        .accessibilityIdentifier("chordsBar\(index)")
                }
            }
        }
    }

    private func cell(index: Int, bar: LoopBar, chosen: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(index + 1)")
                .font(.pocketMono(.caption2))
                .foregroundStyle(chosen ? PocketColor.background.opacity(0.8) : PocketColor.textSecondary)
            Text(bar.name ?? "–")
                .font(.futura(.body, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(chosen ? PocketColor.background
                                 : bar.hasChord ? PocketColor.textPrimary : PocketColor.textSecondary)
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, minHeight: Self.rowHeight, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12).fill(chosen ? tint : wash))
        .contentShape(Rectangle())
    }
}

/// The picker for one bar's chord (ADR 0358 D1): the root, C to B, then ♭ ♮ ♯, then the type, the
/// twelve most played under *Common* and the other eleven under *More*, and **No chord**, which empties
/// the bar. An empty bar takes a root first. Previous and Next move through the bars without closing it,
/// so a song's chords go in one after another. A bar can be split in two, each half's chord picked here
/// (ADR 0372 D3).
struct BandChordPicker: View {

    enum TypePage: String, CaseIterable, Identifiable {
        case common, more

        var id: String { rawValue }
        var title: String { self == .common ? "Common" : "More" }
        var types: [ChordGrip.Quality] { self == .common ? BandChordPicker.common : BandChordPicker.more }
    }

    nonisolated static let common: [ChordGrip.Quality] = [.major, .minor, .dom7, .min7, .maj7, .min7flat5, .diminished,
                                              .sixth, .min6, .dom9, .sus4, .sus2]
    nonisolated static let more: [ChordGrip.Quality] = [.augmented, .fifth, .dim7, .minMaj7, .maj9, .min9, .dom13,
                                            .dom7flat9, .dom7sharp9, .dom7sharp5, .dom7alt]

    let chords: MetronomeChords
    let bar: Int
    /// The metronome's bar, which a split's beat is counted in (ADR 0372 D2).
    let beatsPerBar: Int
    let move: (Int) -> Void
    let done: () -> Void
    @Environment(\.bandTint) private var tint

    @State private var typePage: TypePage
    /// Which of a split bar's chords the picker changes: 0 the first, 1 the second (ADR 0372 D3).
    @State private var part = 0

    init(chords: MetronomeChords, bar: Int, beatsPerBar: Int, move: @escaping (Int) -> Void,
         done: @escaping () -> Void) {
        self.chords = chords
        self.bar = bar
        self.beatsPerBar = beatsPerBar
        self.move = move
        self.done = done
        let bars = chords.playedLoop.bars
        let quality = (bars.indices.contains(bar) ? bars[bar].chord?.quality : nil) ?? .major
        _typePage = State(initialValue: Self.common.contains(quality) ? .common : .more)
    }

    private var bars: [LoopBar] { chords.playedLoop.bars }
    private var current: LoopBar { bars.indices.contains(bar) ? bars[bar] : LoopBar() }
    /// The chord being changed: the bar's, or a split bar's second; `nil` while it's empty.
    private var chord: LoopChord? { part == 1 ? current.split?.chord : current.chord }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("BAR \(bar + 1)")
                    .font(.futura(.footnote, weight: .bold))
                    .tracking(2)
                    .foregroundStyle(PocketColor.textSecondary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text(chord?.name ?? "No chord")
                    .font(.futura(.title2, weight: .bold))
                    .foregroundStyle(chord == nil ? PocketColor.textSecondary : PocketColor.textPrimary)
            }
            BandChordSplitRow(bar: current, part: $part, beatsPerBar: beatsPerBar,
                              split: { chords.change { $0.loop.split(bar: bar, beatsPerBar: beatsPerBar) } },
                              join: { chords.change { $0.loop.join(bar: bar) } },
                              moveSecond: { change in
                                  let beat = (current.split?.beat ?? 1) + change
                                  chords.change { $0.loop.setSplitBeat(beat, atBar: bar, beatsPerBar: beatsPerBar) }
                              })
            roots
            Picker("Accidental", selection: Binding(get: { chord?.accidental ?? 0 }, set: { set(accidental: $0) })) {
                Text("♭").tag(-1).accessibilityLabel("Flat")
                Text("♮").tag(0).accessibilityLabel("Natural")
                Text("♯").tag(1).accessibilityLabel("Sharp")
            }
            .pickerStyle(.segmented)
            .disabled(chord == nil)
            Picker("Chord types", selection: $typePage) {
                ForEach(TypePage.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
                ForEach(typePage.types, id: \.self) { quality in
                    BandChordChip(label: quality == .major ? "maj" : quality.nameSuffix,
                                  isOn: chord?.quality == quality, fills: true) { set(quality: quality) }
                        .accessibilityLabel(quality.displayName)
                }
            }
            .disabled(chord == nil)
            .opacity(chord == nil ? 0.4 : 1)
            BandChordChip(label: "No chord", isOn: chord == nil) {
                chords.change { $0.loop.setChord(nil, atBar: bar, part: part) }
            }
            .accessibilityHint("The keys rest in this bar")
            HStack {
                Button { move(bar - 1) } label: { Label("Previous", systemImage: "chevron.left") }
                    .disabled(bar == 0)
                Spacer()
                Button("Done", action: done)
                    .buttonStyle(.borderedProminent)
                    .font(.futura(.body, weight: .bold))
                    .accessibilityIdentifier("chordsPickerDone")
                Spacer()
                Button { move(bar + 1) } label: {
                    HStack(spacing: 4) {
                        Text("Next")
                        Image(systemName: "chevron.right")
                    }
                }
                .disabled(bar >= bars.count - 1)
            }
            .font(.futura(.body))
            .tint(tint)
            .frame(minHeight: 44)
        }
        .onChange(of: bar) { _, new in
            part = 0
            guard bars.indices.contains(new), let quality = bars[new].chord?.quality else { return }
            typePage = Self.common.contains(quality) ? .common : .more
        }
    }

    private var roots: some View {
        HStack(spacing: 6) {
            ForEach(Array(LoopChord.letters.enumerated()), id: \.offset) { letter, name in
                BandChordChip(label: name, isOn: chord?.letter == letter, fills: true) { set(letter: letter) }
                    .accessibilityLabel("Root \(name)")
            }
        }
    }

    private func set(letter: Int? = nil, accidental: Int? = nil, quality: ChordGrip.Quality? = nil) {
        var next = chord ?? LoopChord(letter: 0)
        if let letter { next.letter = letter }
        if let accidental { next.accidental = accidental }
        if let quality { next.quality = quality }
        chords.change { $0.loop.setChord(next, atBar: bar, part: part) }
    }
}
