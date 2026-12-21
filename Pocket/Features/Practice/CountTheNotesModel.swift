import SwiftData
import SwiftUI

/// What the **Name the notes** sheet is naming: the piece saved on the loop. Since ADR 0234 D1 that's the
/// only thing it names. A pass is saved first, so names are never left on scratch paper that Clear or the
/// twelve-pass cap can throw away. `Identifiable` so it drives a `.sheet(item:)` at `EarTrainingView`'s
/// body root.
struct NamingRequest: Identifiable, Equatable {
    let taps: [PieceTranscription.Tap]
    /// The strings a saved piece's frets were placed on, so editing it reads them against the same
    /// strings even if the tuner's tuning has changed since. `nil` means use the tuner's.
    var openMidi: [Int]?
    var tuningLabel: String?
    /// The loop's region in song seconds, so *Missed a note?* never plays past it (ADR 0231).
    var region: ClosedRange<TimeInterval>?
    /// The note it opens on, 0-based: the first, or the one a snag is on (ADR 0234 D7).
    var startAt = 0
    /// **Naming in another key** (ADR 0305 D5): set when Active listening is shifted. The pass starts
    /// from the saved piece's taps with no names, the sheet says the names aren't kept, and Done keeps
    /// nothing. `nil` at the recording's own pitch.
    var shifted: HeardKey?
    /// **Frets placed before the song's shift changed** (ADR 0305 Q5): the sheet offers to move them on
    /// their strings. `nil` when they already match what you hear.
    var refret: PieceRefret?
    /// **Which version** it names (ADR 0375 D4): the one in use, unless it was opened from Versions. For a
    /// copy, the version it was copied from.
    var version: PieceVersion = .inUse
    /// **A copy** made by *Play it another way* (D5): it opens on Fret & string, and Done keeps it as the
    /// newest earlier version, if any of its names changed. Cancel leaves no copy.
    var isCopy = false

    var id: String {
        if let shifted { return "shifted\(shifted.shift)" }
        if isCopy { return "copy-\(version.tag)" }
        return version == .inUse ? "saved" : version.tag
    }

    /// The line under the sheet's subtitle when it isn't naming the one in use (D4, D5), or `nil`.
    var versionLine: String? {
        if isCopy { return "A copy to play another way. Place each note where you'd play it this time." }
        guard version != .inUse else { return nil }
        return "A version you're not using. The song map keeps showing the one in use."
    }
}

/// What the sheet hands back on Done: the taps, named, with any taken out or added (ADR 0231), and the
/// strings any fret was placed on.
struct NamingResult: Equatable {
    let taps: [PieceTranscription.Tap]
    let openMidi: [Int]
    let tuningLabel: String
}

/// The state behind **Count the notes** in Active listening (ADR 0225). One per ear-training visit, owned
/// by `EarTrainingView` so the section, the pass rows and the naming sheet share it, and so the sheet can
/// sit at the view's body root.
///
/// Nothing here is saved until **Save**. The taps of a visit are scratch paper; a save copies one pass
/// onto the loop as its piece, which the Journal lists under Pieces (ADR 0229). Naming starts from there,
/// never from a pass (ADR 0234 D1).
///
/// **Counting a new part** (ADR 0376 D3, `part`): the loop has grown since its piece was counted, and only the
/// part it grew by, with a lead-in, plays. The rows, the beats and the dots follow what plays, a tap in the
/// lead-in isn't counted, and Save adds the pass to the piece instead of replacing it (D4). The host keeps
/// one of these per part, beside the loop's own, so its passes last the visit too.
@MainActor
@Observable
final class CountTheNotesModel: Identifiable {

    let loop: Loop
    /// The part being counted, or `nil` for the whole loop.
    let part: PieceFit.NewPart?

    private(set) var passes = TapPasses()
    /// The pass the player picked by tapping its row, if any.
    var selectedPassID: Int?
    /// Which pass of this run the loop is playing now, from 0, while it plays. Set by the live row, which is
    /// the only view that reads the clock every frame (ADR 0153).
    private var liveRunPass: Int?
    /// The number of the pass playing now. **Worked out each time, never stored**: the live row, on the sheet,
    /// can report before the screen behind it says a run has started, and a number stored then was the last
    /// run's. It named the pass just counted, so that left the list and Save turned off.
    var livePassID: Int? { liveRunPass.map { passes.id(forRunPass: $0) } }
    /// What the last Clear removed, until the next tap makes Undo meaningless.
    private(set) var cleared: [TapPasses.Pass]?
    /// The sheet's subject while it's open.
    var naming: NamingRequest?
    /// Briefly true after a tap, to flash the pad.
    private(set) var flashToken = 0
    /// Briefly true after a tap on the pad while stopped, to say why nothing counted.
    private(set) var nudgeToken = 0
    /// Why the last nudge was: nothing playing, or a tap in a new part's lead-in (ADR 0376 D3).
    private(set) var nudgedInLead = false

    init(loop: Loop, part: PieceFit.NewPart? = nil) {
        self.loop = loop
        self.part = part
    }

    /// Built on first read, not in `init`: `EarTrainingView` creates one of these per `init`, which runs
    /// on every parent render, and `State` keeps only the first. A whole-song beat grid per render
    /// would be a cost for nothing.
    @ObservationIgnored private var gridCache: CountGrid??

    /// The song's beats around this region, or `nil` when it has no grid to show.
    var grid: CountGrid? {
        if let gridCache { return gridCache }
        let song = loop.song
        let built = CountGrid(tempo: song?.tempoBPM, beatMap: song?.beatTimes ?? [],
                              anchors: song?.downbeatAnchors ?? [],
                              beatsPerBar: song?.beatsPerBar ?? 4, duration: song?.duration ?? 0,
                              regionStart: regionStart, regionEnd: regionStart + regionLength)
        gridCache = .some(built)
        return built
    }

    // MARK: - Reading

    /// The region's start and length in song seconds, for placing dots: what plays, so a new part's with
    /// its lead-in (ADR 0376 D3).
    var regionStart: TimeInterval { part?.played.lowerBound ?? loop.startSeconds }
    var regionLength: TimeInterval {
        part.map { $0.played.upperBound - $0.played.lowerBound } ?? loop.regionSeconds
    }

    /// Where a tap sits across the region, 0…1.
    func fraction(of seconds: TimeInterval) -> Double {
        guard regionLength > 0 else { return 0 }
        return ((seconds - regionStart) / regionLength).clamped(to: 0...1)
    }

    /// The pass that Save and the readout act on: the picked row if it still exists and
    /// isn't the one playing, else the newest finished pass.
    var targetPass: TapPasses.Pass? {
        if let selectedPassID, selectedPassID != livePassID, let picked = passes.pass(id: selectedPassID) {
            return picked
        }
        return passes.passes.last { $0.id != livePassID }
    }

    /// How many taps the live pass has so far.
    var liveCount: Int { livePassID.flatMap { passes.pass(id: $0)?.count } ?? 0 }

    /// The rows to draw under the pad, newest first: finished passes only (the live one has its own row).
    var finishedRows: [TapPasses.Pass] {
        Array(passes.passes.filter { $0.id != livePassID }.suffix(4).reversed())
    }

    /// Whether the song's spelling of accidentals comes from its key or the player's preference.
    var spelling: NoteSpelling { Self.spelling(for: loop) }

    /// The spelling for what you're hearing (ADR 0305 D3): the heard key's, when Active listening has
    /// moved it and the song has a key, else the song's own.
    func spelling(hearing heard: HeardKey) -> NoteSpelling {
        heard.isShifted ? heard.spelling ?? spelling : spelling
    }

    /// The same, for a loop the Journal is showing a piece of (ADR 0229).
    /// Spelled for the key you hear, the song's shift included (ADR 0305 D5).
    static func spelling(for loop: Loop) -> NoteSpelling {
        loop.song.flatMap { NoteSpelling.forMusicalKey($0.heardKey) } ?? AppSettings.accidentalPreference
    }

    // MARK: - Tapping

    /// A new run of the loop: its passes number on from the last.
    func loopStarted() { passes.beginRun() }

    func loopStopped() { liveRunPass = nil }

    /// Called by the live row whenever the pass it's drawing changes.
    func noteLive(runPass: Int?) { liveRunPass = runPass }

    /// The tap pad's touch-down. Counts only while the loop plays, and counting a new part, only in the part
    /// (ADR 0376 D3); otherwise it says why.
    func tap(clock: LoopClockReading?) {
        guard let clock, let instant = TapTally.instant(at: clock) else {
            nudgedInLead = false
            nudgeToken += 1
            return
        }
        if let part, !part.counts(instant.seconds) {
            nudgedInLead = true
            nudgeToken += 1
            return
        }
        passes.record(instant)
        cleared = nil
        flashToken += 1
    }

    // MARK: - Clear, with undo

    func clear() {
        let removed = passes.clear()
        cleared = removed.isEmpty ? nil : removed
        selectedPassID = nil
    }

    func undoClear() {
        guard let cleared else { return }
        passes.restore(cleared)
        self.cleared = nil
    }

    // MARK: - Naming

    /// Open Name the notes on the piece in use, at `note` if it's one of its taps. There's nothing to name
    /// until a pass is saved.
    ///
    /// **In another key** (ADR 0305 D5), it opens a fresh pass over the same taps instead: the saved names
    /// are the answer, so none come with it, and the strings are the tuner's, not the piece's.
    ///
    /// **At the song's own shift** it opens the piece as you hear it (`heardTranscription`), and offers to
    /// move frets placed before the shift changed (Q5).
    func nameSaved(at note: Int = 0, hearing heard: HeardKey? = nil) {
        naming = request(for: .inUse, at: note, hearing: heard)
    }

    /// What Name the notes opens on for `version` (ADR 0375 D4), or `nil` when there's no piece there. **In
    /// another key** (ADR 0305 D5) it's a fresh pass over the same taps, which keeps nothing; Versions isn't
    /// offered there, so that's only ever the piece in use. A **copy** (D5) starts with the names it's
    /// copied with.
    func request(for version: PieceVersion, at note: Int = 0, hearing heard: HeardKey? = nil,
                 copy: Bool = false) -> NamingRequest? {
        guard let piece = loop.heardPiece(version) else { return nil }
        let startAt = piece.taps.indices.contains(note) ? note : 0
        if let heard, heard.isShifted {
            return NamingRequest(taps: piece.taps.map { PieceTranscription.Tap(seconds: $0.seconds) },
                                 region: region, startAt: startAt, shifted: heard, version: version)
        }
        let refret = PieceRefret.offer(for: piece, playerStrings: Self.tunerTuning().openMidi,
                                       songShift: loop.song?.heardShift ?? 0)
        return NamingRequest(taps: piece.taps, openMidi: piece.openMidi, tuningLabel: piece.tuningLabel,
                             region: region, startAt: startAt, refret: refret, version: version, isCopy: copy)
    }

    /// The loop's region, or `nil` for one with no length.
    private var region: ClosedRange<TimeInterval>? { loop.boundsInSeconds }

    /// The sheet's Done. The version it named is edited in place, the one in use or an earlier one (ADR
    /// 0375 D4), which is the only way a saved piece ever changes short of saving another pass over it. An
    /// edit that changed something re-dates it, so the Journal moves it to the day it changed (ADR 0229).
    /// A copy (D5) is kept as the newest earlier version, and only if a name changed: left as it was, it
    /// would be the version it came from again.
    ///
    /// A pass named in another key keeps nothing (ADR 0305 D5, Q2): it's your version, not the recording's,
    /// and saving it would replace the names made at the lick's own pitch.
    ///
    /// Named at the song's own shift, it's saved against the recording (D5): the frets as placed, the
    /// strings and every name said by ear moved down by the shift, so *Standard* at +1 saves as *Half step
    /// down*.
    ///
    /// Returns false only when there was something to keep and its save failed (ADR 0318).
    @discardableResult
    func finishNaming(_ request: NamingRequest, result: NamingResult, context: ModelContext) -> Bool {
        guard request.shifted == nil else { return true }
        guard !result.taps.isEmpty, let before = loop.heardPiece(request.version) else { return true }
        var piece = before
        piece.taps = result.taps.sorted { $0.seconds < $1.seconds }
        stampTuning(on: &piece, openMidi: result.openMidi, label: result.tuningLabel)
        guard piece != before else { return true }
        piece.changedAt = .now
        if request.isCopy {
            // The player's own now, even when the map wrote the one it came from (ADR 0310).
            piece.copiedAt = nil
            loop.keepHeardCopy(piece)
        } else {
            loop.setHeardPiece(request.version, piece)
        }
        return context.saveOrLog()
    }

    // MARK: - Saving

    /// Put the target pass on the loop as its piece, dated now, with nothing named yet: naming starts
    /// from the saved piece (ADR 0234 D1), so there are no frets to record a tuning for. A piece already
    /// there is kept as an earlier version (ADR 0233 D3), so nothing is lost and nothing needs asking. **No
    /// Journal line** (ADR 0229): the Journal lists the piece in use under Pieces, so a line per save would
    /// only pile up copies.
    ///
    /// Returns false only when its save failed (ADR 0318). The pass is on the loop either way, so a retry
    /// saves the context rather than calling this again, which would keep a second copy.
    ///
    /// The piece records the loop's bounds as its span (ADR 0376 D1). **Counting a new part**, the pass joins
    /// the piece in use instead (D4), which is kept as it was as an earlier version all the same.
    @discardableResult
    func save(context: ModelContext) -> Bool {
        guard let pass = targetPass, !pass.taps.isEmpty else { return true }
        if let part {
            loop.addToPiece(pass.taps, part: part)
        } else {
            var piece = PieceTranscription(taps: pass.taps.map { PieceTranscription.Tap(seconds: $0.seconds) })
            piece.changedAt = .now
            piece.span = loop.boundsInSeconds.map(PieceSpan.init)
            loop.pieceVersions.save(piece)
        }
        guard context.saveOrLog() else { return false }
        haptic(.success)
        return true
    }

    /// **No new notes** (ADR 0376 D5): the piece covers the part now, and nothing is added. Returns false only
    /// when its save failed (ADR 0318).
    @discardableResult
    func saveNothingNew(context: ModelContext) -> Bool {
        guard let part else { return true }
        loop.coverWithPiece(part)
        return context.saveOrLog()
    }

    /// Record which strings the frets were placed on, only when there are frets to read against them.
    private func stampTuning(on piece: inout PieceTranscription, openMidi: [Int], label: String) {
        piece.openMidi = piece.hasFrettedLabels ? openMidi : nil
        piece.tuningLabel = piece.hasFrettedLabels ? label : nil
    }

    /// The tuner's instrument and tuning (ADR 0115), the one place a player says what they play.
    static func tunerTuning() -> (openMidi: [Int], label: String) {
        let instrument = AppSettings.tunerInstrument
        let name = UserDefaults.standard.string(forKey: AppSettings.Key.tunerTuning)
            ?? instrument.standardTuning.name
        let tuning = instrument.tuning(named: name)
        return (tuning.engineOpenMidi, "\(instrument.displayName) · \(tuning.name)")
    }
}
