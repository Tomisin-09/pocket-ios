import SwiftUI

/// A quiz's settings, all at once (ADR 0378 D2, D3), from the arrow on its row. Fill the gaps adds *Hide*.
/// Any change ticks the quiz, since a player setting one up means to play it. The list keeps what's set.
struct QuizSettingsSheet: View {
    let quiz: Quiz
    @Binding var settings: QuizSettings
    let tick: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    content
                }
                .padding(16)
                .readableWidth()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle(QuizCopy.name(quiz))
            .navigationBarTitleDisplayMode(.inline)
            .tint(PocketColor.toolkit)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(QuizCopy.done) { dismiss() }
                        .font(.futura(.headline))
                        .foregroundStyle(PocketColor.toolkit)
                        .accessibilityIdentifier(UITestHooks.quizSheetDone)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder private var content: some View {
        switch quiz {
        case .nameTheNote:
            list(NoteRange.allCases, chosen: settings.noteRange, label: QuizCopy.label) { $0.noteRange = $1 }
        case .twoNotes:
            intervals(\.twoNotesIntervals, picks: QuizCopy.twoNotesPicks)
        case .triads:
            list(TriadKinds.allCases, chosen: settings.triadKinds, label: QuizCopy.label) { $0.triadKinds = $1 }
        case .hearTheGap:
            intervals(\.gapIntervals, picks: QuizCopy.gapPicks)
            heading(QuizCopy.howItPlaysHeading)
            QuizSegments(options: GapPlays.allCases.map { plays -> QuizSegments<GapPlays>.Option in
                let words = QuizCopy.segment(plays)
                return .init(value: plays, text: words.text, spoken: words.spoken)
            }, selection: settings.gapPlays) { plays in update { $0.gapPlays = plays } }
        case .chordTones:
            list(ChordKinds.allCases, chosen: settings.chordToneKinds, label: QuizCopy.label) { $0.chordToneKinds = $1 }
        case .chordTonesByEar:
            list(ChordKinds.allCases, chosen: settings.chordTonesByEarKinds, label: QuizCopy.label) {
                $0.chordTonesByEarKinds = $1
            }
        case .fillTheGaps:
            heading(QuizCopy.chordsHeading)
            list(FillChords.allCases, chosen: settings.fillChords, label: QuizCopy.label) { $0.fillChords = $1 }
            heading(QuizCopy.hideHeading)
            QuizSegments(options: Hide.allCases.map { hide -> QuizSegments<Hide>.Option in
                let words = QuizCopy.segment(hide)
                return .init(value: hide, text: words.text, spoken: words.spoken)
            }, selection: settings.hide) { hide in update { $0.hide = hide } }
        case .whichProgression:
            // One choice for now: the player's own progressions are left open (ADR 0378, Open).
            list([QuizCopy.commonProgressions], chosen: QuizCopy.commonProgressions, label: { $0 },
                 set: { _, _ in })
        }
    }

    private func update(_ change: (inout QuizSettings) -> Void) {
        var next = settings
        change(&next)
        settings = next
        tick()
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .font(.futura(.footnote, weight: .bold))
            .foregroundStyle(PocketColor.textSecondary)
            .padding(.horizontal, 4)
            .padding(.top, 10)
            .accessibilityAddTraits(.isHeader)
    }

    /// Choices one under another, the chosen one ticked.
    private func list<Value: Hashable>(_ values: [Value], chosen: Value, label: @escaping (Value) -> String,
                                       set: @escaping (inout QuizSettings, Value) -> Void) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(values.enumerated()), id: \.element) { index, value in
                Button {
                    haptic(.light)
                    update { set(&$0, value) }
                } label: {
                    HStack {
                        Text(label(value))
                            .font(.futura(.callout))
                            .foregroundStyle(PocketColor.textPrimary)
                        Spacer(minLength: 8)
                        if value == chosen {
                            Image(systemName: "checkmark")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(PocketColor.toolkit)
                                .accessibilityHidden(true)
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(value == chosen ? [.isButton, .isSelected] : .isButton)
                .overlay(alignment: .bottom) {
                    if index < values.count - 1 {
                        Rectangle().fill(PocketColor.surfaceStandard).frame(height: 1).padding(.leading, 14)
                    }
                }
            }
        }
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(PocketColor.surfaceSubtle))
    }

    /// The intervals: two quick picks, and the twelve each on or off.
    @ViewBuilder private func intervals(_ path: WritableKeyPath<QuizSettings, IntervalSet>,
                                        picks: [QuizCopy.QuickPick]) -> some View {
        let picked = settings[keyPath: path]
        heading(QuizCopy.intervalsHeading)
        QuizSegments(options: picks.map {
                        QuizSegments<IntervalSet>.Option(value: $0.intervals, text: $0.text, spoken: $0.spoken)
                     },
                     selection: picks.first { $0.intervals == picked }?.intervals) { set in
            update { $0[keyPath: path] = set }
        }
        QuizIntervalChips(picked: picked) { interval in
            var semitones = Set(picked.semitones)
            if semitones.contains(interval) { semitones.remove(interval) } else { semitones.insert(interval) }
            guard let next = IntervalSet(semitones) else { return }
            update { $0[keyPath: path] = next }
        }
        .padding(.top, 2)
    }
}
