import SwiftData
import SwiftUI

/// A drill that came in a routine you were sent, **to look at** while the plan is off (ADR 0393 D6). Nothing here plays,
/// changes or logs anything, and there's nothing to press.
struct SentExerciseView: View {
    let exercise: Exercise

    var body: some View {
        ScrollView {
            SentExerciseContent(exercise: exercise)
                .padding(20)
                .readableWidth()
        }
        .sentExerciseScreen(exercise)
    }
}

/// The page a drill somebody sent **on its own** is read on while the plan is off (ADR 0399): when it came, what's in
/// it, and a Start that says it needs the plan. It can be sent on, and it can be thrown away.
struct SentExercisePage: View {
    let exercise: Exercise
    let onStart: () -> Void

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var tooBigForALink = false
    @State private var confirmingDelete = false
    /// *Delete* was confirmed. The drill goes once this page has, which shows it until then.
    @State private var deleting = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Text(SentLine.page(from: exercise.receivedFrom, added: exercise.dateAdded))
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
                SentExerciseContent(exercise: exercise)
                if typeSize.isAccessibilitySize { SentStartPanel.sentence(for: .exercise) }
                deleteButton
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .readableWidth()
        }
        .scrollsPastItsButtons()
        .sentExerciseScreen(exercise)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ExerciseSendControl(file: .exercise(exercise), name: exercise.name, tooBig: $tooBigForALink)
            }
        }
        .safeAreaInset(edge: .bottom) { SentStartPanel(kind: .exercise, start: onStart) }
        .saysTooBigForALink($tooBigForALink)
        .onDisappear {
            guard deleting else { return }
            exercise.linkedSongs = []   // off them first: the page may have been opened from a song's own list
            context.delete(exercise)
            context.saveOrLog()     // not left to autosave: an app closed first would bring it back
        }
    }

    /// The only other delete is in the library, which is the plan's: without this one a drill kept could never go.
    private var deleteButton: some View {
        Button(role: .destructive) { confirmingDelete = true } label: { Text("Delete exercise").deleteWords() }
            .buttonStyle(.borderlessInSheet)
            .font(.futura(.body))
            // On the button it asks about: on iOS 26 a dialog points at the view it hangs from.
            .confirmationDialog("Delete this exercise?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    deleting = true
                    dismiss()
                }
            } message: {
                Text("Your notes and takes stay in your Journal.")
            }
    }
}

/// What a drill is, without playing it: its tempo, what the sender wrote, and what it plays, drawn.
struct SentExerciseContent: View {
    let exercise: Exercise

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            // A round's own card says how many questions it asks.
            if exercise.template != .quiz, !exercise.tempoLine.isEmpty {
                Text.saying(exercise.tempoLine)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            if !exercise.notes.isEmpty {
                Text(exercise.notes)
                    .font(.futura(.body))
                    .foregroundStyle(PocketColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if exercise.template == .quiz {
                PuzzlesRoundSummary(exercise: exercise)
            } else {
                ExerciseContentCards(exercise: exercise)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// What a drill plays, drawn: its strumming, its place on the neck, its chords. Shared with a routine block's preview.
struct ExerciseContentCards: View {
    let exercise: Exercise

    var body: some View {
        if let pattern = exercise.strumPattern { StrumPatternPreview(pattern: pattern) }
        if let drill = exercise.fretboardDrill { FretboardExercisePreview(drill: drill) }
        if let progression = exercise.chordProgression { ChordProgressionPreview(progression: progression) }
        if let sheet = exercise.strumChordSheet { StrumChordsPreview(sheet: sheet) }
    }
}

private extension View {
    func sentExerciseScreen(_ exercise: Exercise) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle(exercise.name.isEmpty ? "Untitled exercise" : exercise.name)
            .navigationBarTitleDisplayMode(.inline)
            .tint(PocketColor.practice)
    }
}
