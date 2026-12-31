import SwiftUI

/// What a saved **Puzzles** exercise asks (ADR 0380 D5), as its screen and its routine block's preview show it:
/// each round's length, its puzzles with their settings, and what it works on, which comes from them (D3). Its
/// screen in the library has *Edit puzzles* under the puzzles (D3); a routine's block and its preview don't.
struct SavedPuzzlesSummary: View {
    let content: QuizExerciseContent
    let instrument: Instrument
    let spelling: NoteSpelling
    /// Opens Edit puzzles; `nil` where the puzzles can't be changed.
    var edit: (() -> Void)?

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(QuizCopy.eachRound(quizzes: content.quizzes.count, length: content.length))
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                .padding(.horizontal, 4)
                .padding(.top, 8)
                .accessibilityIdentifier(UITestHooks.savedPuzzlesRound)
            puzzles
            if let edit { editButton(edit) }
            worksOn
                .padding(.horizontal, 4)
                .padding(.top, 14)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// One card, a row a puzzle, in the list's order.
    private var puzzles: some View {
        VStack(spacing: 0) {
            ForEach(Array(content.ordered.enumerated()), id: \.element) { index, quiz in
                if index > 0 {
                    Rectangle().fill(PocketColor.surfaceSubtle).frame(height: 1)
                }
                row(quiz)
            }
        }
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(PocketColor.surfaceSubtle))
    }

    /// Its picture, name and setting, as on the list, with nothing to tick: it's saved.
    private func row(_ quiz: Quiz) -> some View {
        let value = QuizCopy.value(of: quiz, in: content.settings, on: instrument, preference: spelling)
        return HStack(spacing: 12) {
            if !typeSize.isAccessibilitySize { QuizPicture(quiz: quiz) }
            VStack(alignment: .leading, spacing: 1) {
                Text(QuizCopy.name(quiz))
                    .font(.futura(.callout, weight: .bold))
                    .foregroundStyle(PocketColor.textPrimary)
                Text(value)
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(UITestHooks.savedPuzzlesRow(quiz.rawValue))
    }

    /// *Edit puzzles*, centred under the card, as the mockup drew it.
    private func editButton(_ edit: @escaping () -> Void) -> some View {
        Button {
            haptic(.light)
            edit()
        } label: {
            Label(QuizCopy.editPuzzles, systemImage: "pencil")
                .font(.futura(.callout, weight: .bold))
                .foregroundStyle(PocketColor.practice)
                .padding(.horizontal, 20)
                .frame(minHeight: 44)
                .background(Capsule().fill(PocketColor.surfaceStandard))
                .contentShape(Capsule())
        }
        .buttonStyle(.plainInSheet)
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
        .accessibilityIdentifier(UITestHooks.editPuzzles)
    }

    /// What it works on, by name: its puzzles', not chosen (D3).
    @ViewBuilder private var worksOn: some View {
        let vocabulary = SkillVocabulary()
        let names = content.skills.map { vocabulary.name($0) }
        if !names.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                Text(QuizCopy.worksOn)
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                ForEach(names, id: \.self) { name in
                    Text(name)
                        .font(.futura(.callout))
                        .foregroundStyle(PocketColor.textPrimary)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// In place of a saved exercise's puzzles where a newer Red Moon saved puzzles this one doesn't have
/// (`Exercise.hasUnreadableContent`): it can't be asked, and nothing here writes to it.
struct SavedPuzzlesNewerVersion: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(QuizCopy.newerVersionTitle)
                .font(.futura(.headline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
            Text(QuizCopy.newerVersionDetail)
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
