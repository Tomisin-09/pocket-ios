import SwiftUI

/// **The neck *Watch it on the neck* draws** (ADR 0254 D4): read only. Every spot the piece uses is in ink,
/// as a map of the lick, and the tap being heard turns solid, with its marks over it and its glow under it
/// moving the way it was played. Stopped, the map stays. Since ADR 0337 D4 it's the editors' guitar neck
/// (ADR 0336 D7), with no names on the empty spots: the strings that move with a bend stay parked.
///
/// The board, the dots, the marks and the glow are Name the notes' own (`FretNeckBoard`, `NeckSpotDot`,
/// `NeckMarksLayer`, `HeardGlows`), so a lick reads here as it was placed there. Nothing on it is tapped,
/// and nothing sounds from it (D3).
struct PieceNeckView: View {
    let labels: [PieceLabel?]
    /// The open strings the piece was placed against, highest-first.
    let openMidi: [Int]
    let spelling: NoteSpelling
    /// Every spot the piece uses (`PieceNeck.spots`), worked out once by the sheet.
    let lick: Set<NeckSpot>
    /// The tap being heard, or `nil` while stopped.
    let heard: Int?
    /// The fret the board centres on (D5): the lick's middle, then wherever following takes it.
    let centre: Int?
    /// The lick's spots played over the same chord as the note being heard, tinted with its colour (ADR 0308
    /// D4). The colour is the `neckAccent` the sheet sets.
    var tinted: Set<NeckSpot> = []

    var body: some View {
        let lit = PieceNeck.heardSpots(heard, of: labels)
        // The ✕s (ADR 0262 D4): a column only for a piece that strikes a string dead somewhere.
        let muted = PieceNeck.mutedStrings(of: labels)
        let heardMutes = PieceNeck.heardMutes(heard, of: labels)
        FretNeckBoard(stringNames: stringNames, maxFret: PieceLabel.maxFret, scrollTarget: centre,
                      headroom: Self.headroom, showsPinned: !muted.isEmpty, dots: lick) { string, fret in
            // On the wood, as the editors draw it (ADR 0337 D4); an empty spot is bare wood, and only the lick
            // says its names.
            NeckSpotDot(name: name(string: string, fret: fret), tier: tier(string: string, fret: fret, lit: lit),
                        isTinted: tinted.contains(NeckSpot(string: string, fret: fret)),
                        surface: fret == 0 ? .open : .wood, showsName: false)
        } marks: {
            // The marks of the tap being heard only, as Name the notes draws the note being named's.
            if let heard, labels.indices.contains(heard) {
                NeckMarksLayer(notes: labels[heard]?.frettedNotes ?? [],
                               previous: heard > 0 ? labels[heard - 1]?.frettedNotes ?? [] : [],
                               join: NeckJoin.symbol(into: heard, of: labels),
                               stringCount: openMidi.count, maxFret: PieceLabel.maxFret, headroom: Self.headroom)
            }
        } beneath: {
            HeardGlows(motions: heard.map { HaloMotion.motions(into: $0, of: labels) } ?? [], token: heard,
                       headroom: Self.headroom)
        } pinned: { string in
            NeckSpotDot(name: PieceLabel.mutedName,
                        tier: heardMutes.contains(string) ? .current : muted.contains(string) ? .other : nil)
        }
    }

    /// Room above the top string for a bend's arrow and a vibrato's wave, as on Name the notes' neck.
    private static let headroom: CGFloat = 16

    /// The strings' names down the left edge, thinnest first, as the tab names them.
    private var stringNames: [String] {
        TabLine.stringNames(openMidi: openMidi).map { $0.trimmingCharacters(in: .whitespaces) }
    }

    /// The note a spot sounds, spelled for the key (ADR 0123), as the editor names it.
    private func name(string: Int, fret: Int) -> String {
        spelling.name(pitchClass: openMidi.indices.contains(string) ? openMidi[string] + fret : fret)
    }

    /// Solid for the tap being heard, ink for the rest of the lick, bare wood for a spot the piece never uses.
    private func tier(string: Int, fret: Int, lit: Set<NeckSpot>) -> NeckNeighbours.Tier? {
        let spot = NeckSpot(string: string, fret: fret)
        if lit.contains(spot) { return .current }
        return lick.contains(spot) ? .other : nil
    }
}
