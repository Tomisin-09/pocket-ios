import SwiftUI

/// A puzzle's guide (ADR 0418): how to work its answer out, then something to see or hear, then why it works. The
/// puzzle's settings push it, and an answer opens it over the round (`QuizGuideSheet`).
struct QuizGuideView: View {
    let quiz: Quiz
    let instrument: Instrument
    let spelling: NoteSpelling

    @MadeOnce private var player: QuizGuidePlayer
    /// Make the mode's, here because *Why it works* is about the one shown, and what it starts from, as the puzzle does.
    @State private var mode = GuitarScale.dorian
    @State private var modeStart: ModeStart
    @Environment(\.scenePhase) private var scenePhase

    /// `guitar` is a round's, for a guide opened over one.
    init(quiz: Quiz, instrument: Instrument, spelling: NoteSpelling, modeStart: ModeStart = .nearest,
         borrowing guitar: QuizGuitar? = nil) {
        self.quiz = quiz
        self.instrument = instrument
        self.spelling = spelling
        _modeStart = State(initialValue: modeStart)
        _player = MadeOnce(wrappedValue: QuizGuidePlayer(borrowing: guitar))
    }

    var body: some View {
        let guide = QuizGuide.of(quiz, on: instrument)
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                QuizGuideHeading(text: QuizCopy.howToWorkItOut).padding(.top, -12)
                ForEach(guide.tips, id: \.title) { tip in
                    QuizGuideTip(tip: tip) { player.play(QuizSound.oneToEight) }
                }
                QuizGuideHeading(text: guide.heading)
                shown
                QuizGuideHeading(text: QuizCopy.whyItWorks)
                QuizGuideCard(spacing: 9) {
                    ForEach(why(guide), id: \.self) { paragraph in QuizGuideParagraph(text: paragraph) }
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier(UITestHooks.quizGuideWhy)
            }
            .padding(16)
            // Over a round that's been turned on its side, it's as wide as the round.
            .readableWidthExceptTurnedPhone()
        }
        .scrollsPastItsButtons()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle(QuizCopy.name(quiz))
        .navigationBarTitleDisplayMode(.inline)
        // `$player` is what's been made, so closing the page never makes one (ADR 0388).
        .onDisappear { $player?.rest() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { $player?.rest() }
        }
    }

    private func why(_ guide: QuizGuide) -> [String] {
        guard quiz == .makeTheMode else { return guide.why }
        return guide.why + [QuizGuide.sameNotes(as: QuizGuideShapes.mode(mode, instrument: instrument),
                                                preference: spelling)]
    }

    @ViewBuilder private var shown: some View {
        switch quiz {
        case .nameTheNote: NoteGuide(player: player, findsIt: false, instrument: instrument, spelling: spelling)
        case .findTheNote: NoteGuide(player: player, findsIt: true, instrument: instrument, spelling: spelling)
        case .twoNotes: TwoNotesGuide(player: player, instrument: instrument)
        case .triads: TriadsGuide(player: player, instrument: instrument, spelling: spelling)
        case .stayInPosition: StayInPositionGuide(player: player, instrument: instrument, spelling: spelling)
        case .hearTheGap: HearTheGapGuide(player: player)
        case .chordTones: ChordTonesGuide(player: player, spelling: spelling)
        case .chordTonesByEar: ChordTonesByEarGuide(player: player, spelling: spelling)
        case .whichChord: WhichChordGuide(player: player, spelling: spelling)
        case .whichScale: WhichScaleGuide(player: player)
        case .makeTheMode:
            MakeTheModeGuide(player: player, instrument: instrument, spelling: spelling, mode: $mode, start: $modeStart)
        case .finishTheScale: FinishTheScaleGuide(player: player, instrument: instrument, spelling: spelling)
        case .chordsInTheScale: ChordsInTheScaleGuide(player: player, instrument: instrument, spelling: spelling)
        case .numbersInAKey: NumbersGuide(player: player, instrument: instrument, spelling: spelling)
        case .fillTheGaps: FillTheGapsGuide(player: player)
        case .whichProgression: WhichProgressionGuide(player: player, spelling: spelling)
        }
    }
}

/// So a sheet can be shown for one.
extension Quiz: Identifiable {
    var id: String { rawValue }
}

/// The plan's wall in front of a guide (ADR 0418 D5): Name the note's is free, as its puzzle is, and the rest are the
/// plan.
struct QuizGuideGate<Content: View>: View {
    let quiz: Quiz
    let presentation: PlanGated<Content>.Presentation
    @ViewBuilder let content: () -> Content

    var body: some View {
        if quiz.isFree {
            content()
        } else {
            PlanGated(.quizzes, presentation: presentation, title: QuizCopy.name(quiz), content: content)
        }
    }
}

/// A guide over a round, from the ⓘ on an answer (ADR 0418 D2). The round waits under it, and it plays through the
/// round's guitar.
struct QuizGuideSheet: View {
    let quiz: Quiz
    let instrument: Instrument
    let spelling: NoteSpelling
    let modeStart: ModeStart
    let guitar: QuizGuitar

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        QuizGuideGate(quiz: quiz, presentation: .modal) {
            NavigationStack {
                QuizGuideView(quiz: quiz, instrument: instrument, spelling: spelling, modeStart: modeStart,
                              borrowing: guitar)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(QuizCopy.done) { dismiss() }
                                .font(.futura(.headline))
                                .foregroundStyle(PocketColor.toolkit)
                                .accessibilityIdentifier(UITestHooks.quizGuideDone)
                        }
                    }
            }
        }
        .tint(PocketColor.toolkit)
        .pageSheet()
    }
}

/// How an answer opens its puzzle's guide (ADR 0418 D2): given by the round, and read by the card, so none of the
/// pages between them has to pass it on.
struct QuizGuideOpener {
    let quiz: Quiz
    let open: () -> Void
}

private struct QuizGuideOpenerKey: EnvironmentKey {
    static var defaultValue: QuizGuideOpener? { nil }
}

extension EnvironmentValues {
    var quizGuideOpener: QuizGuideOpener? {
        get { self[QuizGuideOpenerKey.self] }
        set { self[QuizGuideOpenerKey.self] = newValue }
    }
}
