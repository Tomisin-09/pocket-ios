import Foundation

/// **How the metronome's bar is counted and filled** (ADR 0326): the meter, what each beat sounds as,
/// how the beats group, the subdivision and the swing, with the rules that keep them consistent. The
/// engine holds one and writes it only through these methods, so the rules are tested here without
/// audio.
///
/// The rules:
/// - A new meter brings its own row and grouping (ADR 0325 D5). Subdivision and swing stay.
/// - A tap cycles one beat. A pattern fills the row.
/// - A new grouping refills the row with the pattern it was showing, or All when it was *Custom*:
///   picking a grouping says where the accents go.
/// - Swing needs Eighths or Sixteenths, and goes back to Straight without them.
/// - Offbeats needs a subdivision. Taking the subdivision away from a row with every beat off would
///   leave a silent metronome, so the row goes back to All.
struct ClickFeel: Equatable, Sendable {
    private(set) var signature: TimeSignature
    /// What each beat sounds as, downbeat first; always one per beat of the meter.
    private(set) var beats: [BeatState]
    /// The bar's groups; always sums to the meter's beats.
    private(set) var grouping: [Int]
    private(set) var subdivision: Subdivision = .none
    /// Always Straight when the subdivision can't swing.
    private(set) var swing: Swing = .straight

    init(signature: TimeSignature = .standard) {
        self.signature = signature
        beats = BeatState.defaults(for: signature)
        grouping = signature.defaultGrouping
    }

    /// The pattern the row is, or `nil` when it's been edited beat by beat (*Custom*).
    var pattern: BeatPattern? {
        BeatPattern.matching(beats, in: signature, grouping: grouping, subdivision: subdivision)
    }

    /// What each beat sounds as, for the click: `nil` for a beat that's off.
    var levels: [ClickLevel?] { beats.map(\.clickLevel) }

    /// What the Time & feel chip says after the meter's name, in order: the grouping where the meter
    /// offers a choice, the pattern unless it's All, the subdivision's glyph and the swing.
    var summaryParts: [String] {
        var parts: [String] = []
        if !signature.groupings.isEmpty { parts.append(BeatGrouping.label(grouping)) }
        if pattern != .all { parts.append(pattern?.label ?? "Custom") }
        if subdivision != .none { parts.append(subdivision.glyph) }
        if swing != .straight { parts.append("Swing \(swing.label.lowercased())") }
        return parts
    }

    /// The same, spoken: "Time signature 7/8, grouped 2+2+3, pattern Custom, subdivision Eighths,
    /// swing Light".
    var spokenSummary: String {
        var parts = ["Time signature \(signature.name)"]
        if !signature.groupings.isEmpty { parts.append("grouped \(BeatGrouping.label(grouping))") }
        if pattern != .all { parts.append("pattern \(pattern?.label ?? "Custom")") }
        parts.append("subdivision \(subdivision.label)")
        if swing != .straight { parts.append("swing \(swing.label)") }
        return parts.joined(separator: ", ")
    }

    // MARK: - Edits

    /// A new meter: its own row and grouping. The same meter again changes nothing, so an edited row
    /// survives a picker that re-sends the current value.
    mutating func setSignature(_ newValue: TimeSignature) {
        guard newValue != signature else { return }
        signature = newValue
        beats = BeatState.defaults(for: newValue)
        grouping = newValue.defaultGrouping
    }

    /// A row from outside (an exercise's stored one). `nil`, or one that doesn't fit the meter, plays
    /// the meter's own.
    mutating func setBeats(_ states: [BeatState]?) {
        beats = MetronomeSetup(beats: states).beatStates(for: signature)
    }

    /// Load a whole bar at once (an exercise's meter, row and grouping) without the refill a grouping
    /// pick does. Anything that doesn't fit the meter falls back to the meter's own.
    mutating func setBar(_ newSignature: TimeSignature, beats states: [BeatState]?, grouping groups: [Int]?) {
        signature = newSignature
        setBeats(states)
        grouping = groups.flatMap { newSignature.fits($0) ? $0 : nil } ?? newSignature.defaultGrouping
    }

    /// One tap on a beat: Accent → Beat → Ghost → Off → Accent.
    mutating func cycleBeat(at index: Int) {
        guard beats.indices.contains(index) else { return }
        beats[index] = beats[index].next
    }

    /// Set one beat (VoiceOver's adjustable action steps both ways).
    mutating func setBeat(_ state: BeatState, at index: Int) {
        guard beats.indices.contains(index) else { return }
        beats[index] = state
    }

    /// Fill the row with a pattern. One that isn't available here is ignored.
    mutating func applyPattern(_ pattern: BeatPattern) {
        guard pattern.isAvailable(in: signature, subdivision: subdivision) else { return }
        beats = pattern.row(grouping: grouping)
    }

    /// Regroup the bar and refill the row: with the pattern it showed, or All when it was *Custom*.
    /// A grouping that doesn't fit the meter is ignored.
    mutating func setGrouping(_ newValue: [Int]) {
        guard signature.fits(newValue), newValue != grouping else { return }
        let kept = pattern ?? .all
        grouping = newValue
        beats = kept.row(grouping: newValue)
    }

    mutating func setSubdivision(_ newValue: Subdivision) {
        subdivision = newValue
        if !Swing.applies(to: newValue) { swing = .straight }
        if newValue == .none, beats.allSatisfy({ $0 == .off }) {
            beats = BeatPattern.all.row(grouping: grouping)
        }
    }

    /// Swing, when the subdivision has pairs to swing; otherwise ignored.
    mutating func setSwing(_ newValue: Swing) {
        guard Swing.applies(to: subdivision) else { return }
        swing = newValue
    }

    /// Load a whole saved feel at once: a preset's bar, subdivision and swing (ADR 0364 D3, D4). The
    /// subdivision and swing go first and the bar last, so the bar lands as it was saved: taking the
    /// subdivision away refills a row whose beats are all off, which would otherwise undo a saved one.
    mutating func load(_ newSignature: TimeSignature, beats states: [BeatState]?, grouping groups: [Int]?,
                       subdivision newSubdivision: Subdivision, swing newSwing: Swing) {
        setSubdivision(newSubdivision)
        setSwing(newSwing)
        setBar(newSignature, beats: states, grouping: groups)
    }
}
