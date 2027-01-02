import SwiftUI

/// **Check they line up** (ADR 0395 D7): the sent loops over the player's own recording, which is longer or shorter
/// than the one they were made on. Play one, and move them all together until it starts where it should.
///
/// By ear, because nothing else can say. The two recordings are never in the same place: the sender's stays with them.
struct LineUpView: View {
    let song: Song
    @Binding var plan: LoopsOntoSong
    let onAdd: () -> Void

    @MadeOnce private var sound = LineUpSound()
    /// The loop the player tapped to hear. The first one until then.
    @State private var tapped: UUID?
    @State private var window: ClosedRange<TimeInterval>?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(plan.lineUpLine)
                    .font(.futura(.body))
                    .foregroundStyle(PocketColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                if let chosen {
                    LineUpWaveform(samples: song.amplitudes, duration: song.duration,
                                   window: window ?? LoopsOntoSong.window(around: chosen, in: song.duration),
                                   bands: bands)
                }
                moveControls
                playControl
                afterThis
            }
            .padding(20)
            .readableWidth()
        }
        .scrollsPastItsButtons()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle("Check they line up")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Add") {
                    sound.stop()
                    onAdd()
                }
                .disabled(plan.theirs.isEmpty)
            }
        }
        .onChange(of: chosen, initial: true) { _, part in
            guard let part else { return sound.stop() }
            // The bars stand still while the loops move, until the one being heard would leave the picture.
            if !(window.map { $0.contains(part.start) && $0.contains(part.end ?? part.start) } ?? false) {
                window = LoopsOntoSong.window(around: part, in: song.duration)
            }
            sound.move(to: LoopsOntoSong.stretch(of: part, in: song.duration))
        }
        .onDisappear { sound.stop() }
    }

    /// The one that plays, wherever it is now.
    private var chosen: LoopsOntoSong.Part? {
        let theirs = plan.theirs
        return theirs.first { $0.uid == tapped }
            ?? theirs.filter { $0.end != nil }.min { $0.start < $1.start } ?? theirs.min { $0.start < $1.start }
    }

    // MARK: - The picture

    /// The loops being lined up, or the markers when that's all there is.
    private var bands: [LineUpWaveform.Band] {
        let parts = plan.rows.map(\.part), theirs = plan.theirs
        let loops = theirs.filter { $0.end != nil }
        return (loops.isEmpty ? theirs : loops).map {
            LineUpWaveform.Band(name: $0.name, start: $0.start, end: $0.end,
                                color: LoopColor.color(for: $0, among: parts))
        }
    }

    // MARK: - Moving

    @ViewBuilder private var moveControls: some View {
        if typeSize.isAccessibilitySize {
            VStack(spacing: 10) {
                offset
                earlier
                later
            }
        } else {
            HStack(spacing: 10) {
                earlier
                offset.frame(minWidth: 84)
                later
            }
        }
    }

    private var offset: some View {
        Text(plan.offsetLabel)
            .font(.pocketMono(.title3))
            .foregroundStyle(PocketColor.textPrimary)
            .fixedSize()
            .accessibilityLabel(plan.offsetSpoken)
    }

    private var earlier: some View {
        moveButton(by: -1) {
            Image(systemName: "minus").accessibilityHidden(true)
            Text("Earlier")
        }
    }

    private var later: some View {
        moveButton(by: 1) {
            Text("Later")
            Image(systemName: "plus").accessibilityHidden(true)
        }
    }

    /// Hold it to keep going.
    private func moveButton(by step: Int, @ViewBuilder label: () -> some View) -> some View {
        Button {
            plan.move(by: step)
        } label: {
            HStack(spacing: 8, content: label)
                .font(.futura(.body))
                .foregroundStyle(PocketColor.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Capsule().fill(PocketColor.surfaceStandard))
                .contentShape(Capsule())
        }
        .buttonStyle(.plainInSheet)
        .buttonRepeatBehavior(.enabled)
        .accessibilityValue(plan.offsetSpoken)
    }

    // MARK: - Hearing it

    @ViewBuilder private var playControl: some View {
        if sound.isUnavailable || !(song.hasImportedAudio || song.playsGeneratedSample) {
            Text("Red Moon can’t find your recording, so there’s nothing to play here. You can still add the "
                 + (plan.sent.loops.isEmpty ? "markers." : "loops."))
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        } else if let chosen {
            Button {
                sound.toggle(LoopsOntoSong.stretch(of: chosen, in: song.duration), of: song)
            } label: {
                HStack(spacing: 10) {
                    if sound.isLoading {
                        ProgressView().tint(PocketColor.background)
                    } else {
                        Image(systemName: sound.isPlaying ? "stop.fill" : "play.fill").accessibilityHidden(true)
                    }
                    Text(sound.isPlaying ? "Stop" : playLabel(chosen)).lineLimitUntilLarge(2)
                }
                .font(.futura(.body, weight: .bold))
                .foregroundStyle(PocketColor.background)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .padding(.horizontal, 16)
                .background(Capsule().fill(PocketColor.library))
                .contentShape(Capsule())
            }
            .buttonStyle(.plainInSheet)
        }
    }

    private func playLabel(_ part: LoopsOntoSong.Part) -> String {
        if part.end == nil { return part.name.isEmpty ? "Play from the marker" : "Play from \(part.name)" }
        return part.name.isEmpty ? "Play the loop" : "Play \(part.name)"
    }

    // MARK: - What the song will have

    private var afterThis: some View {
        let rows = plan.rows, parts = rows.map(\.part)
        return VStack(alignment: .leading, spacing: 0) {
            Text("On your \(song.title) after this")
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.textSecondary)
                .accessibilityAddTraits(.isHeader)
                .padding(.vertical, 8)
            ForEach(rows) { row in
                afterThisRow(row, LoopColor.color(for: row.part, among: parts))
                if row.id != rows.last?.id { Divider().overlay(PocketColor.surfaceBorder) }
            }
            if let line = plan.leftOffLine {
                Text(line)
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 12)
            }
        }
    }

    /// A long name would leave the loops' own no room. The line at the top has just said who it is.
    private var theirsLabel: String {
        guard let sender = plan.sender, sender.count <= 14 else { return "new" }
        return "from \(sender)"
    }

    /// Tap one of the sender's to hear that one.
    @ViewBuilder
    private func afterThisRow(_ row: LoopsOntoSong.Row, _ color: Color) -> some View {
        let isLarge = typeSize.isAccessibilitySize
        let layout = isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 12))
        let line = layout {
            PartRow(part: row.part, color: color)
            Text(row.isTheirs ? theirsLabel : "yours")
                .font(.futura(.footnote))
                .foregroundStyle(row.isTheirs ? PocketColor.library : PocketColor.textSecondary)
                .lineLimit(1)
                .frame(minWidth: isLarge ? nil : 62, alignment: .trailing)
                .padding(.leading, isLarge ? 22 : 0)    // under the name, past its dot
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        if row.isTheirs {
            Button { tapped = row.part.uid } label: { line }
                .buttonStyle(.plainInSheet)
                .accessibilityHint("Plays this one when you tap Play")
                .accessibilityAddTraits(row.part.uid == chosen?.uid ? .isSelected : [])
        } else {
            line.accessibilityElement(children: .combine)
        }
    }
}
