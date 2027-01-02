import SwiftUI

/// **Then and now** (ADR 0397): two takes of the same thing, the earlier above the later, each with its own play
/// button, strip and place. One plays at a time.
///
/// It says when each was recorded and how long it is, as a row in Takes does, and nothing about the playing. Whoever
/// played it is the one listening (ADR 0070).
struct ThenAndNowView: View {
    /// Every take there is to choose from, these two included, newest first.
    let takes: [TakeSide]

    @State private var pair: TakePair
    /// Its own player, not the take's page's: leaving that page stops its player, and that happens as this one opens.
    @MadeOnce private var player = RecordingPlayer()

    init(pair: TakePair, takes: [TakeSide]) {
        self.takes = takes
        _pair = State(initialValue: pair)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                card(pair.earlier, when: "Earlier")
                card(pair.later, when: "Later")
                Button("Both from the start", action: startOver)
                    .buttonStyle(.borderlessInSheet)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.practice)
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 44)
            }
            .padding(20)
        }
        .scrollsPastItsButtons()
        .readableRows(inset: 0)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle("Then and now")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { player.stop() }
    }

    private func card(_ side: TakeSide, when: String) -> some View {
        TakeSideCard(side: side, when: when, player: player, restingAt: pair.place(of: side),
                     choices: takes.filter { $0.id != pair.earlier.id && $0.id != pair.later.id },
                     onToggle: { toggle(side) }, onSeek: { seek(side, to: $0) }, onChoose: { choose($0, over: side) })
            .id(side.id)
    }

    // MARK: - Playing

    private func toggle(_ side: TakeSide) {
        if player.isPlaying(side.fileName) { return player.pause() }
        if player.isLoaded(side.fileName) {
            player.resume()
            return
        }
        for other in [pair.earlier, pair.later] { keepPlace(of: other) }
        player.play(side.fileName, from: pair.start(of: side), label: side.label)
    }

    /// Written down before its file is let go of, which takes the playhead back to nothing.
    private func keepPlace(of side: TakeSide) {
        if player.isLoaded(side.fileName) { pair.leave(side, at: player.position, of: player.duration) }
    }

    /// Dragging the strip of the one that isn't loaded moves its playhead and leaves the other playing.
    private func seek(_ side: TakeSide, to time: TimeInterval) {
        if player.isLoaded(side.fileName) { player.seek(to: time) } else { pair.leave(side, at: time) }
    }

    private func startOver() {
        pair.startOver()
        player.seek(to: 0)
    }

    private func choose(_ other: TakeSide, over side: TakeSide) {
        keepPlace(of: side)
        if player.isLoaded(side.fileName) { player.stop() }
        pair.replace(side, with: other)
    }
}

/// One of the two: what it's called and when it was recorded, play, and the strip to move about in it.
private struct TakeSideCard: View {
    let side: TakeSide
    let when: String
    let player: RecordingPlayer
    let restingAt: TimeInterval
    let choices: [TakeSide]
    let onToggle: () -> Void
    let onSeek: (TimeInterval) -> Void
    let onChoose: (TakeSide) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var samples: [Double] = []
    /// The file's own length, which a trim has changed and the strip is scaled by.
    @State private var length: TimeInterval = 0

    private var isPlaying: Bool { player.isPlaying(side.fileName) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header {
                Button(action: onToggle) {
                    Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.futura(.largeTitle))
                        .foregroundStyle(PocketColor.practice)
                        .roomToTouch()
                }
                .buttonStyle(.plainInSheet)
                .accessibilityLabel(isPlaying ? "Pause \(side.name)" : "Play \(side.name)")
                words
            }
            PlayheadTakeScrubber(player: player, fileName: side.fileName, duration: length, samples: samples,
                                 trimSpan: nil, momentFractions: [], restingAt: restingAt, name: side.name,
                                 onSeek: { onSeek($0 * length) }, onMoveTrimHandle: { _, _ in })
        }
        .padding(16)
        .background(PocketColor.surfaceSubtle, in: RoundedRectangle(cornerRadius: 14))
        .task {
            guard let read = await TakeEnvelope.read(side.fileName) else { return }
            length = read.duration
            samples = read.samples
        }
    }

    /// Play beside the take's name, or above it at the accessibility sizes, where a long name beside it broke mid-word.
    private var header: AnyLayout {
        typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: 14))
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(when)
                .font(.futura(.caption))
                .foregroundStyle(PocketColor.textSecondary)
            if choices.isEmpty {
                name
            } else {
                Menu {
                    ForEach(choices) { take in
                        Button("\(take.name), \(Self.day(take))") { onChoose(take) }
                    }
                } label: {
                    HStack(spacing: 6) {
                        name
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.futura(.caption))
                            .foregroundStyle(PocketColor.textSecondary)
                    }
                }
                .accessibilityLabel("\(side.name). Choose another take")
            }
            Text(facts)
                .font(.pocketMono(.caption2))
                .foregroundStyle(PocketColor.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var name: some View {
        Text(side.name)
            .font(.futura(.headline))
            .foregroundStyle(PocketColor.textPrimary)
            .multilineTextAlignment(.leading)
    }

    private var facts: String {
        [Self.day(side), side.click].compactMap { $0 }.joined(separator: " · ")
    }

    static func day(_ take: TakeSide) -> String { take.recorded.formatted(date: .abbreviated, time: .shortened) }
}
