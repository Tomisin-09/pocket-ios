import Foundation

/// What a metronome preset is made of and what *Update* would change (ADR 0346), free of SwiftUI and
/// SwiftData so both can be unit-tested.

/// A tempo and a bar: what a preset holds, and what the metronome is showing.
struct MetronomePresetSetting: Equatable {
    let bpm: Int
    let signature: TimeSignature
    /// What each beat of the bar sounds as, downbeat first.
    let beats: [BeatState]
    let grouping: [Int]

    /// The line under a preset's name: "88 BPM · 7/8".
    var summary: String { "\(bpm) BPM · \(signature.name)" }
}

/// What *Update* would write to the loaded preset (ADR 0346 D4), and how the button says it.
struct MetronomePresetChange: Equatable {
    /// The tempo as it stands and as it would be written, or `nil` when it hasn't moved.
    let tempo: Tempo?
    /// What changes about the bar, in a word or two, or `nil` when the bar is the preset's.
    let bar: String?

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
        if tempo == nil, bar == nil { return nil }
    }

    /// "80 → 88 BPM, 7/8".
    var summary: String {
        [tempo.map { "\($0.from) → \($0.to) BPM" }, bar].compactMap { $0 }.joined(separator: ", ")
    }

    /// The same for VoiceOver, which reads an arrow as nothing useful.
    var spokenSummary: String {
        [tempo.map { "\($0.from) to \($0.to) beats per minute" }, bar].compactMap { $0 }
            .joined(separator: ", ")
    }
}
