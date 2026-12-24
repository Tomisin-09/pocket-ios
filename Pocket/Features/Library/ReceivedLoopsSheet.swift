import SwiftUI

/// **Add these loops?** (ADR 0395 D1): a song somebody sent that the player already has. Its loops and markers can go
/// on the player's own song, where the recording already is, or it can be a separate song as it always was.
///
/// Nothing is written here. The host owns the store, as it does for everything else that arrives.
struct ReceivedLoopsSheet: View {
    let received: ReceivedSong
    /// What it's called if it lands as a separate song.
    let separateTitle: String
    let onAddTo: (OwnSong) -> Void
    let onAddSeparately: () -> Void

    @State private var songs: [OwnSong]
    /// Which of the player's songs they go on. `nil` is a separate song.
    @State private var choice: OwnSong.ID?
    @State private var liningUp = false
    /// The sheet takes a moment to go, and a second tap on **Add** would put them all on twice.
    @State private var added = false
    @Environment(\.dismiss) private var dismiss

    /// - Parameter songs: the player's songs this could be, likeliest first. Never empty.
    init(received: ReceivedSong, songs: [OwnSong], separateTitle: String,
         onAddTo: @escaping (OwnSong) -> Void, onAddSeparately: @escaping () -> Void) {
        self.received = received
        self.separateTitle = separateTitle
        self.onAddTo = onAddTo
        self.onAddSeparately = onAddSeparately
        _songs = State(initialValue: songs)
        // Loops on the wrong song cost more than a tap, so a guess never starts picked.
        _choice = State(initialValue: songs.first.flatMap { $0.isSure ? $0.id : nil })
    }

    var body: some View {
        NavigationStack {
            Form {
                whereSection
                partsSection("Loops", loops)
                partsSection("Markers", markers)
                Section {
                    Text(footnote)
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                        .listRowBackground(Color.clear)
                }
            }
            .scrollContentBackground(.hidden)
            .background(PocketColor.background.ignoresSafeArea())
            .sheetTitle(loops.isEmpty ? "Add these markers?" : "Add these loops?")
            .navigationDestination(isPresented: $liningUp) {
                if let index { LineUpView(song: songs[index].song, plan: $songs[index].plan, onAdd: add) }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if plan?.needsLineUp ?? false {
                        Button("Next") { liningUp = true }.disabled(!canGoOn)
                    } else {
                        Button("Add", action: add).disabled(!canGoOn)
                    }
                }
            }
        }
        .tint(PocketColor.library)
    }

    private var index: Int? { songs.firstIndex { $0.id == choice } }
    private var plan: LoopsOntoSong? { index.map { songs[$0].plan } }
    private var canGoOn: Bool { plan.map { !$0.picked.isEmpty } ?? true }

    private func add() {
        guard !added else { return }
        added = true
        if let index { onAddTo(songs[index]) } else { onAddSeparately() }
        dismiss()
    }

    // MARK: - Where they go

    private var whereSection: some View {
        Section {
            ForEach(songs) { mine in
                card("Put them on my \(mine.song.title)", detail(of: mine), picks: mine.id)
            }
            card("Add as a separate song", "It goes beside yours, as \(separateTitle).", picks: nil)
        } header: {
            VStack(alignment: .leading, spacing: 4) {
                Text(received.displayTitle)
                    .font(.futura(.title3, weight: .semibold))
                    .foregroundStyle(PocketColor.textPrimary)
                Text(haveLine)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            // The sender's words, so never in the capitals an older iOS gives a header.
            .textCase(nil)
            .padding(.bottom, 6)
        }
    }

    private func card(_ title: String, _ detail: String, picks id: OwnSong.ID?) -> some View {
        ChoiceCard(title: title, detail: detail, isPicked: choice == id) { choice = id }
            .listRowInsets(EdgeInsets(top: 6, leading: 0, bottom: 6, trailing: 0))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }

    /// *Jack Trader. You already have this song.*
    private var haveLine: String {
        let artist = received.record.artist.trimmingCharacters(in: .whitespacesAndNewlines)
        let have = switch (songs.count, songs.first) {
        case (1, .some(let mine)) where !mine.isSure: "You have a song called \(mine.song.title)."
        case (0...1, _): "You already have this song."
        default: "You have \(songs.count) songs this could be."
        }
        return artist.isEmpty ? have : "\(artist). \(have)"
    }

    /// With several to choose from, what tells them apart.
    private func detail(of mine: OwnSong) -> String {
        guard songs.count > 1 else { return Self.staysAsItIs }
        let count = mine.plan.mine.loops.count
        return [mine.song.artist, timecode(mine.song.duration), count == 1 ? "1 loop" : "\(count) loops"]
            .filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private static let staysAsItIs = "Your own loops, markers and practice stay as they are."

    // MARK: - What's in it

    /// The sender's, at the places they have them.
    private var loops: [LoopsOntoSong.Part] {
        received.record.loops.map { loop in
            let length = received.record.duration
            return .init(uid: loop.uid, name: loop.name, start: loop.start * length, end: loop.end * length,
                         colorIndex: loop.colorIndex, customColorHex: loop.customColorHex)
        }
    }
    private var markers: [LoopsOntoSong.Part] {
        received.record.markers.map { .init(uid: $0.uid, name: $0.label, start: $0.seconds) }
    }

    /// Ticks while one of the player's songs is picked. A separate song takes everything, so there's nothing to tick.
    @ViewBuilder
    private func partsSection(_ title: String, _ parts: [LoopsOntoSong.Part]) -> some View {
        if !parts.isEmpty {
            Section(title) {
                // By place, not by id: a file can name one id twice.
                ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                    row(part, among: parts)
                        .listRowBackground(PocketColor.background)
                }
            }
        }
    }

    @ViewBuilder
    private func row(_ part: LoopsOntoSong.Part, among parts: [LoopsOntoSong.Part]) -> some View {
        let line = PartRow(part: part, color: LoopColor.color(for: part, among: parts), note: note(on: part),
                           showsTime: part.end == nil || received.record.duration > 0)
        if let index {
            let isPicked = songs[index].plan.picked.contains(part.uid)
            Button {
                songs[index].plan.toggle(part.uid)
            } label: {
                HStack(spacing: 12) {
                    line
                    Image(systemName: isPicked ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isPicked ? PocketColor.library : PocketColor.textSecondary)
                        .imageScale(.large)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!songs[index].plan.canPick(part.uid))
            .accessibilityAddTraits(isPicked ? .isSelected : [])
        } else {
            line
        }
    }

    private func note(on part: LoopsOntoSong.Part) -> String? {
        guard let plan else { return nil }
        if !plan.canPick(part.uid) { return "Past the end of your recording" }
        return plan.alreadyMine.contains(part.uid) ? "You have this one" : nil
    }

    /// Who it's from, and what the choice above means for what's in it.
    private var footnote: String {
        let from = ReceivedProvenance.shortLine(senderName: received.senderName, appVersion: received.appVersion,
                                                exportedAt: received.exportedAt)
        guard let plan else { return "\(from) \(ReceivedSongPreviewSheet.comesWithoutAudio)" }
        let hasAll = plan.alreadyMine.count == plan.sent.loops.count + plan.sent.markers.count
        let ticks = hasAll ? "You already have all of these." : "Untick anything you don’t want."
        return songs.count > 1 ? "\(from) \(ticks) \(Self.staysAsItIs)" : "\(from) \(ticks)"
    }
}

/// One of two or three ways to go, as a card: a ring that fills, what it does, and what that means.
private struct ChoiceCard: View {
    let title: String
    let detail: String
    let isPicked: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: isPicked ? "checkmark.circle.fill" : "circle")
                    .font(.system(.title3))
                    .foregroundStyle(isPicked ? PocketColor.library : PocketColor.textSecondary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.futura(.body))
                        .foregroundStyle(PocketColor.textPrimary)
                    Text(detail)
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(PocketColor.surfaceStandard))
            .overlay {
                if isPicked {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(PocketColor.library, lineWidth: 1.5)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }
}

/// A loop or a marker on one line: its colour, its name, and where it is on the recording.
struct PartRow: View {
    let part: LoopsOntoSong.Part
    let color: Color
    var note: String?
    var showsTime = true
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 12))
        HStack(spacing: 12) {
            Circle().fill(color).frame(width: 10, height: 10).accessibilityHidden(true)
            layout {
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.futura(.body))
                        .foregroundStyle(PocketColor.textPrimary)
                    if let note {
                        Text(note)
                            .font(.futura(.footnote))
                            .foregroundStyle(PocketColor.textSecondary)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                if showsTime {
                    Text(time)
                        .font(.pocketMono(.subheadline))
                        .foregroundStyle(PocketColor.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(typeSize.isAccessibilitySize ? 0.5 : 1)
                        .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: true)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var name: String { part.name.isEmpty ? (part.end == nil ? "Marker" : "Loop") : part.name }
    private var time: String {
        part.end.map { "\(timecode(part.start))–\(timecode($0))" } ?? timecode(part.start)
    }
}

extension LoopColor {
    /// The colour of a loop that isn't a loop here yet, by the rule the player's own follow. A marker is a pin's
    /// colour.
    static func color(for part: LoopsOntoSong.Part, among parts: [LoopsOntoSong.Part]) -> Color {
        guard part.end != nil else { return PocketColor.pin }
        if let hex = part.customColorHex, let custom = HexColor.color(from: hex) { return custom }
        let loops = parts.compactMap { other in
            other.end.map { LoopLanes.Interval(id: other.uid, start: other.start, end: $0) }
        }
        return PocketColor.loopPalette[LoopColors.resolvedSlot(override: part.colorIndex, for: part.uid, among: loops,
                                                               paletteCount: PocketColor.loopPalette.count)]
    }
}

#Preview("Add these loops?") {
    let sent = Song.sample(), mine = Song.sample()
    mine.duration += 3
    let received = ReceivedSong(record: SharedSongBuilder.record(sent), senderName: "Ade", appVersion: "1.8 (20)",
                                exportedAt: .now)
    return ReceivedLoopsSheet(received: received, songs: ReceivedSongBuilder.ownSongs(for: received, in: [mine]),
                              separateTitle: "Slow Bend - Ade copy", onAddTo: { _ in }, onAddSeparately: {})
        .preferredColorScheme(.dark)
}
