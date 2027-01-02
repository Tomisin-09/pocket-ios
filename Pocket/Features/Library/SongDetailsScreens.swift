import SwiftUI

// The screens behind song details' category rows (ADR 0258), each pushed inside the sheet's
// `NavigationStack`. **Every presentation hangs off the pushed screen's own `Form`**, never a row or a
// section inside it: a sheet raised from inside a form in a sheet fights the presentation that owns
// the screen, and loses (see `ReferencesSection.editing`). The Audio file screen is `SongAudioScreen`.

/// **Song details › Progress**: how fast you can play the song, the loop that sets that, and the
/// counts. The speed is the song's one progress line (ADR 0359 D1); the header says it too.
struct SongProgressScreen: View {
    let song: Song

    var body: some View {
        Form {
            Section {
                DetailLabeledContent(label: "Speed") {
                    Text(song.speedReading?.stripLabel ?? SongSpeed.Tier.notMeasured.title)
                        .font(.futura(.body))
                        .foregroundStyle(song.speedReading == nil ? PocketColor.textSecondary
                                                                  : PocketColor.textPrimary)
                        .lineLimitUntilLarge(1)
                }
                // The loop that sets it (ADR 0250 D8). Its name alone: the speed is on the row above.
                if let speed = song.speedReading {
                    DetailLabeledContent(label: "Slowest loop") {
                        Text(speed.loopName)
                            .font(.futura(.body))
                            .foregroundStyle(PocketColor.textPrimary)
                            .lineLimitUntilLarge(1)
                    }
                }
            } footer: {
                // This screen has the room to say it outright, where the header has a line.
                Text(PracticeFieldInfo.songSpeed)
            }
            Section("Practice stats") {
                statRow("Loops", song.loops.count)
                statRow("Markers", song.markers.count)
                statRow("Annotations", song.annotationCount)
            }
        }
        .readableRows()
        .navigationTitle("Progress")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func statRow(_ label: String, _ value: Int) -> some View {
        DetailLabeledContent(label: label) {
            Text("\(value)").font(.pocketMono(.body)).foregroundStyle(PocketColor.textPrimary)
        }
    }
}

/// **Song details › Collections**: the song's collections, read-only here as they always were on this
/// sheet. They are set in **Edit** (ADR 0033).
struct SongCollectionsScreen: View {
    let song: Song

    var body: some View {
        Form {
            Section {
                ForEach(song.collections, id: \.self) { tag in
                    Text(tag).foregroundStyle(PocketColor.textPrimary)
                }
            } footer: {
                Text("Change a song's collections in Edit.")
            }
        }
        .readableRows()
        .navigationTitle("Collections")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// A details row: a secondary label on the left, the supplied value view trailing. Mirrors the edit
/// sheet's row rhythm so details and edit feel like one place.
struct DetailLabeledContent<Value: View>: View {
    let label: String
    @ViewBuilder let value: () -> Value

    var body: some View {
        LabeledContent {
            value()
        } label: {
            Text(label).foregroundStyle(PocketColor.textSecondary)
        }
    }
}
