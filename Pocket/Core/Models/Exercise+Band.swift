import Foundation

/// **An exercise's band** (ADR 0368): the click's switch and level, the drone and the drums, kept in the
/// setup payload's `band` key as a preset keeps a band (D10, ADR 0364 D9). Read and written only here.
extension Exercise {

    /// The band it plays: as stored, or the band every exercise starts with, the click alone at full
    /// (D6). Read as an exercise keeps it (`BandSetup.forExercise`), so chords a later build stored on
    /// it don't reach this build's run.
    var band: BandSetup { metronomeSetup?.band?.forExercise ?? BandSetup() }

    /// Store a band (D10), as an exercise keeps it: the chords left behind (D7), and the click on unless
    /// the drone or the drums play (D5). Left out while it's the band a new exercise starts with, so an
    /// exercise nobody gave a band stores nothing new; written over what's there, so keys this build
    /// doesn't know survive.
    ///
    /// Not written at all when it's the band already read: every Start writes the setup, and a band a
    /// later build kept, with parts this build doesn't play on an exercise, would otherwise lose them to
    /// a run that changed nothing.
    func setBand(_ band: BandSetup) {
        let kept = band.forExercise
        guard kept != self.band else { return }
        var setup = metronomeSetup ?? MetronomeSetup()
        setup.band = kept == BandSetup() ? nil : kept
        metronomeSetupPayload = MetronomeSetup.payload(setup, over: metronomeSetupPayload)
    }

    /// The key the drill marks, which its drone follows (D4): a scale or arpeggio run's root, a triad
    /// run's key, a drawn drill's root. `nil` for a drill that marks none, as a picking run, and for every
    /// exercise that isn't a fretboard drill. Read off the drill as the board draws it, so the drone and
    /// the board can't disagree; that expands the drill, so the run screen reads it when the drill changes,
    /// not on every draw.
    var drillKey: Int? { fretboardDrill?.rootPitchClass }
}
