import SwiftUI

/// Name the note's and Find the note's options (ADR 0379 D1): a small neck showing every place a round asks
/// from, four presets to start from, and rows that say their value (ADR 0258), each opening its page: Notes,
/// Frets and Strings. Find the note asks for one string, every place or both, mixed (ADR 0404 D3); Name the note
/// can bring slow answers back (D3).
struct QuizNoteOptionsForm: View {
    @Binding var options: NoteOptions
    let find: Bool
    let neck: QuizNeck
    let spelling: NoteSpelling

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if find {
            QuizSheetHeading(text: QuizCopy.askForHeading)
            QuizSegments(options: NoteOptions.AskFor.allCases.map { ask in
                let words = QuizCopy.askFor(ask)
                return .init(value: ask, text: words.text, spoken: words.spoken)
            }, selection: options.asksFor) { options.asksFor = $0 }
        }
        QuizPlacesPreview(options: options, neck: neck)
            .padding(.top, 8)
        QuizSheetHeading(text: QuizCopy.startFromHeading)
        presets
        rows
            .padding(.top, 10)
        if !find { slowToggle.padding(.top, 10) }
    }

    /// Two presets to a row; one at the accessibility sizes, where two cut their names short.
    private var presets: some View {
        let columns = typeSize.isAccessibilitySize ? 1 : 2
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns), spacing: 6) {
            ForEach(Array(NoteOptions.presets.enumerated()), id: \.offset) { index, preset in
                let words = QuizCopy.preset(preset, on: neck)
                let isOn = options.matches(preset)
                Button {
                    haptic(.light)
                    options.apply(preset)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(words.name)
                            .font(.futura(.callout, weight: .bold))
                            .foregroundStyle(isOn ? PocketColor.toolkit : PocketColor.textPrimary)
                        Text(words.detail)
                            .font(.futura(.caption))
                            .foregroundStyle(PocketColor.textSecondary)
                    }
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(isOn ? PocketColor.toolkitCircleWash : PocketColor.surfaceSubtle))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(isOn ? PocketColor.toolkit : Color.clear, lineWidth: 2)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plainInSheet)
                .accessibilityLabel("\(words.name): \(words.detail)")
                .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
                .accessibilityIdentifier(UITestHooks.quizPreset(index))
            }
        }
    }

    private var rows: some View {
        QuizSheetGroup {
            row(QuizCopy.notesTitle, value: QuizCopy.notesWords(options, preference: spelling), page: .notes)
            QuizSheetDivider()
            row(QuizCopy.fretsTitle, value: QuizCopy.fretsValue(options), page: .frets)
            QuizSheetDivider()
            row(QuizCopy.stringsTitle, value: QuizCopy.stringsWords(options, on: neck, lower: false), page: .strings)
        }
    }

    private func row(_ title: String, value: String, page: QuizNoteOptionsPage.Kind) -> some View {
        NavigationLink {
            QuizNoteOptionsPage(kind: page, options: $options, neck: neck, spelling: spelling)
        } label: {
            HStack(spacing: 8) {
                QuizRowText(title: title, value: value)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(PocketColor.textSecondary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plainInSheet)
        .accessibilityLabel("\(title), \(value)")
        .accessibilityIdentifier(UITestHooks.quizOptionsPage(page.rawValue))
    }

    private var slowToggle: some View {
        Toggle(isOn: $options.slowComesBack) {
            VStack(alignment: .leading, spacing: 2) {
                Text(QuizCopy.slowComesBack)
                    .font(.futura(.callout))
                    .foregroundStyle(PocketColor.textPrimary)
                Text(QuizCopy.slowComesBackDetail)
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .tint(PocketColor.confirm)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(PocketColor.surfaceSubtle))
        .accessibilityIdentifier(UITestHooks.quizSlowToggle)
    }
}

/// One of the options' pages (ADR 0379 D1), under the small neck: which notes, and in a key which; which
/// frets, and the player's own range; which strings.
struct QuizNoteOptionsPage: View {
    enum Kind: String {
        case notes, frets, strings
    }

    let kind: Kind
    @Binding var options: NoteOptions
    let neck: QuizNeck
    let spelling: NoteSpelling

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                QuizPlacesPreview(options: options, neck: neck)
                    .padding(.bottom, 6)
                switch kind {
                case .notes: notes
                case .frets: frets
                case .strings: strings
                }
            }
            .padding(16)
            .readableWidth()
        }
        .scrollsPastItsButtons()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var title: String {
        switch kind {
        case .notes: QuizCopy.notesTitle
        case .frets: QuizCopy.fretsTitle
        case .strings: QuizCopy.stringsTitle
        }
    }

    // MARK: - Notes

    @ViewBuilder private var notes: some View {
        QuizSheetGroup {
            ForEach(Array(NoteOptions.Notes.allCases.enumerated()), id: \.element) { index, choice in
                let words = QuizCopy.notesRow(choice, in: options, preference: spelling)
                if index > 0 { QuizSheetDivider() }
                QuizCheckRow(title: words.name, value: words.value, isOn: options.notes == choice) {
                    options.notes = choice
                }
            }
        }
        if options.notes == .key {
            QuizSheetHeading(text: QuizCopy.keyHeading)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
                ForEach(0..<12, id: \.self) { tonic in
                    keyChip(tonic)
                }
            }
            Text(QuizCopy.keyLine(options.key, preference: spelling))
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
                .padding(.horizontal, 4)
                .padding(.top, 2)
        }
    }

    private func keyChip(_ tonic: Int) -> some View {
        let name = ProgressionKey(tonic: tonic).tonicName(preference: spelling)
        let isOn = options.key == tonic
        return Button {
            haptic(.light)
            options.key = tonic
        } label: {
            Text(name)
                .font(.futura(.subheadline, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(isOn ? PocketColor.toolkit : PocketColor.textSecondary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isOn ? PocketColor.toolkitCircleWash : PocketColor.surfaceSubtle))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(isOn ? PocketColor.toolkit : Color.clear, lineWidth: 2)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plainInSheet)
        .accessibilityLabel(QuizCopy.keyName(tonic, preference: spelling))
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: - Frets

    @ViewBuilder private var frets: some View {
        QuizSheetGroup {
            ForEach(Array(NoteOptions.Frets.allCases.enumerated()), id: \.element) { index, choice in
                let words = QuizCopy.fretsRow(choice, in: options)
                if index > 0 { QuizSheetDivider() }
                QuizCheckRow(title: words.name, value: words.value, isOn: options.frets == choice) {
                    options.frets = choice
                }
            }
        }
        if options.frets == .own {
            QuizSheetGroup {
                QuizStepperRow(title: QuizCopy.fromFret, value: options.low,
                               canLower: options.low > NoteOptions.ownFrets.lowerBound,
                               canRaise: options.high - options.low + 1 > NoteOptions.fewestOwnFrets) { step in
                    options.setOwn(low: options.low + step, high: options.high)
                }
                QuizSheetDivider()
                QuizStepperRow(title: QuizCopy.toFret, value: options.high,
                               canLower: options.high - options.low + 1 > NoteOptions.fewestOwnFrets,
                               canRaise: options.high < NoteOptions.ownFrets.upperBound) { step in
                    options.setOwn(low: options.low, high: options.high + step)
                }
            }
            .padding(.top, 10)
        }
    }

    // MARK: - Strings

    @ViewBuilder private var strings: some View {
        let asked = Set(options.strings(on: neck))
        QuizSheetGroup {
            ForEach(Array(neck.strings), id: \.self) { string in
                if string > 0 { QuizSheetDivider() }
                QuizCheckRow(title: QuizCopy.stringRow(string, on: neck), value: "", isOn: asked.contains(string),
                             spoken: "\(QuizCopy.stringRow(string, on: neck)) string") {
                    toggle(string, asked: asked)
                }
            }
        }
        let picks = QuizCopy.stringPickPositions(on: neck)
        QuizSegments(options: picks.map { QuizSegments<Set<Int>>.Option(value: $0.positions, text: $0.name) },
                     selection: picks.first { $0.positions == Set(asked.map { NeckRoute.position($0, on: neck) }) }?
                        .positions) { positions in
            options.setStrings(positions)
        }
        .padding(.top, 10)
    }

    /// A string ticked or unticked, as the neck has it; the last one stays.
    private func toggle(_ string: Int, asked: Set<Int>) {
        var next = asked
        if next.contains(string) { next.remove(string) } else { next.insert(string) }
        guard !next.isEmpty else { return }
        options.setStrings(Set(next.map { NeckRoute.position($0, on: neck) }))
    }
}

/// The small neck at the top of the options (ADR 0379 D1): every place a round asks from, and how many.
struct QuizPlacesPreview: View {
    let options: NoteOptions
    let neck: QuizNeck

    var body: some View {
        let places = options.places(on: neck)
        let dots = Dictionary(uniqueKeysWithValues: places.map {
            ($0, QuizNeckView.Dot(style: .focus, spoken: ""))
        })
        VStack(alignment: .leading, spacing: 4) {
            QuizNeckView(neck: neck, frets: QuizNeck.frets, metrics: .preview, dots: dots)
                .accessibilityHidden(true)
            Text(QuizCopy.placesCaption(places.count))
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                .accessibilityIdentifier(UITestHooks.quizPlacesCaption)
        }
        .padding(.horizontal, 2)
    }
}
