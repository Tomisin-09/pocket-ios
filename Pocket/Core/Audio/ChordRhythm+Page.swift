import Foundation

/// How the Chords page lists the rhythms and what it says of each (ADR 0431 D5). Pure.
extension ChordRhythm {

    /// A heading and the rhythms under it. The keys' first has none.
    struct Shelf: Equatable, Sendable, Identifiable {
        let title: String?
        let rhythms: [ChordRhythm]

        var id: String { title ?? "" }
    }

    private static let comps: [ChordRhythm] = [.onOne, .twoFeel, .charleston, .push, .mix, .boomChick, .bossa, .stabs]

    /// Everything a sound offers.
    static func shelves(for sound: ChordSound) -> [Shelf] {
        switch sound {
        case .keys: [Shelf(title: nil, rhythms: comps + [.own]),
                     Shelf(title: "One note at a time", rhythms: [.upAndDown, .rolling])]
        case .guitar: [Shelf(title: "Strum", rhythms: [.folk, .downUp, .reggae, .own]),
                       Shelf(title: "Pick", rhythms: [.upAndDown, .rolling, .travis]),
                       Shelf(title: "Comp", rhythms: comps)]
        }
    }

    /// What it offers in a meter of `beats`: the ones with a bar there, and no heading over nothing.
    static func shelves(for sound: ChordSound, beatsPerBar beats: Int) -> [Shelf] {
        shelves(for: sound).compactMap { shelf in
            let here = shelf.rhythms.filter { $0.plays(beatsPerBar: beats) }
            return here.isEmpty ? nil : Shelf(title: shelf.title, rhythms: here)
        }
    }

    func isOffered(by sound: ChordSound) -> Bool {
        Self.shelves(for: sound).contains { $0.rhythms.contains(self) }
    }

    var label: String {
        switch self {
        case .onOne: "On 1"
        case .twoFeel: "Two-feel"
        case .charleston: "Charleston"
        case .push: "Push"
        case .mix: "Mix"
        case .boomChick: "Boom-chick"
        case .bossa: "Bossa"
        case .stabs: "Stabs"
        case .upAndDown: "Up and down"
        case .rolling: "Rolling"
        case .travis: "Travis"
        case .folk: "Folk"
        case .downUp: "Down-up"
        case .reggae: "Reggae"
        case .syncopated: "Syncopated"
        case .own: "Yours"
        }
    }

    /// What it plays, in a line under its name.
    var line: String {
        switch self {
        case .onOne: "Once a bar, left to ring."
        case .twoFeel: "Twice a bar."
        case .charleston: "On 1, and just after 2."
        case .push: "Each chord comes in an eighth early."
        case .mix: "On 1, Two-feel, Charleston or Push, picked for each bar."
        case .boomChick: "A bass note, then the chord. Country and folk, and a waltz in 3/4."
        case .bossa: "A steady bass, with the chords falling around it over two bars."
        case .stabs: "Five short chords a bar, with the claps in Sangotedo Rhythm."
        case .upAndDown: "The bass, then a note at a time, up the chord and back."
        case .rolling: "Up from the bass, twice a bar."
        case .travis: "The thumb keeps the beat, and the fingers answer between."
        case .folk: "Down, down-up, up-down-up."
        case .downUp: "Every eighth, down and up."
        case .reggae: "Up-strums between the beats."
        case .syncopated: "Down, down, a muted strum, then up, down-up."
        case .own: "Tap an eighth to play it, again for louder, and again to leave it out."
        }
    }

    /// The groove it's heard with on *With Rock*; `nil` for the player's own, heard with the one they've picked.
    private var suits: DrumGroove.Name? {
        switch self {
        case .onOne, .reggae: DrumGroove.Name("lekside")
        case .twoFeel, .rolling: DrumGroove.Name("rnb")
        case .charleston: .jazz
        case .push: DrumGroove.Name("lofi")
        case .mix: DrumGroove.Name("walking_jazz")
        case .boomChick, .travis: DrumGroove.Name("shuffle")
        case .bossa: DrumGroove.Name("bossa_nova")
        case .stabs: DrumGroove.Name("sangotedo")
        case .upAndDown: DrumGroove.Name("deco")
        case .folk: .rock
        case .downUp, .syncopated: DrumGroove.Name("funk")
        case .own: nil
        }
    }

    /// The groove to hear it with in a meter of `beats`: the one it suits, or `picked` where that one rests, or the first that
    /// plays there. `nil` where none does.
    func partner(beatsPerBar beats: Int, picked: DrumGroove.Name) -> DrumGroove? {
        let first = [suits, picked].compactMap { $0 }.map(DrumGroove.named)
        return (first + DrumGroove.all).first { $0.fits(beatsPerBar: beats) }
    }
}
