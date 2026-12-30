import Foundation

/// What a metronome preset is made of and what *Update* would change (ADR 0346, ADR 0364), free of SwiftUI
/// and SwiftData so both can be unit-tested.

/// What a preset holds, and what the metronome is showing: a tempo and a bar (ADR 0346 D1), the
/// subdivision and the swing, and the band (ADR 0364 D1–D3).
struct MetronomePresetSetting: Equatable {
    let bpm: Int
    let signature: TimeSignature
    /// What each beat of the bar sounds as, downbeat first.
    let beats: [BeatState]
    let grouping: [Int]
    let subdivision: Subdivision
    let swing: Swing
    /// The band; `nil` in a preset saved before ADR 0364, which loads as the click alone (D4), and on a
    /// metronome with no band.
    let band: BandSetup?

    init(bpm: Int, signature: TimeSignature, beats: [BeatState], grouping: [Int],
         subdivision: Subdivision = .none, swing: Swing = .straight, band: BandSetup? = nil) {
        self.bpm = bpm
        self.signature = signature
        self.beats = beats
        self.grouping = grouping
        self.subdivision = subdivision
        self.swing = swing
        self.band = band
    }

    /// The line under a preset's name (ADR 0364 D8): "96 BPM · 4/4 · drone · chords · Rock". The parts
    /// that play, in the Mix page's order, the groove by its name, and *no click* when the click is off. A
    /// groove with none in this meter doesn't play, so it isn't named.
    var summary: String {
        (["\(bpm) BPM", signature.name] + playing).joined(separator: " · ")
    }

    private var playing: [String] {
        guard let band else { return [] }
        var words: [String] = []
        if !band.clickOn { words.append("no click") }
        if band.drone.isOn { words.append(BandSetup.Part.drone.name) }
        if band.chords.isOn { words.append(BandSetup.Part.chords.name) }
        let groove = DrumGroove.named(band.groove.groove)
        if band.groove.isOn, groove.fits(beatsPerBar: signature.beats) { words.append(groove.title) }
        return words
    }
}

/// A preset to be looked at away from a metronome, as one somebody sent is (ADR 0415 D3).
extension MetronomePresetSetting {

    /// One part of the band that plays, in the words its tile has.
    struct Part: Equatable, Identifiable {
        let name: String
        let value: String
        var id: String { name }
    }

    /// Whether this build has its meter and its groove. One that hasn't would count a bar the metronome can't be set to,
    /// or keep the groove by its name and rest (ADR 0389 D1).
    var isAllThisBuilds: Bool {
        guard TimeSignature.presets.contains(signature) else { return false }
        guard let groove = band?.groove.groove else { return true }
        return DrumGroove.all.contains { $0.id == groove }
    }

    /// As it's received (`BandSetup.asReceived`).
    var asReceived: MetronomePresetSetting {
        MetronomePresetSetting(bpm: bpm, signature: signature, beats: beats, grouping: grouping,
                               subdivision: subdivision, swing: swing, band: band?.asReceived)
    }

    /// The bar, as the metronome's own control names it.
    var feel: ClickFeel {
        var feel = ClickFeel(signature: signature)
        feel.load(signature, beats: beats, grouping: grouping, subdivision: subdivision, swing: swing)
        return feel
    }

    /// The bar in words, with what's been changed from the meter's own: *7/8 · 2+2+3 · ♫ · Swing light*.
    var bar: String { ([signature.name] + feel.summaryParts).joined(separator: " · ") }

    /// The parts that play, in the Mix page's order, with what each one plays. The click is there only when it's off,
    /// since a click is what a metronome is. A groove with none in this meter doesn't play, so it isn't there.
    var parts: [Part] {
        guard let band else { return [] }
        var parts: [Part] = []
        if !band.clickOn { parts.append(Part(name: "Click", value: "Off")) }
        if band.drone.isOn { parts.append(Part(name: "Drone", value: band.drone.summary)) }
        if band.chords.isOn {
            parts.append(Part(name: "Chords", value: band.chords.loop.summary(beatsPerBar: signature.beats)))
        }
        let groove = DrumGroove.named(band.groove.groove)
        if band.groove.isOn, groove.fits(beatsPerBar: signature.beats) {
            parts.append(Part(name: "Groove", value: groove.title))
        }
        return parts
    }
}

/// What *Update* would write to the loaded preset (ADR 0346 D4, ADR 0364 D7), and how the button says it.
struct MetronomePresetChange: Equatable {
    /// The tempo as it stands and as it would be written, or `nil` when it hasn't moved.
    let tempo: Tempo?
    /// What changes about the bar, in a word or two, or `nil` when the bar is the preset's.
    let bar: String?
    /// The subdivision by its name, or *swing*, or `nil` when both are the preset's.
    let feel: String?
    /// Each part whose switch or settings changed, in the Mix page's order, then *mix* for a level.
    let band: [String]

    struct Tempo: Equatable {
        let from: Int
        let to: Int
    }

    /// `nil` when the screen says what the preset says, so there is nothing to offer.
    init?(preset: MetronomePresetSetting, screen: MetronomePresetSetting) {
        tempo = preset.bpm == screen.bpm ? nil : Tempo(from: preset.bpm, to: screen.bpm)
        // The widest change names it: a new meter brings its own row and grouping, and a new grouping
        // refills the row.
        if preset.signature.name != screen.signature.name {
            bar = screen.signature.name
        } else if preset.grouping != screen.grouping {
            bar = BeatGrouping.label(screen.grouping)
        } else if preset.beats != screen.beats {
            bar = "beat row"
        } else {
            bar = nil
        }
        if preset.subdivision != screen.subdivision {
            feel = screen.subdivision == .none ? "no subdivision" : screen.subdivision.label.lowercased()
        } else {
            feel = preset.swing == screen.swing ? nil : "swing"
        }
        band = Self.bandWords(preset: preset.band, screen: screen.band)
        if tempo == nil, bar == nil, feel == nil, band.isEmpty { return nil }
    }

    /// A preset with no band reads as the click alone over what's on screen (ADR 0364 D4), so with a part
    /// on, *Update* offers to write the band in.
    private static func bandWords(preset: BandSetup?, screen: BandSetup?) -> [String] {
        guard let screen else { return [] }
        let kept = preset ?? BandSetup.clickAlone(over: screen)
        var words = screen.partsChanged(from: kept).map(\.name)
        if screen.levelsDiffer(from: kept) { words.append("mix") }
        return words
    }

    private var words: [String] { [bar, feel].compactMap { $0 } + band }

    /// "80 → 88 BPM, 7/8, drone".
    var summary: String {
        ([tempo.map { "\($0.from) → \($0.to) BPM" }].compactMap { $0 } + words).joined(separator: ", ")
    }

    /// The same for VoiceOver, which reads an arrow as nothing useful.
    var spokenSummary: String {
        ([tempo.map { "\($0.from) to \($0.to) beats per minute" }].compactMap { $0 } + words)
            .joined(separator: ", ")
    }
}
