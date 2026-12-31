import SwiftUI

/// **The puzzles to pick from** (ADR 0378 D3, ADR 0379): all of them in their groups, each with its picture, its
/// name and its setting as the value line, and the arrow to its settings. The Puzzles list is this with Start below
/// it (`QuizzesView`), and a saved round's puzzles are chosen on it too (ADR 0380 D2, D3), so both read the same. A
/// tap picks one alone, or where they mix, ticks it (ADR 0417 D1). Without the plan all but Name the note draw the
/// lock, a stored pick of one isn't shown, and a tap on one opens the wall, titled with the puzzle (D9). Its one
/// sheet hangs at its root, never on a row (the iOS 18 row-sheet trap).
struct QuizChoiceList<Foot: View>: View {
    let intro: String
    @Binding var ticks: Set<Quiz>
    /// Whether each row has a tick, and more than one can be on: always for a saved round's puzzles, and on the Puzzles
    /// list only while *Mix* is.
    var mixes = true
    @Binding var settings: QuizSettings
    /// The player's neck and spelling, for the value lines and the settings' strings and keys.
    let instrument: Instrument
    let spelling: NoteSpelling
    /// Under the rows, inside the scroll: the list's length at the accessibility sizes.
    let foot: Foot
    var place: QuizRowPlace = .list

    @Environment(PlanStore.self) private var plan: PlanStore?
    @State private var sheet: QuizChoiceSheet?

    init(intro: String, ticks: Binding<Set<Quiz>>, mixes: Bool = true, settings: Binding<QuizSettings>,
         instrument: Instrument, spelling: NoteSpelling, place: QuizRowPlace = .list, @ViewBuilder foot: () -> Foot) {
        self.intro = intro
        self.place = place
        self.mixes = mixes
        _ticks = ticks
        _settings = settings
        self.instrument = instrument
        self.spelling = spelling
        self.foot = foot()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 4) {
                Text(intro)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
                ForEach(Quiz.Group.allCases, id: \.self) { group in
                    Text(QuizCopy.name(group))
                        .font(.futura(.footnote, weight: .bold))
                        .foregroundStyle(PocketColor.toolkit)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.horizontal, 4)
                        .padding(.top, 8)
                        .padding(.bottom, 2)
                    ForEach(Quiz.allCases.filter { $0.group == group }, id: \.self) { quiz in
                        row(quiz)
                    }
                }
                foot
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .readableWidth()
        }
        .scrollsPastItsButtons()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PocketColor.background.ignoresSafeArea())
        .sheet(item: $sheet) { sheet in sheetContent(sheet) }
    }

    private func row(_ quiz: Quiz) -> some View {
        let locked = isLocked(quiz)
        let value = QuizCopy.value(of: quiz, in: settings, on: instrument, preference: spelling)
        return QuizRow(quiz: quiz, value: value,
                       isTicked: !locked && ticks.contains(quiz), isLocked: locked, showsTick: mixes,
                       choose: { choose(quiz) }, options: { openSheet(quiz) }, place: place)
    }

    /// Locked while StoreKit says the plan is off, and never before it has said, and never Name the note.
    private func isLocked(_ quiz: Quiz) -> Bool { !quiz.isFree && plan.showsPlanLocks }

    private func isOpen(_ quiz: Quiz) -> Bool { quiz.isFree || plan.planIsOn }

    private func choose(_ quiz: Quiz) {
        guard isOpen(quiz) else {
            sheet = .wall(quiz)
            return
        }
        let next = QuizChoices.tapping(quiz, in: ticks, mixes: mixes)
        guard next != ticks else { return }    // the one that's picked already
        haptic(.light)
        ticks = next
    }

    /// Bought at its wall, the puzzle tapped is picked, or ticked where they mix.
    private func bought(_ quiz: Quiz) {
        if !ticks.contains(quiz) { ticks = QuizChoices.tapping(quiz, in: ticks, mixes: mixes) }
    }

    private func openSheet(_ quiz: Quiz) {
        sheet = isOpen(quiz) ? .settings(quiz) : .wall(quiz)
    }

    /// A puzzle's sheet is gated like any screen (D9): all but Name the note's sit behind the plan, and the wall,
    /// once the plan is bought there, picks the puzzle tapped and closes, so the player stays where they were.
    @ViewBuilder private func sheetContent(_ sheet: QuizChoiceSheet) -> some View {
        switch sheet {
        case .settings(let quiz) where quiz.isFree:
            settingsSheet(quiz)
        case .settings(let quiz):
            PlanGated(.quizzes, presentation: .modal, title: QuizCopy.name(quiz)) { settingsSheet(quiz) }
        case .wall(let quiz):
            PlanGated(.quizzes, presentation: .modal, title: QuizCopy.name(quiz)) {
                ThemeArrives { bought(quiz) }
            }
        }
    }

    private func settingsSheet(_ quiz: Quiz) -> some View {
        QuizSettingsSheet(quiz: quiz, settings: $settings, instrument: instrument, spelling: spelling) {
            ticks = QuizChoices.setting(quiz, in: ticks, mixes: mixes)
        }
    }
}

/// A puzzle's sheet: its settings, or the wall where it's on the plan and the plan is off.
private enum QuizChoiceSheet: Identifiable {
    case settings(Quiz)
    case wall(Quiz)

    var id: String {
        switch self {
        case .settings(let quiz): "settings.\(quiz.rawValue)"
        case .wall(let quiz): "wall.\(quiz.rawValue)"
        }
    }
}
