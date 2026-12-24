import SwiftUI

/// **Jump back in, on the Home Screen** (ADR 0396 D3): the song practised last, as Home's card has it, with its
/// waveform and its loops.
struct SongWidgetFace: View {
    let song: WidgetSnapshot.LastSong?
    let look: WidgetLook
    let day: Date
    /// The medium widget, which has room for the day and the speed too.
    let isWide: Bool

    var body: some View {
        Group {
            if let song {
                card(song).dynamicTypeSize(...WidgetLook.largestText)
            } else {
                nothingYet.dynamicTypeSize(...WidgetLook.largestTextWhenFull)
            }
        }
    }

    private func card(_ song: WidgetSnapshot.LastSong) -> some View {
        let practised = WidgetDay.words(for: song.practised, on: day)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("JUMP BACK IN")
                    .font(.futura(.caption2, weight: .semibold))
                    .tracking(1.2)
                    .minimumScaleFactor(0.6)
                if isWide {
                    Spacer(minLength: 0)
                    Text(practised).font(.futura(.caption2))
                }
            }
            .foregroundStyle(PocketColor.textSecondary)
            Text(song.title)
                .font(.futura(.title3, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .padding(.top, 4)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(song.artist)
                if isWide, let speed = song.speed {
                    Spacer(minLength: 0)
                    Text(speed).fixedSize()
                }
            }
            .font(.futura(.footnote))
            .foregroundStyle(PocketColor.textSecondary)
            Spacer(minLength: 6)
            WidgetWaveform(bars: isWide ? song.bars : Self.halved(song.bars), loops: song.loops,
                           color: look.color(.practice))
                .frame(maxHeight: 50)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.85)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spoken(song, practised: practised))
    }

    /// Day one: nothing has been practised, so nothing is made up.
    private var nothingYet: some View {
        VStack(alignment: .leading, spacing: 0) {
            Crescent()
                .fill(look.color(.practice))
                .frame(width: 34, height: 34)
                .widgetAccentable()
                .accessibilityHidden(true)
            Spacer(minLength: 8)
            Text("Your last song shows up here")
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textPrimary)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Every other bar's worth of room: each keeps the louder of its two.
    static func halved(_ bars: [UInt8]) -> [UInt8] {
        stride(from: 0, to: bars.count, by: 2).map { bars[$0..<min($0 + 2, bars.count)].max() ?? 0 }
    }

    static func spoken(_ song: WidgetSnapshot.LastSong, practised: String) -> String {
        ["Jump back in", song.title, song.artist, "Last practised \(practised.lowercased())", song.spokenSpeed ?? ""]
            .filter { !$0.isEmpty }.joined(separator: ". ")
    }
}
