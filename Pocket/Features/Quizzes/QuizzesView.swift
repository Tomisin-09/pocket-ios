import SwiftData
import SwiftUI

/// **Puzzles** (ADR 0378 D3, ADR 0379, ADR 0404), from Home's Learn section: the puzzles in their four groups.
/// Pick one, or turn on *Mix* and tick a few, pick how many questions, and start (ADR 0417 D1). The list remembers
/// the puzzle picked on its own, each puzzle's settings and the length, and never a mix: it opens on one puzzle, so
/// one ticked last time is never in a round by surprise. Name the note is free; without the plan the others draw the
/// lock, a stored pick of one is kept but never reaches a round, and a tap on one opens the wall, titled with the
/// puzzle (D9). *Save as exercise*, here or at a round's end, keeps the round as a Puzzles exercise (ADR 0380 D2).
struct QuizzesView: View {
    @AppStorage(AppSettings.Key.quizTicks) private var pickedRaw = AppSettings.quizTicksDefault
    @AppStorage(AppSettings.Key.quizSettings) private var settingsRaw = AppSettings.quizSettingsDefault
    @AppStorage(AppSettings.Key.quizLength) private var storedLength = AppSettings.quizLengthDefault
    @AppStorage(AppSettings.Key.quizTimed) private var asksForTime = AppSettings.quizTimedDefault
    @AppStorage(AppSettings.Key.accidentalPreference) private var accidentalRaw = NoteSpelling.default.rawValue
    @Query private var profiles: [Profile]
    @Environment(PlanStore.self) private var plan: PlanStore?
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The puzzles ticked while *Mix* is on, and `nil` while it's off. It goes with the screen (ADR 0417 D2).
    @State private var mix: Set<Quiz>?
    @State private var round: QuizRoundModel?
    /// *Save as exercise* (ADR 0380 D2): what the New puzzles form opens on, and whether it's up. From a round's
    /// end it waits for the round to close, since a sheet can't rise from a cover that's going.
    @State private var saveSeed: NewExerciseSeed?
    @State private var saving = false
    @State private var savesWhenRoundCloses = false

    /// The puzzle picked on its own. Where that one needs a plan there isn't, it's the free one, and the one picked is
    /// still kept for when there is.
    private var one: Quiz {
        let kept = QuizChoices.picked(from: pickedRaw)
        return kept.isFree || !plan.showsPlanLocks ? kept : QuizChoices.startingQuiz
    }
    private var picked: Set<Quiz> { mix ?? [one] }
    private var settings: QuizSettings { QuizChoices.settings(from: settingsRaw) }
    private var length: Int { QuizChoices.length(from: storedLength) }
    /// The quizzes a round would ask from now: the picked ones, and without the plan only the free one. Until the App
    /// Store has said whether there's a plan they're all asked, as a round from the widget is (ADR 0407 D4).
    private var running: [Quiz] { QuizRound.quizzes(ticked: picked, hasPlan: !plan.showsPlanLocks) }
    /// The round Start would play, saved or not. `nil` with nothing ticked.
    private var content: QuizExerciseContent? {
        QuizExerciseContent(quizzes: Set(running), settings: settings, length: length, isTimed: asksForTime)
    }
    private var instrument: Instrument { profiles.first?.preferredInstrument ?? .guitar }
    private var spelling: NoteSpelling { NoteSpelling(rawValue: accidentalRaw) ?? .default }

    var body: some View {
        QuizChoiceList(intro: mix == nil ? QuizCopy.pickOne : QuizCopy.tickToMix, ticks: pickedBinding,
                       mixes: mix != nil, settings: settingsBinding, instrument: instrument, spelling: spelling) {
            if typeSize.isAccessibilitySize {
                VStack(spacing: 12) { lengthPicker; toBeat }
                    .padding(.horizontal, 4)
                    .padding(.top, 16)
            }
        }
        .safeAreaInset(edge: .bottom) { bar }
        .navigationTitle("Puzzles")
        .navigationBarTitleDisplayMode(.inline)
        .tint(PocketColor.toolkit)
        .toolbar { toolbar }
        .fullScreenCover(item: $round, onDismiss: saveIfAsked) { model in
            // The same puzzles again. If the App Store has said since that there's no plan, a round of the plan's is the last.
            let another = WidgetRound.another(of: model.quizzes, in: context, hasPlan: !plan.showsPlanLocks)
            QuizRoundView(model: model, anotherRound: another,
                          save: another == nil ? nil : { savesWhenRoundCloses = true })
        }
        .newExerciseFlow(isPresented: $saving, seed: saveSeed)
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) { QuizMixButton(isOn: mix != nil, turn: turnMix) }
        // iOS 26 puts buttons side by side in one piece of glass, and *Mix* is filled while the other isn't. Its spacer is
        // in that SDK only, so `#if compiler` keeps it from CI's Xcode 16 (`HomeView+Places` has the same).
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) { ToolbarSpacer(.fixed, placement: .topBarTrailing) }
        #endif
        ToolbarItem(placement: .topBarTrailing) {
            Button { beginSaving() } label: { Image(systemName: "plus.square.on.square") }
                .disabled(running.isEmpty)
                .accessibilityLabel(QuizCopy.saveAsExercise)
                .accessibilityIdentifier(UITestHooks.quizSaveAsExercise)
        }
    }

    private var pickedBinding: Binding<Set<Quiz>> {
        Binding(get: { picked }, set: { new in
            if mix != nil { mix = new } else if let quiz = new.first { pickedRaw = quiz.rawValue }
        })
    }

    private var settingsBinding: Binding<QuizSettings> {
        Binding(get: { settings }, set: { settingsRaw = QuizChoices.stored($0) })
    }

    /// *Mix* goes on with the picked puzzle ticked, and off with one puzzle picked (ADR 0417 D1). The rows make room for
    /// their ticks.
    private func turnMix() {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
            guard let ticked = mix else { return mix = [one] }
            let left = QuizChoices.leaving(ticked, before: one)
            if left != one { pickedRaw = left.rawValue }
            mix = nil
        }
    }

    // MARK: - Saving (ADR 0380 D2)

    /// The New puzzles form, on what a round would ask now, on the player's neck, named from its puzzles.
    private func beginSaving() {
        guard let content else { return }
        saveSeed = .puzzles(content, instrument: instrument, among: NewPuzzlesForm.libraryNames(in: context))
        saving = true
    }

    private func saveIfAsked() {
        guard savesWhenRoundCloses else { return }
        savesWhenRoundCloses = false
        beginSaving()
    }

    // MARK: - Starting

    private var bar: some View {
        VStack(spacing: 8) {
            if !typeSize.isAccessibilitySize {
                lengthPicker
                toBeat
            }
            QuizWideButton(title: QuizCopy.start(quizzes: running.count, length: length,
                                                 isTimed: content?.isTimed == true),
                           isEnabled: !running.isEmpty) { start() }
                .accessibilityIdentifier(UITestHooks.quizStart)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .readableWidth()
        .frame(maxWidth: .infinity)
        .background(PocketColor.background)
        .overlay(alignment: .top) {
            Rectangle().fill(PocketColor.surfaceStandard).frame(height: 1)
        }
    }

    /// *Questions 10 · 15 · 20*: beside Start in the bar, and at the accessibility sizes at the foot of the
    /// list, so the rows keep the screen and only Start stays pinned.
    private var lengthPicker: some View {
        QuizLengthPicker(length: length,
                         timing: QuizTimingButton(isOn: asksForTime, isOffered: running.allSatisfy(\.canBeTimed),
                                                  turn: { asksForTime.toggle() }),
                         choose: { storedLength = $0 })
    }

    /// Under the lengths, wherever those are (ADR 0435 D3): the time to beat, or, with the stopwatch left on and greyed out, why.
    @ViewBuilder private var toBeat: some View {
        if let timed = content?.timed(on: instrument) {
            QuizToBeatLine(round: timed.asPlayedNow)
        } else if asksForTime, !running.isEmpty {
            QuizLineOverStart(text: QuizCopy.cantBeTimed, spoken: QuizCopy.cantBeTimed)
        }
    }

    private func start() {
        let items = items()
        guard !items.isEmpty else { return }
        round = QuizRoundModel(items: items, quizzes: running, settings: settings, spelling: spelling,
                               instrument: instrument, timed: content?.timed(on: instrument))
    }

    /// A round from the list as it stands, with the missed questions that are coming back (D5).
    private func items() -> [QuizRound.Item] {
        var generator = SystemRandomNumberGenerator()
        return QuizRound.make(quizzes: running, settings: settings, length: length,
                              missed: MissedQuizKeeper.kept(in: context), on: instrument, using: &generator)
    }
}

/// *Mix*, in the list's toolbar (ADR 0417 D1): a button that stays on, filled while it is, as *Start* is. Off, it's the
/// colour of the button beside it, which is the system's to choose.
private struct QuizMixButton: View {
    let isOn: Bool
    let turn: () -> Void

    var body: some View {
        Group {
            if isOn {
                // swiftlint:disable:next white_words_on_a_fill
                button.buttonStyle(.borderedProminent).buttonBorderShape(.capsule).tint(PocketColor.toolkitCTA)
            } else {
                button
            }
        }
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
        .accessibilityHint("Lets you tick more than one puzzle.")
        .accessibilityIdentifier(UITestHooks.quizMix)
    }

    private var button: some View {
        Button {
            haptic(.light)
            turn()
        } label: {
            if isOn { word.foregroundStyle(PocketColor.background) } else { word }
        }
    }

    private var word: Text { Text(QuizCopy.mix).font(.futura(.headline)) }
}

extension QuizRoundModel: Identifiable {}
