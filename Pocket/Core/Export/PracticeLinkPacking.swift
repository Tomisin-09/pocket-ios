import Foundation
import zlib

/// Bytes into the letters of an address, and back (ADR 0392 D2): raw DEFLATE (RFC 1951) against the link's
/// dictionary, then base64url without padding (RFC 4648 §5).
///
/// zlib rather than the Compression framework the zip reader uses: that one takes no dictionary, and it reports a
/// clean end whatever follows the data. The system's own library, and its module links itself.
enum PracticeLinkPacking {
    enum Failure: Error, Equatable { case damaged, tooLarge }

    /// One trip through zlib: what goes in, and the most that may come out.
    private struct Trip {
        let input: Data
        let dictionary: Data
        let room: Int
    }

    private struct Arrival {
        let status: Int32
        let output: Data
        let unread: Int
    }

    private typealias Work = (z_streamp, UnsafePointer<UInt8>?, UInt32) -> Int32

    /// The stream is on the heap because zlib checks that it hasn't moved between calls, which `&stream` on a
    /// local doesn't promise.
    private static func run(_ trip: Trip, start: (z_streamp) -> Int32, work: Work,
                            end: (z_streamp) -> Int32) -> Arrival {
        let stream = z_streamp.allocate(capacity: 1)
        stream.initialize(to: z_stream())
        defer { stream.deallocate() }
        guard start(stream) == Z_OK else {
            return Arrival(status: Z_STREAM_ERROR, output: Data(), unread: trip.input.count)
        }
        defer { _ = end(stream) }
        var output = Data(count: trip.room)
        let status = trip.input.withUnsafeBytes { source in
            output.withUnsafeMutableBytes { target in
                trip.dictionary.withUnsafeBytes { words in
                    let bytes = source.bindMemory(to: UInt8.self).baseAddress
                    stream.pointee.next_in = UnsafeMutablePointer(mutating: bytes)
                    stream.pointee.avail_in = UInt32(source.count)
                    stream.pointee.next_out = target.bindMemory(to: UInt8.self).baseAddress
                    stream.pointee.avail_out = UInt32(target.count)
                    return work(stream, words.bindMemory(to: UInt8.self).baseAddress, UInt32(words.count))
                }
            }
        }
        return Arrival(status: status, output: output.prefix(trip.room - Int(stream.pointee.avail_out)),
                       unread: Int(stream.pointee.avail_in))
    }

    private static let streamSize = Int32(MemoryLayout<z_stream>.size)

    static func packed(_ data: Data, dictionary: Data) throws -> Data {
        // Never larger than the input by more than a few bytes a block, plus the end of the stream.
        let trip = Trip(input: data, dictionary: dictionary, room: data.count + data.count / 100 + 64)
        let made = run(trip, start: { stream in
            deflateInit2_(stream, Z_BEST_COMPRESSION, Z_DEFLATED, -MAX_WBITS, 8, Z_DEFAULT_STRATEGY,
                          ZLIB_VERSION, streamSize)
        }, work: { stream, words, count in
            deflateSetDictionary(stream, words, count)
            return deflate(stream, Z_FINISH)
        }, end: deflateEnd)
        guard made.status == Z_STREAM_END else { throw Failure.damaged }
        return made.output
    }

    /// Never writes past `limit` bytes, whatever the data says it holds, and refuses data that stops early or has
    /// anything after its end.
    static func unpacked(_ data: Data, dictionary: Data, atMost limit: Int) throws -> Data {
        let made = run(Trip(input: data, dictionary: dictionary, room: limit), start: { stream in
            inflateInit2_(stream, -MAX_WBITS, ZLIB_VERSION, streamSize)
        }, work: { stream, words, count in
            inflateSetDictionary(stream, words, count)
            return inflate(stream, Z_FINISH)
        }, end: inflateEnd)
        if made.status == Z_STREAM_END, made.unread == 0 { return made.output }
        throw made.output.count == limit ? Failure.tooLarge : Failure.damaged
    }

    static func letters(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    static func data(_ letters: String) -> Data? {
        let standard = letters.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        return Data(base64Encoded: standard + String(repeating: "=", count: (4 - standard.count % 4) % 4))
    }
}
