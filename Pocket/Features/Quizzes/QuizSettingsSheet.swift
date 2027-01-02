import SwiftUI

/// A puzzle's settings, all at once (ADR 0378 D2, D3), from the arrow on its row. Name the note and Find the note
/// open pages of their own (ADR 0379 D1). The list is told of any change, since a player setting one up means to play
/// it (`QuizChoices.setting`). The list keeps what's set, and a round asks nothing outside it (ADR 0404 D1).
struct QuizSettingsSheet: View {
    let quiz: Quiz
    @Binding var settings: QuizSettings
    /// The player's instrument and spelling, for the options' strings and keys, and the guide's.
    let instrument: Instrument
    let spelling: NoteSpelling
    let changed: () -> Void

    /// Its guide, pushed from the ⓘ (ADR 0418 D2), and how tall the sheet was before it.
    @State private var showsGuide = false
    @State private var detent = PresentationDetent.medium
    @State private var detentBefore = PresentationDetent.medium
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    content
                    if QuizLooks.quizzes.contains(quiz) { quickLook }
                }
                .padding(16)
                .readableWidth()
            }
            .scrollsPastItsButtons()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle(QuizCopy.name(quiz))
            .navigationBarTitleDisplayMode(.inline)
            .tint(PocketColor.toolkit)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showsGuide = true } label: { Image(systemName: "info.circle") }
                        .foregroundStyle(PocketColor.toolkit)
                        .accessibilityLabel(QuizCopy.guide(to: quiz))
                        .accessibilityIdentifier(UITestHooks.quizGuideInSettings)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(QuizCopy.done) { dismiss() }
                        .font(.futura(.headline))
                        .foregroundStyle(PocketColor.toolkit)
                        .accessibilityIdentifier(UITestHooks.quizSheetDone)
                }
            }
            .navigationDestination(isPresented: $showsGuide) {
                QuizGuideGate(quiz: quiz, presentation: .pushed) {
                    QuizGuideView(quiz: quiz, instrument: instrument, spelling: spelling,
                                  modeStart: settings.modeStart)
                }
            }
        }
        .presentationDetents([.medium, .large], selection: $detent)
        // A guide has more to it than half a screen shows.
        .onChange(of: showsGuide) { _, shows in
            if shows { detentBefore = detent }
            detent = shows ? .large : detentBefore
        }
    }

    @ViewBuilder private var content: some View {
        switch quiz {
        case .nameTheNote:
            QuizNoteOptionsForm(options: binding(\.nameTheNote), find: false, neck: neck, spelling: spelling)
        case .findTheNote:
            QuizNoteOptionsForm(options: binding(\.findTheNote), find: true, neck: neck, spelling: spelling)
        case .twoNotes:
            twoNotesIntervals
        case .triads: triads
        case .stayInPosition: stayInPosition
        case .hearTheGap:
            intervals(\.gapIntervals, picks: QuizCopy.gapPicks)
            heading(QuizCopy.howItPlaysHeading)
            QuizSegments(options: GapPlays.allCases.map { plays -> QuizSegments<GapPlays>.Option in
                let words = QuizCopy.segment(plays)
                return .init(value: plays, text: words.text, spoken: words.spoken)
            }, selection: settings.gapPlays) { plays in update { $0.gapPlays = plays } }
        case .chordTones: kinds(\.chordToneKinds)
        case .chordTonesByEar: kinds(\.chordTonesByEarKinds)
        case .whichChord:
            kinds(\.whichChordKinds, fewest: QuizSettings.fewestToTellApart)
            QuizSheetHeading(text: QuizCopy.howItPlaysHeading)
            segments(ChordPlays.allCases, chosen: settings.whichChordPlays, words: QuizCopy.segment) {
                $0.whichChordPlays = $1
            }
        case .whichScale:
            scales(\.whichScales, of: .toHear, heading: QuizCopy.scalesHeading, fewest: QuizSettings.fewestToTellApart)
        case .makeTheMode:
            startsFrom
            scales(\.modesToMake, of: settings.modeStart.offers, heading: QuizCopy.modesHeading)
            shapes(\.modeShapes)
            labels(\.modeLabels)
        case .finishTheScale:
            scales(\.scalesToFinish, of: .toFinish, heading: QuizCopy.scalesHeading)
            shapes(\.finishShapes)
            labels(\.finishLabels)
        case .chordsInTheScale: chordsInTheScale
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

    /// Quick look (ADR 0439), last in the four sheets that have it.
    @ViewBuilder private var quickLook: some View {
        let hasNothingToShow = quiz == .triads && settings.triadsAsk == .find
        heading(QuizCopy.quickLook)
        QuizSegments(options: ([nil] + QuizLook.allCases.map(Optional.some)).map { look in
                         let words = QuizCopy.segment(look)
                         return QuizSegments<QuizLook?>.Option(value: look, text: words.text, spoken: words.spoken)
                     },
                     selection: .some(settings.looks[quiz]),
                     identifier: { UITestHooks.quizLookPick($0?.rawValue ?? "off") },
                     choose: { look in update { $0.looks[quiz] = look } })
            .disabled(hasNothingToShow)
            .opacity(hasNothingToShow ? 0.5 : 1)
        note(QuizCopy.lookLine(quiz, in: settings))
        if isVoiceOverOn { note(QuizCopy.lookWithVoiceOver) }
    }

    var neck: QuizNeck { .of(instrument) }

    func update(_ change: (inout QuizSettings) -> Void) {
        var next = settings
        change(&next)
        settings = next
        changed()
    }

    /// One puzzle's options, kept as they're changed.
    private func binding(_ path: WritableKeyPath<QuizSettings, NoteOptions>) -> Binding<NoteOptions> {
        Binding(get: { settings[keyPath: path] }, set: { options in update { $0[keyPath: path] = options } })
    }

    func heading(_ text: String) -> some View { QuizSheetHeading(text: text) }

    /// Choices one under another, the chosen one ticked.
    func list<Value: Hashable>(_ values: [Value], chosen: Value, label: @escaping (Value) -> String,
                               set: @escaping (inout QuizSettings, Value) -> Void) -> some View {
        QuizSheetGroup {
            ForEach(Array(values.enumerated()), id: \.element) { index, value in
                if index > 0 { QuizSheetDivider() }
                QuizCheckRow(title: label(value), isOn: value == chosen) { update { set(&$0, value) } }
            }
        }
    }

    /// Pills, one chosen: *How it plays*, *Keys*, *Ask for*.
    func segments<Value: Hashable>(_ values: [Value], chosen: Value,
                                   words: @escaping (Value) -> (text: String, spoken: String),
                                   set: @escaping (inout QuizSettings, Value) -> Void) -> some View {
        QuizSegments(options: values.map { value in
            let said = words(value)
            return QuizSegments<Value>.Option(value: value, text: said.text, spoken: said.spoken)
        }, selection: chosen) { value in update { set(&$0, value) } }
    }

    // MARK: - Chips

    /// Two notes: its two quick picks, which say whether the same note is asked, then the same note's own chip and
    /// the twelve intervals (ADR 0404 D4).
    @ViewBuilder private var twoNotesIntervals: some View {
        let picked = settings.twoNotesIntervals, sameNote = settings.twoNotesSameNote
        let picks = Array(QuizCopy.twoNotesPicks.enumerated())
        heading(QuizCopy.intervalsHeading)
        QuizSegments(options: picks.map { index, pick in .init(value: index, text: pick.text, spoken: pick.spoken) },
                     selection: picks.first { $1.intervals == picked && $1.sameNote == sameNote }?.offset) { index in
            let pick = QuizCopy.twoNotesPicks[index]
            update {
                $0.twoNotesIntervals = pick.intervals
                $0.twoNotesSameNote = pick.sameNote
            }
        }
        QuizIntervalChips(picked: picked, sameNote: sameNote) { interval in
            if interval == 0 {
                update { $0.twoNotesSameNote.toggle() }
            } else if let next = picked.flipping(interval) {
                update { $0.twoNotesIntervals = next }
            }
        }
        .padding(.top, 2)
    }

    @ViewBuilder private func kinds(_ path: WritableKeyPath<QuizSettings, ChordKinds>, fewest: Int = 1) -> some View {
        heading(QuizCopy.kindsHeading)
        QuizKindChips(picked: settings[keyPath: path], fewest: fewest) { kinds in update { $0[keyPath: path] = kinds } }
        if fewest > 1 { twoAtLeast }
    }

    /// Why a tap on one of the last two leaves it on.
    private var twoAtLeast: some View { note(QuizCopy.twoAtLeast) }

    /// A line under a choice.
    func note(_ text: String) -> some View {
        Text(text)
            .font(.futura(.footnote))
            .foregroundStyle(PocketColor.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4)
            .padding(.top, 2)
    }

    @ViewBuilder private func scales(_ path: WritableKeyPath<QuizSettings, ScaleSet>, of offers: ScaleSet,
                                     heading text: String, fewest: Int = 1) -> some View {
        heading(text)
        QuizScaleChips(picked: settings[keyPath: path], offers: offers, fewest: fewest) { scales in
            update { $0[keyPath: path] = scales }
        }
        if fewest > 1 { twoAtLeast }
    }

    /// *Start from*: the scale nearest each mode, or major for them all (ADR 0422 D1).
    @ViewBuilder private var startsFrom: some View {
        heading(QuizCopy.startHeading)
        segments(ModeStart.allCases, chosen: settings.modeStart, words: QuizCopy.segment) { $0.makeModes(from: $1) }
        note(QuizCopy.startLine(settings.modeStart))
    }

    /// *Labels*: the notes' names, or their intervals (ADR 0422 D5).
    @ViewBuilder private func labels(_ path: WritableKeyPath<QuizSettings, NeckLabels>) -> some View {
        heading(QuizCopy.labelsHeading)
        segments(NeckLabels.allCases, chosen: settings[keyPath: path], words: QuizCopy.segment) {
            $0[keyPath: path] = $1
        }
    }

    /// *Shapes*: each scale's most common, or all five (ADR 0404 D6).
    @ViewBuilder func shapes(_ path: WritableKeyPath<QuizSettings, ScaleShapes>) -> some View {
        heading(QuizCopy.shapesHeading)
        segments(ScaleShapes.allCases, chosen: settings[keyPath: path], words: QuizCopy.segment) {
            $0[keyPath: path] = $1
        }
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
            if let next = picked.flipping(interval) { update { $0[keyPath: path] = next } }
        }
        .padding(.top, 2)
    }
}
