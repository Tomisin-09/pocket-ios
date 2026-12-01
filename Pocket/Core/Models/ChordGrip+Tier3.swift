import Foundation

// MARK: - Tier 3 grips (ADR 0329 — half-diminished, diminished 7, minor-major 7, minor 6, the 13th and the
// altered dominants)

extension ChordGrip {
    // Each is the standard chart shape at C, written low → high, with the root on the A string or the low
    // E. They're four- and five-string shapes; several reach a fret below the root and so climb an octave
    // at a low root, as the 9ths do (ADR 0101). They're named as `ChordNamer` already names these notes
    // (`nameSuffix`), so a placed grip and the caption that reads it agree.
    //
    //   A-shape                               E-shape
    //   m7♭5   x-3-4-3-4-x   C G♭ B♭ E♭        8-x-8-8-7-x    C B♭ E♭ G♭
    //   dim7   x-3-4-2-4-x   C G♭ A  E♭        8-x-7-8-7-x    C A  E♭ G♭
    //   mMaj7  x-3-5-4-4-3   C G  B  E♭ G      8-x-9-8-8-x    C B  E♭ G
    //   m6     x-3-x-2-4-3   C A  E♭ G         8-x-7-8-8-x    C A  E♭ G
    //   13     x-3-x-3-5-5   C B♭ E  A         8-x-8-9-10-x   C B♭ E  A
    //   7♭9    x-3-2-3-2-3   C E  B♭ D♭ G      8-x-8-9-8-9    C B♭ E  G  D♭
    //   7♯9    x-3-2-3-4-x   C E  B♭ D♯        none
    //   7♯5    x-3-x-3-5-4   C B♭ E  G♯        8-x-8-9-9-x    C B♭ E  G♯
    //   7alt   x-3-2-3-4-4   C E  B♭ D♯ G♯     none
    //
    // 7♯9 and 7alt are A-shape only, as sus2 is: the E-shape forms put the ♯9 on the high e three frets
    // past the rest of the hand. 7alt is voiced 7♯5♯9 (decided 2026-11-30): every note is in the altered
    // scale, and the ♯5 keeps it apart from 7♯9. The 13th leaves out the 5th and 9th, as a guitar 13 does.

    static let eShapeMin7flat5 = ChordGrip(name: "E-shape", rootString: .eRoot,
                                           offsets: [nil, -1, 0, 0, nil, 0], quality: .min7flat5)
    static let aShapeMin7flat5 = ChordGrip(name: "A-shape", rootString: .aRoot,
                                           offsets: [nil, 1, 0, 1, 0, nil], quality: .min7flat5)
    static let eShapeDim7 = ChordGrip(name: "E-shape", rootString: .eRoot,
                                      offsets: [nil, -1, 0, -1, nil, 0], quality: .dim7)
    static let aShapeDim7 = ChordGrip(name: "A-shape", rootString: .aRoot,
                                      offsets: [nil, 1, -1, 1, 0, nil], quality: .dim7)
    static let eShapeMinMaj7 = ChordGrip(name: "E-shape", rootString: .eRoot,
                                         offsets: [nil, 0, 0, 1, nil, 0], quality: .minMaj7)
    static let aShapeMinMaj7 = ChordGrip(name: "A-shape", rootString: .aRoot,
                                         offsets: [0, 1, 1, 2, 0, nil], quality: .minMaj7)
    static let eShapeMin6 = ChordGrip(name: "E-shape", rootString: .eRoot,
                                      offsets: [nil, 0, 0, -1, nil, 0], quality: .min6)
    static let aShapeMin6 = ChordGrip(name: "A-shape", rootString: .aRoot,
                                      offsets: [0, 1, -1, nil, 0, nil], quality: .min6)
    static let eShapeDom13 = ChordGrip(name: "E-shape", rootString: .eRoot,
                                       offsets: [nil, 2, 1, 0, nil, 0], quality: .dom13)
    static let aShapeDom13 = ChordGrip(name: "A-shape", rootString: .aRoot,
                                       offsets: [2, 2, 0, nil, 0, nil], quality: .dom13)
    static let eShapeDom7flat9 = ChordGrip(name: "E-shape", rootString: .eRoot,
                                           offsets: [1, 0, 1, 0, nil, 0], quality: .dom7flat9)
    static let aShapeDom7flat9 = ChordGrip(name: "A-shape", rootString: .aRoot,
                                           offsets: [0, -1, 0, -1, 0, nil], quality: .dom7flat9)
    static let aShapeDom7sharp9 = ChordGrip(name: "A-shape", rootString: .aRoot,
                                            offsets: [nil, 1, 0, -1, 0, nil], quality: .dom7sharp9)
    static let eShapeDom7sharp5 = ChordGrip(name: "E-shape", rootString: .eRoot,
                                            offsets: [nil, 1, 1, 0, nil, 0], quality: .dom7sharp5)
    static let aShapeDom7sharp5 = ChordGrip(name: "A-shape", rootString: .aRoot,
                                            offsets: [1, 2, 0, nil, 0, nil], quality: .dom7sharp5)
    static let aShapeDom7alt = ChordGrip(name: "A-shape", rootString: .aRoot,
                                         offsets: [1, 1, 0, -1, 0, nil], quality: .dom7alt)

    /// Tier 3 (ADR 0329): the nine chord types, each on both root strings where a chart plays it there.
    /// Quality by quality, E-shape first, as Tier 1 orders its families.
    static let tier3: [ChordGrip] = [
        .eShapeMin7flat5, .aShapeMin7flat5, .eShapeDim7, .aShapeDim7, .eShapeMinMaj7, .aShapeMinMaj7,
        .eShapeMin6, .aShapeMin6, .eShapeDom13, .aShapeDom13, .eShapeDom7flat9, .aShapeDom7flat9,
        .aShapeDom7sharp9, .eShapeDom7sharp5, .aShapeDom7sharp5, .aShapeDom7alt
    ]
}
