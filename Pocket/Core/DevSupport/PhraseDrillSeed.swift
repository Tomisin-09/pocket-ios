#if DEBUG
import Foundation
import SwiftData

/// A drawn drill five bars long, for the UI test that steps a hold by the drill's phrase (ADR 0367,
/// `HoldsByThePhraseUITests`). Its holds are the ones every new drill stores: a 4-bar rung and a 16-bar
/// command, kept as intervals of four (ADR 0344 D3). So the run screen has to read them in whole times
/// through the drill, 5 bars and 15, before the test steps anything.
///
/// The simulator's store is shared by the whole suite, so the seed is **its own exercise**, found by its name:
///
/// - under `-uiTesting -seedPhraseDrill` it is put in, or put back as it was, whatever the last run left;
/// - under `-uiTesting` alone it is **taken out**, so every other test finds the library it expects.
enum PhraseDrillSeed {

    static let name = "Phrase test"
    /// How long the drill is, in bars of 4/4.
    static let bars = 5

    enum Action: Equatable { case seed, remove, none }

    /// What this launch does with the seed. Split out so it's tested: the removal is what keeps the rest of
    /// the suite clean, and nothing else would notice if it stopped.
    static func action(for arguments: [String]) -> Action {
        guard arguments.contains(UITestHooks.launchArgument) else { return .none }
        return arguments.contains(UITestHooks.phraseDrillArgument) ? .seed : .remove
    }

    /// Seventeen quarter notes up the A minor pentatonic box at the fifth fret and partway down, finished
    /// with rests to five bars, as Draw your own stores a drill (ADR 0336 D3). It ends with rests, as
    /// Tomisin's *Minor formations 2a* does.
    static var drill: FretboardDrill {
        let ascent = [(5, 5), (5, 8), (4, 5), (4, 7), (3, 5), (3, 7), (2, 5), (2, 7), (1, 5), (1, 8), (0, 5), (0, 8)]
        let descent = [(0, 5), (1, 8), (1, 5), (2, 7), (2, 5)]
        let notes: [FretNote?] = (ascent + descent).map { FretNote(string: $0.0, fret: $0.1) }
        return FretboardDrill(notesPerBeat: 1, notes: notes).paddedToWholeBars(beatsPerBar: 4)
    }

    @MainActor
    static func apply(to context: ModelContext, arguments: [String] = CommandLine.arguments) {
        let action = action(for: arguments)
        guard action != .none else { return }
        // In memory, not a `#Predicate`: a library of a few drills, and no predicate trap to step in.
        let seeded = ((try? context.fetch(FetchDescriptor<Exercise>())) ?? []).filter { $0.name == name }
        guard action == .seed || !seeded.isEmpty else { return }
        seeded.forEach(context.delete)
        if action == .seed {
            let exercise = Exercise.commandAnchored(name: name, command: 90, notesPerBeat: 1, template: .picking)
            exercise.setFretboardContent(.custom(drill))
            context.insert(exercise)
        }
        context.saveOrLog()
    }
}
#endif
