import Foundation
import SwiftData

/// A decoded file waiting for the player's yes (ADR 0188 D9), with what its preview says about the library worked out
/// once, as it opens. So the preview and **Add** can't disagree.
///
/// A wrapper with its own `id` rather than making the payload `Identifiable`: two files can hold
/// byte-identical practice, and `.sheet(item:)` reads identity as "is this the same presentation". A
/// per-arrival id means opening the same file twice presents twice, which is what D1's "produces a
/// second copy, on purpose" implies at the presentation layer too.
struct PendingReceive: Identifiable {
    let id = UUID()
    let practice: ReceivedPractice
    /// What each received song will be called here (ADR 0236 D5): the one song of a song share, or a routine's songs in
    /// the order it carries them. Its own title, or a copy's when the library, or a song arriving beside it, has that
    /// title.
    let songTitles: [String]
    /// The songs of the player's that a received song could go on (ADR 0395 D1). Empty for anything else.
    let ownSongs: [OwnSong]
    /// What a routine will hold once it's added (ADR 0393 D2). Empty for anything else.
    let contents: ReceivedRoutineContents
    /// What **Add** will do with a chord, a progression, a tab or a metronome preset (ADR 0394 D5). `nil` for anything else.
    let toolkit: ToolkitLanding?

    @MainActor
    init(_ practice: ReceivedPractice, in context: ModelContext) {
        self.practice = practice
        let songs: [ReceivedSong] = switch practice {
        case let .song(received): [received]
        case let .routine(received): received.songs
        case .exercise, .toolkit: []
        }
        let library = songs.isEmpty ? [] : ((try? context.fetch(FetchDescriptor<Song>())) ?? [])
        let titles = SongCopyName.titles(for: songs.map(\.record.title), sender: songs.first?.senderName,
                                         existing: library.map(\.title))
        songTitles = titles
        ownSongs = if case let .song(received) = practice {
            ReceivedSongBuilder.ownSongs(for: received, in: library)
        } else { [] }
        contents = if case let .routine(received) = practice {
            ReceivedRoutineContents(ReceivedRoutineBuilder.landing(received, songTitles: titles))
        } else { ReceivedRoutineContents() }
        toolkit = if case let .toolkit(received) = practice {
            ReceivedToolkitBuilder.landing(
                received, among: ReceivedToolkitBuilder.shelf(for: received.content.kind, in: context))
        } else { nil }
    }
}
