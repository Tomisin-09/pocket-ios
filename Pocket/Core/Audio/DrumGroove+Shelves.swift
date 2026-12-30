import Foundation

/// How the Groove page lays the grooves out and what tempo it gives each (ADR 0430 D1, D3). Pure.
extension DrumGroove {

    /// The heading a groove's tile goes under, in the order the page has them. `scripts/grooves.json` names each by its case.
    enum Family: CaseIterable, Sendable {
        case rockAndFunk, rnbAndHipHop, africanAndLatin, jazzAndBlues, originals

        var title: String {
            switch self {
            case .rockAndFunk: "Rock and funk"
            case .rnbAndHipHop: "R&B and hip-hop"
            case .africanAndLatin: "African and Latin"
            case .jazzAndBlues: "Jazz and blues"
            case .originals: "Originals"
            }
        }
    }

    /// One heading and its grooves.
    struct Shelf: Equatable, Sendable, Identifiable {
        let family: Family
        let grooves: [DrumGroove]

        var id: Family { family }
    }

    /// What the page lists in a meter (`choices`), by family: each keeps the list's order, and one with none is left out.
    static func shelves(beatsPerBar: Int, among grooves: [DrumGroove] = DrumGroove.all) -> [Shelf] {
        let here = choices(beatsPerBar: beatsPerBar, among: grooves)
        return Family.allCases.compactMap { family in
            let mine = here.filter { $0.family == family }
            return mine.isEmpty ? nil : Shelf(family: family, grooves: mine)
        }
    }

    /// Its tempo as the metronome counts a bar of `beats`: its own, or a third of it for a 12/8 groove in 4/4, where a beat
    /// is three of its eighths. Never past the fastest the metronome plays. In a meter it rests in, its own.
    func tempo(beatsPerBar beats: Int) -> Int {
        let counted = beats != beatsPerBar && fits(beatsPerBar: beats) ? Int((Double(tempo) / 3).rounded()) : tempo
        return min(Int(TempoMath.maxTapBPM), counted)
    }
}
