import Foundation
import Observation

/// Plays what's tapped on the Groove and Chords pages before Start (`BandPreview`, ADR 0430 D4), on a metronome engine of its
/// own, so a tap is heard exactly as Start would play it and the metronome behind the sheet is never touched: its tempo, its
/// time and its practice stay as they were.
///
/// One thing at a time: a new tap stops the last. It never plays over the metronome, which is heard instead, and never
/// unseen: the sheet stops it as its page changes, as it closes and as the app goes to the background.
@MainActor
@Observable
final class BandPreviewPlayer {

    /// What's sounding, from the tap until its last beat has been heard or it's stopped: what a button reads Stop for.
    private(set) var subject: BandPreview.Subject?
    /// The bar of the Chords page's strip being heard.
    private(set) var bar: Int?

    /// Made on the first tap, or as a page gets its sounds ready. A test reads it.
    @ObservationIgnored private(set) var engine: StandaloneMetronomeEngine?
    @ObservationIgnored private var playing: Task<Void, Never>?
    /// When what was last stopped has died away. A play begun sooner would cut it off, which is heard as a click.
    @ObservationIgnored private var quiet: ContinuousClock.Instant = .now

    /// Covers the longest damping, the keys', and the look-ahead before it begins.
    static let settleSeconds = 0.15
    /// How long a groove's cymbals ring on after its last beat: the ride is 30 to 37 dB down by then.
    static let ringSeconds = 3.0
    /// How long past its time a play may go on for. On a phone whose sound has stopped the last beat is never heard.
    static let graceSeconds = 2.0

    /// A part of the band whose recordings a page needs.
    enum Part: Equatable, Sendable {
        case drums
        case chords(ChordSound)
    }

    /// Load a part's recordings, as its page opens, so the first tap is heard at once. The drums' are loaded for either page,
    /// for a rhythm to be heard with them, and the chords' are let go on the drums'.
    func getReady(_ part: Part) {
        let engine = opened()
        engine.groove?.staysLoaded = true
        guard engine.transport == .stopped else { return }
        engine.groove?.change { $0.isOn = part == .drums }
        engine.chords?.change { settings in
            settings.isOn = part != .drums
            if case .chords(let sound) = part { settings.loop.sound = sound }
        }
    }

    /// Play what was tapped, unless `metronome` is going: then the change is heard there. `nil`, from a tap that leaves
    /// nothing to hear, stops what was sounding.
    func hear(_ preview: BandPreview?, under metronome: StandaloneMetronomeEngine) {
        guard !metronome.isPlaying else { return }
        stop()
        guard let preview else { return }
        LoneClick.shared.end(givingWay: true)
        let engine = opened()
        subject = preview.subject
        playing = Task { [weak self] in await self?.play(preview, on: engine) }
    }

    /// Stop what's sounding, as a hand on the strings or the cymbals would.
    func stop() {
        playing?.cancel()
        playing = nil
        if let engine { rest(engine) }
        finish()
    }

    private func rest(_ engine: StandaloneMetronomeEngine) {
        guard engine.transport != .stopped else { return }
        engine.stop()
        quiet = .now + .seconds(Self.settleSeconds)
    }

    private func finish() {
        if subject != nil { subject = nil }
        if bar != nil { bar = nil }
    }

    private func opened() -> StandaloneMetronomeEngine {
        if let engine { return engine }
        let made = StandaloneMetronomeEngine(band: .preview)
        engine = made
        return made
    }

    private func play(_ preview: BandPreview, on engine: StandaloneMetronomeEngine) async {
        if quiet > .now { try? await Task.sleep(until: quiet, clock: .continuous) }
        guard !Task.isCancelled else { return }
        engine.setUp(for: preview)
        await engine.waitForTheBand()
        guard !Task.isCancelled else { return }
        engine.start()              // iOS may refuse, with a call on, and then it isn't playing
        let seconds = Double(preview.beats) * 60 / Double(preview.bpm)
        let latest = ContinuousClock.now + .seconds(seconds + Self.graceSeconds)
        // The beats go on being counted past the last one played, so this ends as the next would begin.
        while engine.isPlaying, engine.currentBeat < preview.beats, .now < latest {
            let heard = preview.shownBar(engine.stage.loopBar?.bar)
            if heard != bar { bar = heard }
            try? await Task.sleep(for: .milliseconds(20))
            guard !Task.isCancelled else { return }
        }
        finish()
        if preview.groove != nil, engine.isPlaying { try? await Task.sleep(for: .seconds(Self.ringSeconds)) }
        guard !Task.isCancelled else { return }
        rest(engine)                // paused by a call, too: nothing picks a preview up again
    }
}

private extension StandaloneMetronomeEngine {
    /// What `preview` plays, where it ends, and no click.
    func setUp(for preview: BandPreview) {
        setFeel(preview.feel)
        setBPM(preview.bpm)
        setClickMuted(true)
        groove?.barsToAFill = 2
        groove?.barsToPlay = preview.beats / preview.feel.signature.beats
        groove?.change { settings in
            settings.isOn = preview.groove != nil
            settings.fills = preview.playsFill
            if let name = preview.groove { settings.groove = name }
        }
        chords?.change { settings in
            settings.isOn = preview.chords != nil
            if let loop = preview.chords { settings.loop = loop }
        }
        scheduler.withTimeline { $0.endBeat = preview.endBeat }
    }
}
