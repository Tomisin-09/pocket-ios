import SwiftUI

/// A puzzle's settings, all at once (ADR 0378 D2, D3), from the arrow on its row. Fill the gaps adds *Hide*;
/// Name the note and Find the note open pages of their own (ADR 0379 D1). Any change ticks the puzzle, since a
/// player setting one up means to play it. The list keeps what's set.
struct QuizSettingsSheet: View {
    let quiz: Quiz
    @Binding var settings: QuizSettings
    /// The player's neck and spelling, for the options' strings and keys.
    let neck: QuizNeck
    let spelling: NoteSpelling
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
            QuizNoteOptionsForm(options: binding(\.nameTheNote), find: false, neck: neck, spelling: spelling)
        case .findTheNote:
            QuizNoteOptionsForm(options: binding(\.findTheNote), find: true, neck: neck, spelling: spelling)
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
        case .whichChord:
            QuizSheetHeading(text: QuizCopy.kindsHeading)
            list(ChordKinds.allCases, chosen: settings.whichChordKinds, label: QuizCopy.label) {
                $0.whichChordKinds = $1
            }
            QuizSheetHeading(text: QuizCopy.howItPlaysHeading)
            segments(ChordPlays.allCases, chosen: settings.whichChordPlays, words: QuizCopy.segment) {
                $0.whichChordPlays = $1
            }
        case .numbersInAKey:
            QuizSheetHeading(text: QuizCopy.numbersHeading)
            list(NumberSet.allCases, chosen: settings.numbers, label: QuizCopy.label) { $0.numbers = $1 }
            QuizSheetHeading(text: QuizCopy.keysHeading)
            segments(NumberKeys.allCases, chosen: settings.numberKeys, words: QuizCopy.segment) { $0.numberKeys = $1 }
            QuizSheetHeading(text: QuizCopy.askForHeading)
            segments(NumbersAsk.allCases, chosen: settings.numbersAsk, words: QuizCopy.segment) { $0.numbersAsk = $1 }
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

    /// One puzzle's options, kept as they're changed, each change ticking the puzzle.
    private func binding(_ path: WritableKeyPath<QuizSettings, NoteOptions>) -> Binding<NoteOptions> {
        Binding(get: { settings[keyPath: path] }, set: { options in update { $0[keyPath: path] = options } })
    }

    private func heading(_ text: String) -> some View { QuizSheetHeading(text: text) }

    /// Choices one under another, the chosen one ticked.
    private func list<Value: Hashable>(_ values: [Value], chosen: Value, label: @escaping (Value) -> String,
                                       set: @escaping (inout QuizSettings, Value) -> Void) -> some View {
        QuizSheetGroup {
            ForEach(Array(values.enumerated()), id: \.element) { index, value in
                if index > 0 { QuizSheetDivider() }
                QuizCheckRow(title: label(value), isOn: value == chosen) { update { set(&$0, value) } }
            }
        }
    }

    /// Pills, one chosen: *How it plays*, *Keys*, *Ask for*.
    private func segments<Value: Hashable>(_ values: [Value], chosen: Value,
                                           words: @escaping (Value) -> (text: String, spoken: String),
                                           set: @escaping (inout QuizSettings, Value) -> Void) -> some View {
        QuizSegments(options: values.map { value in
            let said = words(value)
            return QuizSegments<Value>.Option(value: value, text: said.text, spoken: said.spoken)
        }, selection: chosen) { value in update { set(&$0, value) } }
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
