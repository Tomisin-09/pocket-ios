@testable import Pocket

extension ChordLoop {
    /// A loop of one chord a bar (`nil` an empty bar), as every loop was before ADR 0372 split them.
    init(chords: [LoopChord?], key: Int, rhythm: ChordRhythm) {
        self.init(bars: chords.map { LoopBar($0) }, key: key, rhythm: rhythm)
    }
}
