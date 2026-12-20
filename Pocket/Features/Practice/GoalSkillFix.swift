import SwiftData
import SwiftUI

/// The drill a goal skill's fix makes (ADR 0216 D4): a type that works on the skill by default, or
/// a freeform block that **states** it. One value, and one sheet below, shared by both goal editors
/// so the two tiers can't offer different drills for the same skill.
struct SkillFixExercise: Equatable {
    let template: ExerciseTemplate
    /// The skills the new drill states. Empty for a type that works on the skill by default — it
    /// follows its type like any other drill. The skill itself for a freeform block.
    let statedSkillIDs: [String]
    /// The puzzle a saved round opens on, for a skill a puzzle serves (ADR 0380 D6). `nil` for a drill.
    let puzzle: Quiz?

    init(template: ExerciseTemplate, statedSkillIDs: [String], puzzle: Quiz? = nil) {
        self.template = template
        self.statedSkillIDs = statedSkillIDs
        self.puzzle = puzzle
    }

    /// The drill for `fix`, tapped under `skillID` — `nil` for a fix that is a line of text.
    init?(fix: SkillAssociation.Fix, skillID: String) {
        switch fix {
        case .makeExercise(let template): self.init(template: template, statedSkillIDs: [])
        case .makeFreeform: self.init(template: .freeform, statedSkillIDs: [skillID])
        case .savePuzzles(let quiz): self.init(template: .quiz, statedSkillIDs: [], puzzle: quiz)
        case .runLoopIn, .pickTargetSong: return nil
        }
    }
}

extension SkillFixExercise {
    /// New puzzles on this fix's puzzle, with the list's settings and length and a name clear of the
    /// library: what *Save as exercise* opens on with only that puzzle ticked (ADR 0380 D6). `nil` for a
    /// drill's fix, and never for a puzzle: one puzzle always makes a round, which keeps a puzzles fix
    /// off the drill form below. On the main actor, as the form whose names it reads is.
    @MainActor
    func puzzlesSeed(instrument: Instrument, context: ModelContext) -> NewExerciseSeed? {
        guard let puzzle else { return nil }
        let choices = AppSettings.quizSettingsAndLength()
        guard let round = QuizExerciseContent(quizzes: [puzzle], settings: choices.settings,
                                              length: choices.length) else { return nil }
        return .puzzles(round, instrument: instrument, among: NewPuzzlesForm.libraryNames(in: context))
    }
}

extension View {
    /// The create sheet a skill's fix opens — straight onto the configure step for the fix's type,
    /// made through the one insert path (ADR 0128). The skill's reach line updates when it lands.
    func skillFixSheet(_ request: Binding<SkillFixExercise?>, profile: Profile?,
                       context: ModelContext) -> some View {
        sheet(isPresented: Binding(get: { request.wrappedValue != nil },
                                   set: { if !$0 { request.wrappedValue = nil } })) {
            if let fix = request.wrappedValue {
                if let seed = fix.puzzlesSeed(instrument: profile?.preferredInstrument ?? .guitar, context: context) {
                    // New puzzles, as the Puzzles list's Save opens it. The goal's reach line counts it once made.
                    NewExerciseSheet(seed: seed, onCreate: { $0.finalise(in: context) })
                } else {
                    NewExerciseSheet(initialCommand: profile?.experience?.defaultCommandTempo
                                         ?? StandaloneMetronomeEngine.defaultCommandBPM,
                                     fixedTemplate: fix.template,
                                     defaultInstrument: profile?.preferredInstrument ?? .guitar,
                                     statedSkillIDs: fix.statedSkillIDs,
                                     onCreate: { $0.finalise(in: context) })
                }
            }
        }
    }
}
