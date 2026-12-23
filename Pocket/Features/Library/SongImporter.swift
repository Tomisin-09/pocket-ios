import Foundation
import SwiftData

/// Imports DRM-free local/iCloud audio files into the library (ADR 0011 Slice 2,
/// ADR 0001). The work is split so a batch import (multi-select) never freezes the
/// UI: `prepare` does the expensive, background-safe decode (security-scoped
/// bookmark + `WaveformExtractor`), and `persist` does the fast, `@MainActor`
/// SwiftData insert. `importSong` composes both for the single-file path.
enum SongImporter {

    enum ImportError: Error {
        case accessDenied
        /// The bundled starter track is not in the app bundle (ADR 0219) — only reachable by
        /// dropping the resource from the target, and reported rather than trapped so a broken
        /// build degrades to "no starter track" instead of a crash on first launch.
        case starterTrackMissing
    }

    /// Everything a `Song` needs, extracted off the main actor so the insert on the
    /// main actor is cheap. `Sendable` so it can cross the `Task.detached` boundary.
    struct Prepared: Sendable {
        let title: String
        let duration: TimeInterval
        let amplitudes: [Double]
        /// Security-scoped bookmark for a picked file. **`nil` for the bundled starter track**
        /// (ADR 0219): a bookmark into the app bundle resolves to a path that moves on every app
        /// update, and the track does not need one — it always has an owned copy, which
        /// `SongAudioResolver.resolve` prefers over a bookmark anyway.
        let bookmark: Data?
        /// Identity assigned here rather than in `persist`, because the copy on disk is named
        /// after it and the two have to agree.
        let sourceID: String
        /// Leaf name of Pocket's own copy (ADR 0148 §1), or `nil` if the copy failed — the song
        /// still imports and still plays, it just falls back to the bookmark like a pre-0148 one.
        let audioFileName: String?
    }

    /// A display title from the file name, extension dropped. Falls back to a
    /// generic label when the name is empty.
    static func title(for url: URL) -> String {
        let name = url.deletingPathExtension().lastPathComponent
        return name.isEmpty || name == "/" ? "Untitled song" : name
    }

    /// Resolve a picked file URL into the data a `Song` needs — copy the file into Pocket's own
    /// container (ADR 0148), take a security-scoped bookmark as provenance and legacy fallback,
    /// and extract the waveform. This is the expensive step (full-file decode) and touches no
    /// model context, so it is safe to run off the main actor. The picked URL is accessed under
    /// its security scope only for the duration of this call — which is why the copy belongs
    /// here, at the one moment the file is guaranteed readable.
    static func prepare(from url: URL) throws -> Prepared {
        guard url.startAccessingSecurityScopedResource() else { throw ImportError.accessDenied }
        defer { url.stopAccessingSecurityScopedResource() }

        // iOS document-picker URLs produce a security-scoped bookmark with default
        // options (the macOS-only `.withSecurityScope` option must NOT be passed here).
        let bookmark = try url.bookmarkData()
        let sourceID = UUID().uuidString
        // A failed copy must not fail the import: a song that plays via its bookmark is worth
        // more than no song, and `SongAudioResolver.adoptIfNeeded` will retry on a later open.
        let audioFileName = try? SongFileStore.adopt(contentsOf: url, sourceID: sourceID)
        let (duration, amplitudes) = try WaveformExtractor.extract(from: url)
        return Prepared(title: title(for: url), duration: duration,
                        amplitudes: amplitudes, bookmark: bookmark,
                        sourceID: sourceID, audioFileName: audioFileName)
    }

    /// Insert a prepared import as a `Song`. Cheap and `@MainActor` — the decode
    /// already happened in `prepare`. Whoever calls it saves, and says so if that fails (ADR 0318 D9).
    @MainActor
    @discardableResult
    static func persist(_ prepared: Prepared, into context: ModelContext) -> Song {
        armWalkthroughIfFirstImport(in: context)
        let song = Song(title: prepared.title, duration: prepared.duration,
                        amplitudes: prepared.amplitudes, dateAdded: .now,
                        ref: SongRef(id: prepared.sourceID, source: .localFile,
                                     bookmark: prepared.bookmark),
                        audioFileName: prepared.audioFileName)
        context.insert(song)
        return song
    }

    /// The first successful import arms the first-song walkthrough (ADR 0149 §2). **Here, because
    /// every import passes through `persist`** — a picked file, a batch, and the starter track
    /// (ADR 0219 D3) — so there is one arming site rather than one per caller.
    ///
    /// Asked *before* the insert, so the song being added is not its own evidence that the library
    /// already had one. The fetch runs only while nothing has ever been armed, so no later import
    /// pays for it; `Song.sample()` (the generated demo) holds no audio and does not count.
    @MainActor
    private static func armWalkthroughIfFirstImport(in context: ModelContext) {
        guard AppSettings.songWalkthroughLedger() == .never else { return }
        let songs = (try? context.fetch(FetchDescriptor<Song>())) ?? []
        AppSettings.armSongWalkthroughIfFirstImport(
            libraryAlreadyHadAudio: songs.contains(where: \.hasImportedAudio))
    }

    /// Single-file convenience: prepare then persist. The title defaults to the file
    /// name — the rest is filled in later.
    @MainActor
    @discardableResult
    static func importSong(from url: URL, into context: ModelContext) throws -> Song {
        persist(try prepare(from: url), into: context)
    }

    /// An audio file shared in from another app (ADR 0273), copied in and read like any import. The file
    /// is already in the app's own `tmp/`, copied there while it was in scope, so there is no security
    /// scope to open and no bookmark to take. (A song sent from another Red Moon used to land through
    /// here with the audio from its pack; since ADR 0355 it brings none.) A copy that fails fails the receive: with no bookmark behind it, a song
    /// without its own copy would play nothing. Read before it's copied, so a file that won't decode
    /// leaves nothing behind in `Songs/`.
    static func prepareReceived(from url: URL) throws -> Prepared {
        let (duration, amplitudes) = try WaveformExtractor.extract(from: url)
        let sourceID = UUID().uuidString
        let audioFileName = try SongFileStore.adopt(contentsOf: url, sourceID: sourceID)
        return Prepared(title: title(for: url), duration: duration, amplitudes: amplitudes, bookmark: nil,
                        sourceID: sourceID, audioFileName: audioFileName)
    }

    // MARK: - The starter track (ADR 0219)

    /// Resolve the bundled starter track into the data a `Song` needs.
    ///
    /// **A sibling of `prepare` rather than a caller of it**, for exactly one reason: `prepare`
    /// opens a security scope, and a file inside our own bundle has none —
    /// `startAccessingSecurityScopedResource()` returns `false` for it, so routing the starter
    /// track through `prepare` would throw `.accessDenied` every time. Everything after that guard
    /// is shared: the same `SongFileStore.adopt`, the same `WaveformExtractor`, the same owned copy
    /// the resolver prefers. **There is no second audio path here**, which is precisely what ADR
    /// 0148 §7 objected to when it dropped the bundled song — the objection does not survive the
    /// file being adopted like any other import.
    ///
    /// The copy is *not* optional the way it is in `prepare`. A picked file that fails to copy
    /// still plays from its bookmark, so the import is worth keeping; the starter track has no
    /// bookmark to fall back on, so a failed copy means a song that cannot play and the throw is
    /// the honest answer.
    ///
    /// Expensive (a full-file decode) and touches no model context, so call it off the main actor.
    static func prepareStarterTrack() throws -> Prepared {
        guard let url = StarterTrack.bundledURL else { throw ImportError.starterTrackMissing }
        let audioFileName = try SongFileStore.adopt(contentsOf: url,
                                                    sourceID: StarterTrack.sourceID)
        let (duration, amplitudes) = try WaveformExtractor.extract(from: url)
        return Prepared(title: StarterTrack.title, duration: duration,
                        amplitudes: amplitudes, bookmark: nil,
                        sourceID: StarterTrack.sourceID, audioFileName: audioFileName)
    }

    /// Adopt the starter track: `prepareStarterTrack` off the main actor, then `importStarterTrack`.
    ///
    /// The one path both of its doors take, Home's **A song to start on** card and the Library's
    /// **Try the demo** (ADR 0383), so the song can't arrive two different ways. The decode runs off the
    /// main actor because `WaveformExtractor` reads the whole file, and eighty seconds of AAC on the
    /// main thread is a visible stall.
    @MainActor
    static func adoptStarterTrack(into context: ModelContext) async throws -> Song {
        let prepared = try await Task.detached(priority: .userInitiated) {
            try prepareStarterTrack()
        }.value
        let song = importStarterTrack(prepared, into: context)
        // It opens straight away, and a tap adds it again, so a save that fails is only logged (ADR 0318 D9).
        context.saveOrLog()
        return song
    }

    /// Insert the starter track, carrying the metadata `persist` doesn't take.
    ///
    /// The extra fields are set after the insert rather than by widening `persist`'s signature:
    /// every other import learns its artist and key from the player, and a `persist` that took
    /// eight optional arguments to serve one caller would make the common path worse to read.
    ///
    /// **The caller is responsible for not calling this twice.** Each door has its check: Home's card
    /// asks `HomeFeed.shouldOfferStarterTrack`, and the Library's *Try the demo* only shows in an empty
    /// library. Nothing here dedupes, because deduping needs a fetch and this deliberately stays a
    /// plain insert.
    @MainActor
    @discardableResult
    static func importStarterTrack(_ prepared: Prepared, into context: ModelContext) -> Song {
        let song = persist(prepared, into: context)
        signpostStarterTrack(song)
        return song
    }

    /// Everything the starter track knows about itself on arrival: ADR 0219's metadata, and ADR
    /// 0220's measured tempo, downbeat, grid lines and two markers.
    ///
    /// Written **once, at adoption, with no back-fill** (ADR 0220 D7): 0219 merged after 1.3 (7)
    /// was cut, so no App Store player owns a bare Binta, and a test install that does is fixed by
    /// removing the song and tapping the card again.
    ///
    /// Takes no context so it can be tested on an uninserted song. On an inserted one, assigning
    /// the relationship inserts the markers with it — the shape `Song.sample()` and the archive
    /// restore already use.
    static func signpostStarterTrack(_ song: Song) {
        song.artist = StarterTrack.artist
        song.genre = StarterTrack.genre
        song.key = StarterTrack.key
        song.bpm = StarterTrack.bpm
        song.preciseBPM = StarterTrack.preciseBPM
        song.downbeatSeconds = StarterTrack.downbeatSeconds
        song.beatsPerBar = StarterTrack.beatsPerBar
        song.noteValue = StarterTrack.noteValue
        // On by default for every song; written anyway, because here the grid is part of the
        // demonstration rather than a preference that happens to be on (D1).
        song.showsGridlines = true
        song.markers = StarterTrack.signposts.map { Marker(seconds: $0.seconds, label: $0.label) }
        for marker in song.markers where marker.song == nil { marker.song = song }
    }
}
