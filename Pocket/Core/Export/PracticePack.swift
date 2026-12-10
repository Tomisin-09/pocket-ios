import Foundation

/// The **`.redmoonpack`** (ADR 0236 D8), now only ever **read**: a file a build from 1.4 to 1.6.1 wrote
/// when a song, or a routine with its songs, travelled with its audio.
///
///     Tuesday warm-up/
///     ├─ practice.json      the `SharedPractice` payload: a song, or a routine with its songs
///     └─ songs/
///        └─ <audioFileName> one file per song, as those builds wrote it
///
/// **Nothing writes one any more, and the audio inside is never read** (ADR 0355 D5). Red Moon doesn't
/// carry a recording from one player to another (0355 D1), so a pack a tester already holds opens for
/// its practice alone: the payload, read here, lands as a song or routine sent without audio does, and
/// the receiver finds their own copy of each recording. `songs/` is not unpacked, so no audio from a pack
/// ever reaches the phone's storage.
///
/// The type stays declared in `Info.plist` so such a file still opens in Red Moon. It's read by
/// `ZipArchiveReader` (ADR 0188 D8), which the archive restore reads with too.
///
/// A pack comes from someone else, so reading one trusts nothing: a payload larger than any could be is
/// refused rather than inflated, and the version is checked before the payload is believed.
enum PracticePack {

    static let fileExtension = "redmoonpack"
    static let payloadName = "practice.json"

    /// The largest `practice.json` a pack may hold: the largest practice file (ADR 0356). A routine with
    /// its songs' records is kilobytes; the reader allocates whatever size the zip declares, so a
    /// stranger's file mustn't get to name it.
    static let largestPayload = ReceivedPracticeLimits.largestFile

    /// Read a pack's payload, and only its payload. Throws a `ReceiveFailure` the receive door can say in
    /// words: `.corrupt` for something that isn't a pack, `.futureVersion` for one from a later build.
    nonisolated static func read(_ url: URL) throws -> SharedPractice {
        guard let zip = try? ZipArchiveReader(contentsOf: url),
              let entry = zip.entry(endingIn: payloadName), entry.uncompressedSize <= largestPayload,
              let json = try? zip.data(for: entry),
              let payload = try? ArchiveCoding.decode(SharedPractice.self, from: json) else {
            throw ReceiveFailure.corrupt
        }
        if case let .refuse(message) = SchemaVersionGate.evaluate(fileVersion: payload.schemaVersion) {
            throw ReceiveFailure.futureVersion(message: message)
        }
        return payload
    }
}
