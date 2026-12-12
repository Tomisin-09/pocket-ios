import SwiftData
import SwiftUI

/// Varied songs for the library preview so each Group-by key has buckets to show.
private struct PreviewSeed {
    let title: String
    let artist: String
    let genre: String
    /// The command tempo given to every one of the sample's loops, so it is the song's speed (ADR 0359
    /// D7). `nil` clears the loops so the song lands under "Not measured".
    let speed: Double?
    let collections: [String]

    static let library: [PreviewSeed] = [
        .init(title: "Blue Hour", artist: "The Allmans", genre: "Blues",
              speed: 0.85, collections: ["blues"]),
        .init(title: "Red Moon", artist: "Zydeco Trio", genre: "Folk",
              speed: 0.55, collections: ["blues", "needs-work"]),
        .init(title: "Apex", artist: "Arc", genre: "Rock",
              speed: 1.0, collections: ["rock"]),
        .init(title: "Slow Bend", artist: "Jack Trader", genre: "Rock",
              speed: 0.7, collections: []),
        .init(title: "3 Strikes", artist: "", genre: "",
              speed: nil, collections: ["needs-work"])
    ]
}

#Preview("Library — with songs") {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(for: Song.self,
                                        configurations: .init(isStoredInMemoryOnly: true))
    // A few varied songs so the Group-by control has something to bucket.
    for seed in PreviewSeed.library {
        let song = Song.sample()
        song.title = seed.title
        song.artist = seed.artist
        song.genre = seed.genre
        if let speed = seed.speed {
            song.loops.forEach { $0.commandTempo = speed }
        } else {
            song.loops = []   // no loops → no speed ("Not measured")
        }
        song.collections = seed.collections
        song.dateAdded = .now
        container.mainContext.insert(song)
    }
    return NavigationStack { LibraryView() }
        .modelContainer(container)
        .preferredColorScheme(.dark)
}

// Regular-width variant (ADR 0105): forces the regular horizontal size class in a wide frame
// to inspect how the list caps to a centred readable column at iPad / landscape width without
// an iPad build. Dormant on the iPhone-only v1 build.
#Preview("Library — regular width (iPad groundwork)") {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(for: Song.self,
                                        configurations: .init(isStoredInMemoryOnly: true))
    for seed in PreviewSeed.library {
        let song = Song.sample()
        song.title = seed.title
        song.artist = seed.artist
        song.genre = seed.genre
        if let speed = seed.speed { song.loops.forEach { $0.commandTempo = speed } } else { song.loops = [] }
        song.collections = seed.collections
        song.dateAdded = .now
        container.mainContext.insert(song)
    }
    return NavigationStack { LibraryView() }
        .modelContainer(container)
        .environment(\.horizontalSizeClass, .regular)
        .frame(width: 1024, height: 900)
}

#Preview("Library — empty") {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(for: Song.self,
                                        configurations: .init(isStoredInMemoryOnly: true))
    return NavigationStack { LibraryView() }
        .modelContainer(container)
        .preferredColorScheme(.dark)
}

/// The details sheet, for eyeballing the **Audio** section (ADR 0152) in the canvas. The song
/// claims an owned copy with no file behind it, which is the format-only label — a real device
/// shows "MP3 · 8.4 MB". Replacing needs a file picker, so the button is here to be looked at, not
/// driven.
#Preview("Song details — audio section") {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(for: Song.self, Exercise.self,
                                        configurations: .init(isStoredInMemoryOnly: true))
    let song = Song.sample()
    song.audioFileName = "\(song.sourceID).mp3"
    container.mainContext.insert(song)
    return SongDetailsSheet(song: song)
        .modelContainer(container)
        .preferredColorScheme(.dark)
}

#Preview("Song edit sheet") {
    // swiftlint:disable:next force_try
    let container = try! ModelContainer(for: Song.self,
                                        configurations: .init(isStoredInMemoryOnly: true))
    let song = Song.sample()
    container.mainContext.insert(song)
    return SongEditSheet(song: song).modelContainer(container)
}
