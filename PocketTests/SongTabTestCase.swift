import AVFoundation
import SwiftData
import XCTest
@testable import Pocket

/// What the tests of the song's tab are given (ADR 0386): loops with notes on them, a song of 100 s, and its player.
/// It has no tests of its own.
///
/// Models are used **uninserted** (the XCTest-host insert trap, `docs/swiftdata-gotchas.md`).
@MainActor
class SongTabTestCase: XCTestCase {

    func loop(_ name: String, _ start: Double, _ end: Double, notes: [TimeInterval] = []) -> Loop {
        let loop = Loop(name: name, start: start, end: end, speed: 1, repeats: 1)
        if !notes.isEmpty {
            loop.transcription = PieceTranscription(taps: notes.map { .init(seconds: $0, label: .pitchClass(0)) })
        }
        return loop
    }

    /// Notes on the neck all through a loop of the 100 s song: six strings to a line.
    func riff(_ name: String, _ start: Double, _ end: Double, every step: TimeInterval) -> Loop {
        let riff = Loop(name: name, start: start, end: end, speed: 1, repeats: 1)
        riff.loopType = .riff
        riff.transcription = PieceTranscription(taps: (0..<Int((end - start) * 100 / step)).map {
            .init(seconds: start * 100 + Double($0) * step, label: .fretted(string: $0 % 6, fret: 10 + $0 % 5))
        }, openMidi: [64, 59, 55, 50, 45, 40])
        return riff
    }

    /// 100 s, with no grid: lines of 8 s.
    func song(_ loops: [Loop], markers: [Marker] = []) -> Song {
        let song = Song(title: "Slow Bend", duration: 100, ref: SongRef(id: "s1", source: .localFile, bookmark: nil))
        song.loops = loops
        for loop in loops { loop.song = song }
        song.markers = markers
        return song
    }

    func model(_ song: Song) throws -> WaveformPracticeModel {
        let container = try ModelContainer(for: Song.self, Loop.self, Marker.self, JournalEntry.self,
                                           configurations: .init(isStoredInMemoryOnly: true))
        return WaveformPracticeModel(song: song, context: container.mainContext)
    }

    func silence(seconds: Double) throws -> URL {
        let url = URL.temporaryDirectory.appending(path: "SongTab-\(UUID().uuidString).caf")
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 8000, channels: 1))
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        let frames = AVAudioFrameCount(8000 * seconds)
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
        buffer.frameLength = frames
        try file.write(from: buffer)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }
}
