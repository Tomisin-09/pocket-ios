import Foundation

// MARK: - Shells (ADR 0330 — a seventh chord's root, 3rd and 7th, with the 5th left out)

extension ChordGrip {
    // A shell isn't a chord type of its own: a C7 shell is a C7. So each grip's quality is the seventh it
    // voices, and it names itself as that chord ("C7"). Three strings, the root lowest. Each family is
    // named by its root string and its notes low to high, as a shell chart labels them ("1 3 7"). At C,
    // low string to high:
    //
    //   Root on E · 1 7 3     Root on A · 1 3 7     Root on D · 1 3 7      Root on D · 1 7 3
    //   maj7  8-x-9-9-x-x     x-3-2-4-x-x           x-x-10-9-12-x          x-x-10-x-12-12
    //   7     8-x-8-9-x-x     x-3-2-3-x-x           x-x-10-9-11-x          x-x-10-x-11-12
    //   m7    8-x-8-8-x-x     x-3-1-3-x-x           x-x-10-8-11-x          x-x-10-x-11-11
    //
    // They stay out of `curated`. A progression places the lowest-sitting curated grip of a quality (ADR
    // 0218 D4), and a shell sits lower than the barre, so *Use a progression* would start inserting shells
    // in place of the full chords it inserts today. A shape that reaches a fret below its root climbs an
    // octave at the bottom of the neck, as the 9ths do (ADR 0101).

    static let eShell173Maj7 = ChordGrip(name: "Root on E · 1 7 3", rootString: .eRoot,
                                         offsets: [nil, nil, 1, 1, nil, 0], quality: .maj7)
    static let eShell173Dom7 = ChordGrip(name: "Root on E · 1 7 3", rootString: .eRoot,
                                         offsets: [nil, nil, 1, 0, nil, 0], quality: .dom7)
    static let eShell173Min7 = ChordGrip(name: "Root on E · 1 7 3", rootString: .eRoot,
                                         offsets: [nil, nil, 0, 0, nil, 0], quality: .min7)
    static let aShell137Maj7 = ChordGrip(name: "Root on A · 1 3 7", rootString: .aRoot,
                                         offsets: [nil, nil, 1, -1, 0, nil], quality: .maj7)
    static let aShell137Dom7 = ChordGrip(name: "Root on A · 1 3 7", rootString: .aRoot,
                                         offsets: [nil, nil, 0, -1, 0, nil], quality: .dom7)
    static let aShell137Min7 = ChordGrip(name: "Root on A · 1 3 7", rootString: .aRoot,
                                         offsets: [nil, nil, 0, -2, 0, nil], quality: .min7)
    static let dShell137Maj7 = ChordGrip(name: "Root on D · 1 3 7", rootString: .dRoot,
                                         offsets: [nil, 2, -1, 0, nil, nil], quality: .maj7)
    static let dShell137Dom7 = ChordGrip(name: "Root on D · 1 3 7", rootString: .dRoot,
                                         offsets: [nil, 1, -1, 0, nil, nil], quality: .dom7)
    static let dShell137Min7 = ChordGrip(name: "Root on D · 1 3 7", rootString: .dRoot,
                                         offsets: [nil, 1, -2, 0, nil, nil], quality: .min7)
    static let dShell173Maj7 = ChordGrip(name: "Root on D · 1 7 3", rootString: .dRoot,
                                         offsets: [2, 2, nil, 0, nil, nil], quality: .maj7)
    static let dShell173Dom7 = ChordGrip(name: "Root on D · 1 7 3", rootString: .dRoot,
                                         offsets: [2, 1, nil, 0, nil, nil], quality: .dom7)
    static let dShell173Min7 = ChordGrip(name: "Root on D · 1 7 3", rootString: .dRoot,
                                         offsets: [1, 1, nil, 0, nil, nil], quality: .min7)

    /// The shells (ADR 0330): maj7, 7 and m7 in four families, one family to a row of the Insert grid's
    /// three columns. Root on the low E first, then the A, then the two on the D string.
    static let shells: [ChordGrip] = [
        .eShell173Maj7, .eShell173Dom7, .eShell173Min7,
        .aShell137Maj7, .aShell137Dom7, .aShell137Min7,
        .dShell137Maj7, .dShell137Dom7, .dShell137Min7,
        .dShell173Maj7, .dShell173Dom7, .dShell173Min7
    ]
}
