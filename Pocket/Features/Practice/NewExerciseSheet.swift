import SwiftData
import SwiftUI

/// What a confirmed create produces — passed to `onCreate` so the caller inserts the model through
/// the shared `commandAnchored` factory. Bundles the chosen `template` (immutable after this) and
/// its authored `strum` payload (only for a strumming template) alongside the tempo + meter.
struct NewExercisePlan {
    let name: String
    let command: Int
    let signature: TimeSignature
    let template: ExerciseTemplate
    /// The instrument this drill is fixed to (ADR 0116) — seeded from the profile, overridable via the
    /// create step's Guitar/Bass control. Rides onto the created `Exercise`.
    let instrument: Instrument
    /// The authored strum pattern for a strumming template; `nil` for every other template.
    let strum: StrumPattern?
    /// The authored fretboard content — a generated run or a custom drill — for a fretboard-family
    /// template; `nil` for every other template.
    let fretboard: FretboardContent?
    /// The authored chord progression for a Chords template; `nil` for every other template.
    let chords: ChordProgression?
    /// The authored strum-chord sheet for a Strum & Chords template; `nil` for every other template.
    let strumChords: StrumChordSheet?
    /// The player's own written instructions — the **entire content** of a freeform block (ADR 0136
    /// F2), empty for every other template. Unlike the payloads above this is a plain stored attribute
    /// (`Exercise.notes`, which has existed unread since it was added), so it rides onto the model at
    /// insert rather than needing a relationship's after-the-insert dance.
    var notes: String = ""
    /// The player's declaration that a freeform block needs no instrument (ADR 0139 O6). Always
    /// `false` for every other template — the app models their content, and all of it wants the
    /// guitar in your hands.
    var awayFromInstrument = false
    /// The songs this drill is *for* (ADR 0111), picked on the configure step. Carried on the plan
    /// rather than assigned during authoring because `linkedSongs` is a **relationship**: it can only
    /// be set once the `Exercise` is in a context, so every host attaches these *after* its
    /// `insert` (the same ordering constraint `UnitDuplication` documents). Empty for a drill that
    /// isn't tied to any song, which is the common case.
    let songs: [Song]
    /// The skills the new drill **states** (ADR 0216 D1): what **Works on** held on the configure step, on
    /// Basic and Your own practice (ADR 0309 D4), or the skill a goal skill's fix made it for. Empty
    /// otherwise, so the drill follows its type.
    var skillIDs: [String] = []
    /// Whether the drill is created **command only** — no warm-up, reach or back-off, the run shape
    /// ADR 0221 calls `RunShape.isCommandOnly` (ADR 0260 D1). Set only by the metronome's *Save as
    /// exercise*: what was found there is one tempo, and a ramp around it is something the player
    /// adds in the run's Practice Settings, not something saving decides for them. `false` everywhere
    /// else, so a drill made in Practice keeps all three phases.
    var commandOnly = false
    /// The beat row and grouping it plays (ADR 0326 D7), set only by the metronome's *Save as
    /// exercise*, and only when the meter wasn't changed in the sheet. `nil` is the meter's own.
    var beats: [BeatState]?
    var grouping: [Int]?
    /// The metronome's subdivision and swing (ADR 0365 D5), set only by its *Save as exercise* and a
    /// preset's *Make exercise*, whatever meter the sheet ended on. None and Straight everywhere else.
    var subdivision: Subdivision = .none
    var swing: Swing = .straight
    /// The metronome's band (ADR 0368 D7), set only by its *Save as exercise* and a preset's *Make
    /// exercise*: the click's switch and level, the drone, the chords and the drums (ADR 0369 D8). `nil`
    /// everywhere else leaves the click alone, as every new exercise starts.
    var band: BandSetup?
    /// A row of the reference the drill is **started from** (ADR 0264 D5): *Start an exercise from
    /// this*, on a source's screen. Filed onto the new drill after the insert, moved if it was kept for
    /// later and copied if it is filed elsewhere (`ReferenceFiling`). `nil` everywhere else.
    var startedFromReference: UUID?
    /// A Puzzles exercise's round (ADR 0380 D2): its puzzles, their settings and its length. What it works on
    /// comes from them, so `skillIDs` gives way to them. `nil` for every other template.
    var quiz: QuizExerciseContent?
}

/// Create a new exercise from within **Practice** (ADR 0046 / 0068 revised). Two steps: **pick a
/// template** (Strumming, Scales, …) — a first-class choice that fixes the drill's UI, renderer, and
/// library section and can't be changed later — then **configure** the name, command tempo, meter,
/// and (for a strumming template) the arrow pattern itself.
///
/// The library's category `+` and a goal skill's fix set `fixedTemplate` to skip the picker and open
/// straight on the configure step. The metronome's "Save as exercise" and the song player's
/// tempo-carry don't: a tempo can seed any kind of drill (ADR 0170, ADR 0261).
struct NewExerciseSheet: View {
    /// Pre-fills the command stepper — the tempo the metronome was on when saved, the engine
    /// default when created fresh in Practice.
    var initialCommand: Int = StandaloneMetronomeEngine.defaultCommandBPM
    /// Pre-fills the meter picker — the metronome's current signature when saved from there,
    /// 4/4 when created fresh in Practice.
    var initialSignature: TimeSignature = .standard
    /// When set, skips the template picker and opens directly on the configure step for this
    /// template (the library's category `+`, a goal skill's fix).
    var fixedTemplate: ExerciseTemplate?
    /// The instrument the create step opens on (ADR 0116) — the profile's preferred instrument, defaulting
    /// to guitar so an untouched install is unchanged.
    var defaultInstrument: Instrument = .guitar
    /// Songs pre-ticked in the configure step's link picker (ADR 0111). Empty for the two original
    /// hosts; the song player's tempo-carry gateway (ADR 0170) passes the song the carried tempo was
    /// read off, so a drill born out of a song arrives already tied to it.
    var initialSongs: [Song] = []
    /// Skills the created drill starts with (ADR 0216 D4) — a goal skill's fix passes the skill it was
    /// tapped under. The configure form shows them in **Works on**, where on Basic and Your own practice
    /// they can be changed before Create (ADR 0309 D4), and carries them on the plan.
    var statedSkillIDs: [String] = []
    /// What a door that knows the exercise opens the form on (ADR 0313 D9): its name and content. It
    /// skips the picker for its template, on its instrument.
    var seed: NewExerciseSeed?
    /// Pre-fills the name on whichever form follows: a metronome preset's, when one is made into an
    /// exercise (ADR 0346 D4). Unlike `seed` it leaves the template picker in place.
    var initialName = ""
    /// Called with the assembled plan when the user confirms. The caller inserts the model, and the sheet
    /// saves it (`commit`).
    let onCreate: (NewExercisePlan) -> Void

    /// **What the picker step hands to the configure step** — the template *and* the instrument it was
    /// chosen on, travelling together as the navigation item.
    ///
    /// The instrument used to be read off `@State` from inside the `navigationDestination` closure. That
    /// silently never worked: SwiftUI registers a dependency only for values read *during* body
    /// evaluation, and the picker receives `$instrument` (a binding — not a read of the value), so
    /// changing the segment invalidated nothing. The destination closure kept the snapshot from the one
    /// body evaluation that ran when the sheet opened, where the instrument is still the profile
    /// default — so the Settings instrument overrode the control in **both** directions and every
    /// fretboard drill drew the profile's neck. Carrying the value on the item means it is read at tap
    /// time, by the on-screen picker, and can't go stale.
    ///
    /// It is also the navigation **identity**, so picking the same template again after switching
    /// instrument pushes a fresh form rather than reusing the previous one's seeded `@State`.
    struct TemplateChoice: Hashable {
        let template: ExerciseTemplate
        let instrument: Instrument
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var saveFailed = false
    @State private var chosen: TemplateChoice?
    /// The Guitar/Bass axis for the drill being created (ADR 0116 S6) — chosen on the picker step, then
    /// handed to the configure form as its fixed instrument. Seeded from the profile's `defaultInstrument`.
    @State private var instrument: Instrument

    init(initialCommand: Int = StandaloneMetronomeEngine.defaultCommandBPM,
         initialSignature: TimeSignature = .standard,
         fixedTemplate: ExerciseTemplate? = nil,
         defaultInstrument: Instrument = .guitar,
         initialSongs: [Song] = [],
         statedSkillIDs: [String] = [],
         seed: NewExerciseSeed? = nil,
         initialName: String = "",
         onCreate: @escaping (NewExercisePlan) -> Void) {
        self.initialCommand = initialCommand
        self.initialSignature = initialSignature
        self.fixedTemplate = seed?.template ?? fixedTemplate
        self.defaultInstrument = seed?.instrument ?? defaultInstrument
        self.initialSongs = initialSongs
        self.statedSkillIDs = statedSkillIDs
        self.seed = seed
        self.initialName = seed?.name ?? initialName
        self.onCreate = onCreate
        _instrument = State(initialValue: seed?.instrument ?? defaultInstrument)
    }

    /// Behind the plan (ADR 0256 D3): every route here meets the same wall, and nothing below is built
    /// until the plan is on.
    var body: some View {
        PlanGated(.newDrill, presentation: .modal) { gatedScreen }
            .saveFailedAlert(isPresented: $saveFailed, retry: commit, onCancel: { dismiss() })
    }

    @ViewBuilder private var gatedScreen: some View {
        NavigationStack {
            Group {
                if let puzzles = seed?.puzzles {
                    // Saved puzzles have a form of their own (ADR 0380 D2): none of the drill form's tempo,
                    // meter or editors apply.
                    NewPuzzlesForm(name: initialName, round: puzzles, instrument: instrument, create: create)
                } else if let fixedTemplate {
                    ConfigureExerciseForm(template: fixedTemplate, initialCommand: initialCommand,
                                          initialSignature: initialSignature,
                                          initialInstrument: instrument, initialSongs: initialSongs,
                                          initialSkillIDs: statedSkillIDs, initialName: initialName,
                                          initialTriads: seed?.triads, leavesByCancel: true, create: create)
                } else {
                    ExerciseTemplatePicker(instrument: $instrument) { template, instrument in
                        chosen = TemplateChoice(template: template, instrument: instrument)
                    }
                }
            }
            .navigationDestination(item: $chosen) { choice in
                ConfigureExerciseForm(template: choice.template, initialCommand: initialCommand,
                                      initialSignature: initialSignature,
                                      initialInstrument: choice.instrument, initialSongs: initialSongs,
                                      initialSkillIDs: statedSkillIDs, initialName: initialName,
                                      create: create)
            }
            .tint(PocketColor.practice)
            .toolbar {
                // A form opened on its own asks before it lets go of an exercise (ADR 0343); the picker has
                // nothing to lose.
                if fixedTemplate == nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                }
            }
        }
        .pageSheet()
    }

    private func create(_ plan: NewExercisePlan) {
        onCreate(plan)
        commit()
    }

    /// The save and the close, which *Try again* repeats without making the exercise twice (ADR 0318 D9).
    /// Saved here rather than left to autosave, which can come over 5 seconds later: an app that closed before
    /// then came back without the exercise. *Cancel* closes the sheet too. The exercise is made by now, so a
    /// sheet left open would make another on its next Create.
    private func commit() {
        guard context.saveOrLog() else { saveFailed = true; return }
        dismiss()
    }
}

#Preview("New exercise — picker") {
    NewExerciseSheet { _ in }
        .modelContainer(NewExerciseSheet.previewContainer())
}

#Preview("New exercise — fixed basic") {
    NewExerciseSheet(fixedTemplate: .basic) { _ in }
        .modelContainer(NewExerciseSheet.previewContainer())
}

private extension NewExerciseSheet {
    /// The configure step queries songs for its link picker (ADR 0111), so both previews need a
    /// container — the picker preview too, since navigating to the second step would otherwise trap.
    static func previewContainer() -> ModelContainer {
        // swiftlint:disable:next force_try
        let container = try! ModelContainer(for: Song.self, Exercise.self, Loop.self,
                                           configurations: .init(isStoredInMemoryOnly: true))
        container.mainContext.insert(Song.sample())
        return container
    }
}
