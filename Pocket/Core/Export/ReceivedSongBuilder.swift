import Foundation
import SwiftData

/// A song somebody sent (ADR 0236 D4), read, checked, and **not yet written anywhere**: the preview shows
/// this, and Add lands it. Its loops, markers and tempo, and no audio (ADR 0355 D2): the receiver brings
/// their own copy of the recording.
struct ReceivedSong: Equatable, Sendable {
    var record: SongRecord
    /// The sender's artist name, if the file carried one (D7).
    var senderName: String?
    var appVersion: String
    var exportedAt: Date

    var displayTitle: String {
        let title = record.title.trimmingCharacters(in: .whitespacesAndNewlines)
        return title.isEmpty ? "Untitled song" : title
    }
}

/// A received song as it lands inside a routine (ADR 0236 D6): the new song, and how the file named it
/// and its loops, so the routine's blocks can be pointed at the new ones. The file's ids are join keys
/// inside that one payload and are never written to a model.
struct LandedSong {
    /// The `sourceID` the sender's file gave the song, which a song block names.
    var sentSourceID: String
    var song: Song
    /// Each new loop, by the uid the sender's file gave it, which a loop block names.
    var loops: [UUID: Loop]
}

/// A received song becomes the receiver's own (ADR 0236 D4, D5).
///
/// The same rules as the receive door for a routine (ADR 0188 D1): **every uid is minted fresh**, so
/// nothing a stranger's file names can collide with a row here, and nothing the sender measured lands,
/// even if a file carries it.
///
/// **It lands with no audio** (ADR 0355 D4), the way a song restored from a backup does: no kept copy, no
/// link, no waveform. Opening it shows the missing-audio notice, whose **Find the file** points it at
/// the receiver's own copy (ADR 0152), and from then on it is a song like any other.
@MainActor
enum ReceivedSongBuilder {

    /// The received song as it lands, titled by D5, with the record's metadata, grid, loops and markers.
    /// Not inserted; the caller does that.
    static func song(from received: ReceivedSong, title: String) -> Song {
        landing(received, title: title).song
    }

    /// A received song built with the map a routine's blocks are bound through (ADR 0236 D6). Not
    /// inserted.
    ///
    /// - Parameter sourceID: the new song's id, minted fresh unless a test pins it. Never the file's.
    static func landing(_ received: ReceivedSong, title: String,
                        sourceID: String = UUID().uuidString) -> LandedSong {
        let song = Song(title: title, duration: length(received.record.duration), amplitudes: [],
                        dateAdded: .now,
                        ref: SongRef(id: sourceID, source: .localFile, bookmark: nil),
                        audioFileName: nil)
        let loops = apply(received.record, to: song)
        return LandedSong(sentSourceID: received.record.sourceID, song: song, loops: loops)
    }

    /// The sender's length for the song, which the receiver's copy is checked against when they find it
    /// (ADR 0152's different-length warning). A file from anywhere can say anything, so a length that
    /// isn't a finite positive number is none, and the first file found sets it.
    nonisolated static func length(_ seconds: TimeInterval) -> TimeInterval {
        seconds.isFinite && seconds > 0 ? seconds : 0
    }

    /// Everything the record carries that is the song's own: metadata, the tempo and beat grid, every
    /// marker and every loop, with new uids, and links between them followed to the new ones.
    ///
    /// Returns each new loop by the uid the file gave it, for a routine's blocks to find (ADR 0236 D6).
    @discardableResult
    static func apply(_ record: SongRecord, to song: Song) -> [UUID: Loop] {
        song.artist = record.artist
        song.album = record.album
        song.genre = record.genre
        song.year = record.year
        song.key = record.key
        song.bpm = record.bpm
        song.preciseBPM = record.preciseBPM
        song.downbeatSeconds = record.downbeatSeconds
        song.extraDownbeatSeconds = record.extraDownbeatSeconds
        song.beatTimes = record.beatTimes ?? []
        song.beatsPerBar = record.beatsPerBar
        song.noteValue = record.noteValue
        song.showsGridlines = record.showsGridlines
        // A fact about the recording against a tuning (ADR 0305 D4), so it travels with the song and its
        // chip says so on arrival. Absent in a file from before it.
        song.pitchShift = record.pitchShift ?? 0

        let made = markers(from: record.markers)
        song.markers = made.markers
        let loops = record.loops.map { ($0.uid, loop(from: $0, markers: made.uids)) }
        song.loops = loops.map(\.1)
        // The other side too: SwiftData doesn't promise to fill it in before a loop is saved, and a loop that doesn't
        // know its song has no length to price.
        for (_, loop) in loops where loop.song == nil { loop.song = song }
        // A file that names one uid twice keeps the first: a block bound to either reaches a loop of this
        // song, which is all the receiver can ask of a file it didn't write.
        return Dictionary(loops, uniquingKeysWith: { first, _ in first })
    }

    /// The markers with new uids, and each one's new uid by the file's. Made before the loops, so a loop that repeats
    /// through a section, and a section that's the same as another, can be pointed at the new ones.
    static func markers(from records: [MarkerRecord]) -> (markers: [Marker], uids: [UUID: UUID]) {
        var uids: [UUID: UUID] = [:]
        let made = records.map { saved -> Marker in
            let marker = Marker(seconds: saved.seconds, label: saved.label)
            uids[saved.uid] = marker.uid
            marker.startsSection = saved.startsSection ?? false
            return marker
        }
        for (marker, saved) in zip(made, records) {
            marker.sameAsUID = saved.sameAsUID.flatMap { uids[$0] }
        }
        return (made, uids)
    }

    /// One loop's settings, with a new uid. Mastery, speeds reached, the command tempo, the piece and its
    /// versions are **not read**, whatever the file says (0188 D5): the sender strips them, and a receive
    /// doesn't trust that it did.
    static func loop(from record: LoopRecord, markers: [UUID: UUID]) -> Loop {
        let made = Loop(name: record.name, start: record.start, end: record.end,
                        speed: record.speed, repeats: record.repeats)
        made.loopTypeRaw = record.loopTypeRaw
        made.tags = record.tags
        made.isBackingTrack = record.isBackingTrack
        made.targetSpeedOverride = record.targetSpeedOverride
        made.automatorEnabled = record.automatorEnabled
        made.automatorTargetSpeed = record.automatorTargetSpeed
        made.automatorStepCount = record.automatorStepCount
        made.automatorLoopsPerStep = record.automatorLoopsPerStep
        made.rampWarmupSteps = record.rampWarmupSteps
        made.rampReachSteps = record.rampReachSteps
        made.rampBackoffSteps = record.rampBackoffSteps
        made.rampRepsPerStep = record.rampRepsPerStep
        made.rampDwellIntervals = record.rampDwellIntervals
        made.includeBackoff = record.includeBackoff
        made.backoffSpeedOverride = record.backoffSpeedOverride
        made.includeWarmup = record.includeWarmup ?? true
        made.includeReach = record.includeReach ?? true
        made.rampWarmupHold = record.rampWarmupHold ?? 1
        made.rampReachHold = record.rampReachHold ?? 1
        made.rampBackoffHold = record.rampBackoffHold ?? 1
        made.colorIndex = record.colorIndex
        made.customColorHex = record.customColorHex
        made.repeatsToSectionEnd = record.repeatsToSectionEnd ?? false
        // Through a later section: that section's marker, by its new uid. One the file doesn't carry
        // reads as its own section's end, as the map reads any it can't find (ADR 0232 D15).
        made.repeatsTo = switch SongMap.RepeatsTo(stored: record.repeatsTo) {
        case .through(let old): markers[old].flatMap { SongMap.RepeatsTo.through($0).stored }
        case let other: other.stored
        }
        return made
    }
}
