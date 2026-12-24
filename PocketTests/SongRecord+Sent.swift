import Foundation
@testable import Pocket

/// Sent songs as values, for the tests of what happens to one here (ADR 0395).
extension SongRecord {

    /// A song somebody sent, with nothing in it but what's named. Loops and markers are in **seconds** here, as people
    /// think of them, and stored as the format stores them.
    @MainActor
    static func sent(_ title: String, by artist: String = "", lasting duration: TimeInterval = 81,
                     id: String = "theirs", loops: [SentLoop] = [], markers: [SentMarker] = []) -> SongRecord {
        let song = Song(title: title, artist: artist, duration: duration, ref: SongRef(id: id, source: .localFile))
        var record = SharedSongBuilder.record(song)
        let length = duration > 0 ? duration : 1
        record.loops = loops.map { sent in
            let loop = Loop(name: sent.name, start: sent.from / length, end: sent.upTo / length, speed: 1, repeats: 4)
            var made = SharedSongBuilder.shareable(ArchiveBuilder.loopRecord(loop))
            made.uid = sent.uid
            return made
        }
        record.markers = markers.map {
            MarkerRecord(uid: $0.uid, seconds: $0.seconds, label: $0.label, startsSection: $0.isSection ? true : nil)
        }
        return record
    }
}

struct SentLoop {
    var name: String
    var from: TimeInterval
    var upTo: TimeInterval
    var uid = UUID()
}

struct SentMarker {
    var label: String
    var seconds: TimeInterval
    var isSection = false
    var uid = UUID()

    init(label: String, at seconds: TimeInterval, isSection: Bool = false) {
        self.label = label
        self.seconds = seconds
        self.isSection = isSection
    }
}
