#if DEBUG
import Foundation
import SwiftData

/// A loop with a saved piece, for the UI tests that open *Name the notes* (ADR 0235, build order 4) and
/// *Watch it on the neck* (ADR 0254).
///
/// Nothing drove the sheet before this, so a change to it could only be checked by eye, and ADR 0235
/// moves its neck into a shared editor. The route in needs a song with a loop that has a piece, and the
/// simulator's store is shared by the whole suite, so the seed is **its own song**, found by its own id:
///
/// - under `-uiTesting -seedNamingPiece` it is put in, or put back as it was: six unnamed notes on
///   *Verse riff*, no piece on *Chorus bend* and no earlier versions (the counting test saves one, ADR
///   0374, and the versions test keeps a copy, ADR 0375), no snags, no notes in its loops' Journals (the
///   snag line test writes one, ADR 0238), no drills linked (the Exercises row test links one, ADR 0309),
///   no loop or marker but the demo's own (the saving test makes one of each, ADR 0318, and the copy test a
///   copy, ADR 0310), and *Verse riff*'s tempos as the demo has them, so no command (the *Set as command*
///   test sets one, ADR 0359);
/// - under `-uiTesting -seedWatchPiece` the same, with the six placed on the neck, since *Watch it on the
///   neck* has no door for a piece with nothing on it;
/// - under `-uiTesting -seedGrownLoop` the same song, the piece counted over only the first half of *Verse
///   riff* with the three notes there, as if the loop had grown since (ADR 0376); under `-seedOverhang`, the
///   six notes and two more past the loop's end, as if it had been shortened;
/// - under `-uiTesting -keepSeededSong` it's left as the last launch left it, for a test that closes the app
///   and opens it again (ADR 0318 D9);
/// - under `-uiTesting` alone it is **taken out**. The *Start here* card shows only in an empty library,
///   and two tests start from it, so a song left behind by a naming run that failed halfway would fail
///   them too. Every other test's launch cleans up, whatever the last run did.
///
/// A copy of the demo song, so its audio is the generated arpeggio and needs no file.
enum NamingPieceSeed {

    static let sourceID = "uitest-naming"
    static let title = "Naming test"
    static let loopName = "Verse riff"
    static let noteCount = 6

    enum Action: Equatable { case seed, seedFretted, seedGrown, seedOverhang, remove, none }

    /// What this launch does with the seed. Split out so it's tested: the removal is what keeps the rest
    /// of the suite clean, and nothing else would notice if it stopped.
    static func action(for arguments: [String]) -> Action {
        guard arguments.contains(UITestHooks.launchArgument),
              !arguments.contains(UITestHooks.keepSeededSongArgument) else { return .none }
        if arguments.contains(UITestHooks.watchPieceArgument) { return .seedFretted }
        if arguments.contains(UITestHooks.grownLoopArgument) { return .seedGrown }
        if arguments.contains(UITestHooks.overhangArgument) { return .seedOverhang }
        return arguments.contains(UITestHooks.namingPieceArgument) ? .seed : .remove
    }

    /// The six notes on the neck, for *Watch it on the neck*: G5, hammered on to G7, B5, B8 bent a whole
    /// step, B5, G7. Strings highest-first, so the G is 2 and the B is 1.
    static let placedLabels: [PieceLabel] = [
        .fretted(string: 2, fret: 5),
        .fretted([FrettedNote(string: 2, fret: 7)], into: .legato),
        .fretted(string: 1, fret: 5),
        .fretted([FrettedNote(string: 1, fret: 8, bend: 2)], into: nil),
        .fretted(string: 1, fret: 5),
        .fretted(string: 2, fret: 7)
    ]

    /// The piece it starts from: `noteCount` notes inside *Verse riff*, unnamed or placed on the neck
    /// (`placedLabels`), on a guitar in standard tuning whatever the tuner says, so a fret reads the same on
    /// every run.
    static func piece(duration: TimeInterval, start: Double, end: Double, placed: Bool = false) -> PieceTranscription {
        let from = start * duration
        let step = (end - start) * duration / Double(noteCount + 1)
        let standard = NamingTuning(instrument: .guitar, tuning: Instrument.guitar.standardTuning)
        let taps = (1...noteCount).map { note in
            PieceTranscription.Tap(seconds: from + step * Double(note), label: placed ? placedLabels[note - 1] : nil)
        }
        var piece = PieceTranscription(taps: taps, openMidi: standard.openMidi, tuningLabel: standard.label)
        piece.changedAt = .now
        piece.span = PieceSpan(start: from, end: end * duration)
        return piece
    }

    /// The piece for a resized loop (ADR 0376): for `.seedGrown`, counted over the first half of the loop,
    /// with the notes there; for `.seedOverhang`, two more notes past the loop's end, half a step apart, and
    /// counted over them. Any other action leaves it as it is.
    static func resized(_ piece: PieceTranscription, for action: Action) -> PieceTranscription {
        guard let span = piece.span, let last = piece.taps.last else { return piece }
        var resized = piece
        switch action {
        case .seedGrown:
            let half = span.start + (span.end - span.start) / 2
            resized.taps = piece.taps.filter { $0.seconds < half }
            resized.span = PieceSpan(start: span.start, end: half)
        case .seedOverhang:
            let step = span.end - last.seconds
            let past = [span.end + step, span.end + 2 * step].map { PieceTranscription.Tap(seconds: $0) }
            resized.taps = piece.taps + past
            resized.span = PieceSpan(start: span.start, end: span.end + 3 * step)
        default:
            break
        }
        return resized
    }

    @MainActor
    static func apply(to context: ModelContext, arguments: [String] = CommandLine.arguments) {
        let action = action(for: arguments)
        guard action != .none else { return }
        // In memory, not a `#Predicate`: a handful of songs, and no predicate trap to step in.
        let seeded = ((try? context.fetch(FetchDescriptor<Song>())) ?? []).filter { $0.sourceID == sourceID }
        // A loop's notes outlive it (ADR 0151), so they go first or a removed song leaves them in the Journal.
        for song in seeded {
            for loop in song.loops {
                loop.journal.forEach(context.delete)
                loop.journal = []
            }
        }
        switch action {
        case .remove:
            seeded.forEach(context.delete)
        case .seed, .seedFretted, .seedGrown, .seedOverhang:
            let song = seeded.first ?? insertSong(into: context)
            song.snags.forEach(context.delete)
            song.snags = []
            // As recorded (ADR 0305 D4): a test that raised it mustn't move the next one's notes.
            song.pitchShift = 0
            // No drills linked (ADR 0309 D3): a test that linked one and then failed mustn't change the
            // next one's count. Unlinking never deletes a drill.
            song.linkedExercises = []
            // No loop or marker but the demo's own (ADR 0310 D5, ADR 0318 D9): a test that made one and then
            // failed before removing it mustn't leave it for the next.
            let own = Song.sample()
            let loops = song.loops.filter { loop in !own.loops.contains { $0.name == loop.name } }
            song.loops.removeAll { loop in loops.contains { $0.uid == loop.uid } }
            loops.forEach(context.delete)
            let markers = song.markers.filter { marker in !own.markers.contains { $0.label == marker.label } }
            song.markers.removeAll { marker in markers.contains { $0.uid == marker.uid } }
            markers.forEach(context.delete)
            // One piece, on *Verse riff*, with no earlier versions (ADR 0374, ADR 0375): the counting test saves a
            // pass on the other loop, a pass saved over a piece keeps the old one, and the versions test keeps a
            // copy, so the next test mustn't find a second piece or a second version.
            for loop in song.loops {
                loop.keptTranscriptions = []
                if loop.name != loopName { loop.transcription = nil }
            }
            if let loop = song.loops.first(where: { $0.name == loopName }) {
                loop.transcription = resized(piece(duration: song.duration, start: loop.start, end: loop.end,
                                                   placed: action == .seedFretted), for: action)
                // The demo's tempos (ADR 0359 D4): the *Set as command* test sets one, and the next test
                // mustn't find the loop arming at that command or ramping from the warm-up it moved.
                if let demo = own.loops.first(where: { $0.name == loopName }) {
                    LoopTempoSnapshot(demo).restore(to: loop)
                }
            }
        case .none:
            return
        }
        context.saveOrLog()
    }

    @MainActor
    private static func insertSong(into context: ModelContext) -> Song {
        let song = Song.sample()
        song.title = title
        song.sourceID = sourceID
        context.insert(song)
        return song
    }
}
#endif
