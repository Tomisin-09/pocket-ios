import Foundation
import SwiftData

/// A song of the player's that a received one could go on (ADR 0395), with the sent loops laid over it.
struct OwnSong: Identifiable {
    let song: Song
    let isSure: Bool
    var plan: LoopsOntoSong
    var id: String { song.sourceID }
}

/// What a landing added, so Undo can take back exactly that.
struct LoopsAdded {
    let song: Song
    let loops: Set<UUID>
    let markers: Set<UUID>
}

extension ReceivedSongBuilder {

    /// The player's songs this one could be. Empty when the file has no loops and no markers, since then there's
    /// nothing to put on one.
    static func ownSongs(for received: ReceivedSong, in library: [Song]) -> [OwnSong] {
        let record = received.record
        guard !record.loops.isEmpty || !record.markers.isEmpty else { return [] }
        let candidates = library.map {
            SongMatch.Candidate(sourceID: $0.sourceID, title: $0.title, artist: $0.artist, duration: $0.duration,
                                hasAudio: $0.hasImportedAudio || $0.playsGeneratedSample)
        }
        return SongMatch.matches(for: record, in: candidates).compactMap { match in
            guard let song = library.first(where: { $0.sourceID == match.sourceID }) else { return nil }
            let plan = LoopsOntoSong(record, onto: mine(song, sentLength: record.duration), sender: received.senderName)
            return OwnSong(song: song, isSure: match.isSure, plan: plan)
        }
    }

    /// The player's song as values, its loops in seconds.
    static func mine(_ song: Song, sentLength: TimeInterval) -> LoopsOntoSong.Mine {
        let length = [song.duration, sentLength].first { $0 > 0 } ?? 1
        let loops = song.loops.map {
            LoopsOntoSong.Part(uid: $0.uid, name: $0.name, start: $0.start * length, end: $0.end * length,
                               colorIndex: $0.colorIndex, customColorHex: $0.customColorHex)
        }
        let markers = song.markers.map { LoopsOntoSong.Part(uid: $0.uid, name: $0.label, start: $0.seconds) }
        let hasMap = song.markers.contains(where: \.startsSection) || song.loops.contains(where: \.repeatsToSectionEnd)
        return LoopsOntoSong.Mine(title: song.title, duration: song.duration, downbeat: song.downbeatSeconds,
                                  loops: loops, markers: markers, hasMap: hasMap)
    }

    /// New loops and markers on the player's own song, and **nothing else about it is written**: never `apply`, which
    /// gives a song the file's title, tempo and loops in place of its own. Inserted, not saved.
    ///
    /// Added from the song's side. On iOS 18 a loop told its song (`loop.song = song`) doesn't reach a list already on
    /// screen for some seconds, and this song can be open underneath.
    static func add(_ landing: LoopsOntoSong.Landing, to song: Song, in context: ModelContext) -> LoopsAdded {
        let made = markers(from: landing.markers)
        for marker in made.markers {
            context.insert(marker)
            song.markers.append(marker)
        }
        let loops = landing.loops.map { loop(from: $0, markers: made.uids) }
        for loop in loops {
            context.insert(loop)
            song.loops.append(loop)
        }
        return LoopsAdded(song: song, loops: Set(loops.map(\.uid)), markers: Set(made.markers.map(\.uid)))
    }

    /// Undo: what was just added, and nothing else. Off the song first, so nothing drawing it reaches one that's
    /// deleted (`SongMapWriter.takeBack`).
    @discardableResult
    static func takeBack(_ added: LoopsAdded, in context: ModelContext) -> Bool {
        let song = added.song
        let loops = song.loops.filter { added.loops.contains($0.uid) }
        let markers = song.markers.filter { added.markers.contains($0.uid) }
        song.loops.removeAll { added.loops.contains($0.uid) }
        song.markers.removeAll { added.markers.contains($0.uid) }
        loops.forEach(context.delete)
        markers.forEach(context.delete)
        return context.saveOrLog()
    }
}
