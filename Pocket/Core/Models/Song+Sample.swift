import Foundation

extension Song {
    /// The demo song's id (`sample()` below).
    static let sampleSourceID = "sample"

    /// The ids the generated arpeggio plays under: the demo's, and in a debug build the copy of it
    /// `NamingPieceSeed` seeds for the UI tests, under an id of its own.
    #if DEBUG
    static let generatedSampleIDs: Set<String> = [sampleSourceID, NamingPieceSeed.sourceID,
                                                  ReceivedPackSeed.ownSourceID]
    #else
    static let generatedSampleIDs: Set<String> = [sampleSourceID]
    #endif

    /// Whether what plays for this song is the generated arpeggio rather than a recording: the demo,
    /// which has no file behind it by design.
    ///
    /// **Not `!hasImportedAudio`.** That was the test until ADR 0355, and it read *every* song with
    /// neither a copy nor a link as the demo. A song somebody sent arrives exactly like that (0355 D4),
    /// and so does a restored song that never had a copy, and both played a made-up arpeggio instead of
    /// asking for the file. The demo is told apart by its id now, as the starter track is
    /// (`isStarterTrack`); every other song without audio shows the missing-audio notice.
    var playsGeneratedSample: Bool { !hasImportedAudio && Song.generatedSampleIDs.contains(sourceID) }

    /// In-memory demo song — the generated arpeggio (`SampleToneGenerator`) is its
    /// audio. Used by previews and the DEBUG seeds; nothing inserts it at launch.
    /// `bookmark == nil` flags it as the sample (no real file behind it).
    ///
    /// **Every field here is fabricated on purpose, and names nobody real.** It ships in the
    /// binary, though since ADR 0383 no button inserts it: **Try the demo** adds *Binta*, the
    /// starter track, and this stays the song of the previews, the seeds and the manual's
    /// figures, which show it under our name. It used to be "Little Wing" by Jimi Hendrix,
    /// album "Axis: Bold as Love", in a collection called "Hendrix study". The audio was
    /// always a generated arpeggio, so nothing was ever reproduced — but a real artist's name
    /// and album carried as commercial demo content is a trademark and publicity question
    /// rather than a copyright one, and it is not one worth having. Keep this attributed to us.
    ///
    /// The loop and marker names are deliberately generic (`Verse riff`, `Chorus bend`,
    /// `Intro turnaround`, `Tricky bend`): the user manual navigates by them in roughly
    /// twenty figures, so they are the expensive half to rename and the half that never
    /// needed renaming.
    static func sample() -> Song {
        let duration: TimeInterval = 30
        let song = Song(title: "Slow Bend", artist: "Jack Trader",
                        album: "Demos", year: 2024, key: MusicalKey.gMinor.rawValue,
                        bpm: 76,
                        collections: ["Slow blues", "Bends & vibrato"],
                        comment: "Let the bends sit just under pitch on the way up.",
                        duration: duration, amplitudes: demoAmplitudes(count: 120),
                        ref: SongRef(id: sampleSourceID, source: .localFile, bookmark: nil))
        let loops = [
            Loop(name: "Verse riff", start: 0.29, end: 0.47, speed: 0.75, repeats: 4),
            Loop(name: "Chorus bend", start: 0.62, end: 0.71, speed: 1.0, repeats: 2)
        ]
        let markers = [
            Marker(seconds: 8, label: "Intro turnaround"),
            Marker(seconds: 22, label: "Tricky bend")
        ]
        song.loops = loops
        song.markers = markers
        for loop in loops where loop.song == nil { loop.song = song }
        for marker in markers where marker.song == nil { marker.song = song }
        return song
    }

    /// Deterministic, organic-looking amplitudes so the waveform reads as music
    /// before a real file's waveform is extracted (and for previews/screenshots).
    static func demoAmplitudes(count: Int) -> [Double] {
        (0..<count).map { index in
            let phase = Double(index)
            let envelope = 0.55 + 0.4 * sin(phase * 0.05)
            let detail = abs(sin(phase * 0.5) * cos(phase * 0.13)) + 0.3 * abs(sin(phase * 1.1))
            return min(1.0, max(0.06, envelope * detail))
        }
    }
}
