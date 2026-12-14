import Foundation

/// **How the bar is counted and filled** (ADR 0326): the setters for the meter, the beat row, its
/// pattern and grouping, the subdivision and the swing. Each is one `ClickFeel` edit through
/// `changeFeel`, which decides when it lands. Split out of `StandaloneMetronomeEngine` like
/// `+Timeline`: the core file sits near the 400-line ceiling.
extension StandaloneMetronomeEngine {

    /// How the bar's beats group (ADR 0326), always summing to the meter's beats.
    var grouping: [Int] { feel.grouping }
    /// The swing, Straight whenever the subdivision can't swing.
    var swing: Swing { feel.swing }
    /// The pattern the row is, or `nil` when it's been edited beat by beat (*Custom*).
    var beatPattern: BeatPattern? { feel.pattern }

    /// Set the meter. Playing, the bar under way finishes and the new meter starts on the next
    /// downbeat (ADR 0325). A new meter brings its own row and grouping.
    func setTimeSignature(_ signature: TimeSignature) {
        changeFeel { $0.setSignature(signature) }
    }

    /// Set what each beat sounds as. Playing, it reaches the next beat not yet queued (ADR 0325). `nil`,
    /// or a row that doesn't fit the meter, plays the meter's own.
    func setBeatStates(_ states: [BeatState]?) {
        changeFeel { $0.setBeats(states) }
    }

    /// Load a saved bar (an exercise's meter, row and grouping) in one change, so a run or preview
    /// plays the bar as it was saved (ADR 0326 D7).
    func setBar(_ signature: TimeSignature, beats: [BeatState]?, grouping: [Int]?) {
        changeFeel { $0.setBar(signature, beats: beats, grouping: grouping) }
    }

    /// Put on a whole feel at once: the meter, the row, the grouping, the subdivision and the swing.
    /// One change, so playing, the bar's shape still waits for the next downbeat.
    func setFeel(_ feel: ClickFeel) {
        changeFeel { $0 = feel }
    }

    /// Put an exercise's click on (ADR 0365 D4): everything it plays, as it's stored. Every player of
    /// an exercise's click comes through here: its run, a routine block's preview and a freeform click.
    func setClick(of exercise: Exercise) {
        setFeel(exercise.clickFeel)
    }

    /// Set the sub-beat division. Like a meter, it changes the grid's shape, so playing, it starts
    /// on the next downbeat (ADR 0325).
    func setSubdivision(_ value: Subdivision) {
        changeFeel { $0.setSubdivision(value) }
    }

    /// One tap on a beat of the row: Accent → Beat → Ghost → Off. It reaches the next beat not yet
    /// queued, so a tap is heard at once (agreed 2026-11-30).
    func cycleBeat(at index: Int) {
        changeFeel { $0.cycleBeat(at: index) }
    }

    /// Set one beat of the row, for VoiceOver's adjustable action. It applies at once, as a tap does.
    func setBeat(_ state: BeatState, at index: Int) {
        changeFeel { $0.setBeat(state, at: index) }
    }

    /// Fill the row with a pattern. Like a tap, it applies at once.
    func applyPattern(_ pattern: BeatPattern) {
        changeFeel { $0.applyPattern(pattern) }
    }

    /// Regroup the bar. It waits for the next downbeat, as a meter does (agreed 2026-11-30).
    func setGrouping(_ grouping: [Int]) {
        changeFeel { $0.setGrouping(grouping) }
    }

    /// Set the swing. It moves only ticks not yet queued, so it applies at once.
    func setSwing(_ value: Swing) {
        changeFeel { $0.setSwing(value) }
    }
}
