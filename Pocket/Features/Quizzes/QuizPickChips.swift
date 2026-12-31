import SwiftUI

/// What a puzzle asks about, as chips, each on or off: intervals (ADR 0378 D2), kinds of chord and scales (ADR
/// 0404 D5, D6). As few as it can ask with stay on.
struct QuizPickChips<Value: Hashable>: View {
    struct Option {
        let value: Value
        let text: String
        /// A second line: a kind's tones.
        var detail: String?
        var spoken: String?
        /// The fewest are on, and this is one of them. It looks as on as any other: a tap leaves it as it is.
        var staysOn = false
    }

    let options: [Option]
    let picked: Set<Value>
    var columns = 3
    /// Fewer to a row at the accessibility sizes: in three, AX5 on the SE cut the intervals to *Mino…* and *Majo…*.
    var largeTextColumns = 2
    /// What VoiceOver says of a chip that stays on.
    let whyItStays: String
    let identifier: (Value) -> String
    let flip: (Value) -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let count = typeSize.isAccessibilitySize ? largeTextColumns : columns
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: count), spacing: 6) {
            ForEach(options, id: \.value) { option in chip(option) }
        }
    }

    private func chip(_ option: Option) -> some View {
        let isOn = picked.contains(option.value)
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return Button {
            guard !option.staysOn else { return }
            haptic(.light)
            flip(option.value)
        } label: {
            VStack(spacing: 1) {
                Text(option.text).font(.futura(.subheadline, weight: .bold))
                if let detail = option.detail { Text(detail).font(.futura(.caption)) }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(isOn ? PocketColor.toolkit : PocketColor.textSecondary)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: option.detail == nil ? 44 : 52)
            .background(shape.fill(isOn ? PocketColor.toolkitCircleWash : PocketColor.surfaceSubtle))
            .overlay { shape.strokeBorder(isOn ? PocketColor.toolkit : Color.clear, lineWidth: 2) }
            .contentShape(shape)
        }
        .buttonStyle(.plainInSheet)
        .accessibilityLabel(option.spoken ?? option.text)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint(option.staysOn ? whyItStays : "")
        .accessibilityIdentifier(identifier(option.value))
    }
}

/// The twelve intervals, after Two notes' *Same note* where the sheet has one (ADR 0404 D4). The last interval on
/// can't be turned off: a puzzle never asks about none.
struct QuizIntervalChips: View {
    let picked: IntervalSet
    /// Two notes: whether the same note is asked too; `nil` where there's no such chip.
    var sameNote: Bool?
    let flip: (Int) -> Void

    var body: some View {
        let last = picked.semitones.count == 1 ? picked.semitones.first : nil
        QuizPickChips(options: ((sameNote == nil ? [] : [0]) + IntervalSet.range).map { interval in
                          .init(value: interval, text: QuizCopy.capitalised(QuizCopy.interval(interval)),
                                staysOn: interval == last)
                      },
                      picked: Set(picked.semitones + (sameNote == true ? [0] : [])),
                      whyItStays: "The last interval picked stays on.",
                      identifier: UITestHooks.quizIntervalChip, flip: flip)
    }
}

/// The kinds of chord a puzzle asks about (ADR 0404 D5): quick picks, then a chip for each with its tones.
struct QuizKindChips: View {
    let picked: ChordKinds
    /// By ear, one kind alone leaves nothing to tell apart, so two stay on.
    var fewest = 1
    let set: (ChordKinds) -> Void

    var body: some View {
        QuizSegments(options: QuizCopy.kindPicks.map { .init(value: $0.kinds, text: $0.text, spoken: $0.spoken) },
                     selection: QuizCopy.kindPicks.first { $0.kinds == picked }?.kinds, isSmall: true, choose: set)
        QuizPickChips(options: ChordKinds.asked.map { kind in
                          let words = QuizCopy.kindChip(kind)
                          return .init(value: kind, text: words.name, detail: words.tones,
                                       spoken: QuizCopy.capitalised(QuizCopy.kindWord(kind)),
                                       staysOn: picked.contains(kind) && picked.qualities.count <= fewest)
                      },
                      picked: Set(picked.qualities), columns: 4,
                      whyItStays: fewest == 1 ? "The last kind picked stays on." : "Two kinds stay on.",
                      identifier: { UITestHooks.quizKindPick($0.rawValue) }, flip: { kind in
                          if let next = picked.flipping(kind) { set(next) }
                      })
            .padding(.top, 2)
    }
}

/// The scales a puzzle asks about (ADR 0404 D6), of those it offers.
struct QuizScaleChips: View {
    let picked: ScaleSet
    let offers: ScaleSet
    var fewest = 1
    let set: (ScaleSet) -> Void

    var body: some View {
        QuizPickChips(options: offers.scales.map { scale in
                          .init(value: scale, text: scale.displayName,
                                staysOn: picked.contains(scale) && picked.scales.count <= fewest)
                      },
                      picked: Set(picked.scales), columns: 2, largeTextColumns: 1,
                      whyItStays: fewest == 1 ? "The last one picked stays on." : "Two stay on.",
                      identifier: { UITestHooks.quizScalePick($0.rawValue) }, flip: { scale in
                          if let next = picked.flipping(scale) { set(next) }
                      })
    }
}
