import SwiftUI

/// The routine beside the block that's playing, on an iPad on its side (ADR 0382 D4): every block in order, the one
/// on stage marked, and *Previous* and *Skip* under them, level with the transport. It says what the progress strip
/// says in one column (ADR 0071), and what the strip has no room to: what each block is, and how long it runs.
///
/// **Tapping a block goes there** (Tomisin, 2026-12-22: "tapping a block jumps there"), and leaves the one playing
/// as Skip does. A block is ticked once it has run to its end, so one that was skipped isn't.
struct RoutineSetList: View {
    let player: RoutineSessionPlayer
    let panes: RunPanes
    /// What the block on stage adds: its settings while it's stopped, its staircase while it's paused.
    let aside: RoutineBlockAside.Content?

    var body: some View {
        VStack(spacing: RunPanes.sideSpacing) {
            blocks
            if let aside { AsideCard(aside: aside, barHeight: panes.sideStairsHeight) }
            HStack(spacing: RunPanes.sideSpacing) {
                step("Previous", symbol: "chevron.left", spoken: "Previous block", isOn: player.canGoBack) {
                    player.back()
                }
                step("Skip", symbol: "chevron.right", spoken: "Skip to next block", isOn: true) {
                    player.skip()
                }
            }
        }
        .frame(width: panes.sideWidth)
        .padding(.top, RunPanes.margin)
        .padding(.trailing, RunPanes.margin)
        .padding(.bottom, RunPanes.sideBottom)
    }

    // MARK: - The blocks

    private var blocks: some View {
        VStack(spacing: 8) {
            RowOrColumn(alignment: .firstTextBaseline, spacing: 24) {
                RowTitle(player.routineName, symbol: nil)
                    .font(.futura(.title3, weight: .bold))
                    .foregroundStyle(PocketColor.textPrimary)
                    .lineLimitUntilLarge(2)
                    .accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("Block \(player.progressLabel)")
                    .font(.futura(.subheadline))
                    .monospacedDigit()
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize()
            }
            .padding(.horizontal, 12)
            .padding(.top, RunPanes.sideCardPadding)
            ScrollViewReader { scroll in
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(player.stages.enumerated()), id: \.element.id) { index, stage in
                            row(stage, at: index)
                        }
                    }
                    .padding(.bottom, 8)
                }
                .scrollBounceBehavior(.basedOnSize)
                // The block on stage stays in sight in a routine longer than the card.
                .onChange(of: player.currentIndex, initial: true) { old, index in
                    guard player.stages.indices.contains(index) else { return }
                    let block = player.stages[index].id
                    if old == index { scroll.scrollTo(block) } else { withAnimation { scroll.scrollTo(block) } }
                }
            }
        }
        .padding(.horizontal, 8)
        .runSideCard()
        .accessibilityElement(children: .contain)
    }

    private func row(_ stage: RoutineStage, at index: Int) -> some View {
        let isOnStage = index == player.currentIndex
        return RoutineSetListRow(stage: stage, number: index + 1, isOnStage: isOnStage,
                                 isFinished: player.hasFinished(blockAt: index),
                                 repLabel: isOnStage ? player.repLabel : "") {
            guard !isOnStage else { return }
            player.jump(to: index)
            haptic(.light)
        }
        .id(stage.id)
    }

    // MARK: - Previous and Skip

    private func step(_ title: String, symbol: String, spoken: String, isOn: Bool,
                      action: @escaping () -> Void) -> some View {
        let isForward = symbol == "chevron.right"
        let chevron = Image(systemName: symbol)
            .foregroundStyle(isOn ? PocketColor.practice : PocketColor.textSecondary.opacity(0.35))
        return Button {
            action()
            haptic(.light)
        } label: {
            HStack(spacing: 10) {
                if !isForward { chevron }
                Text(title)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(isOn ? PocketColor.textPrimary : PocketColor.textSecondary.opacity(0.6))
                if isForward { chevron }
            }
            .font(.futura(.headline))
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(RoundedRectangle(cornerRadius: 14).fill(PocketColor.surfaceSubtle))
            .contentShape(Rectangle())
        }
        .buttonStyle(RunCardButtonStyle())
        .disabled(!isOn)
        .accessibilityLabel(spoken)
    }
}

/// One block in the list: its number, its icon or a tick, its name and length, and what it plays.
struct RoutineSetListRow: View {
    let stage: RoutineStage
    let number: Int
    let isOnStage: Bool
    let isFinished: Bool
    /// *Rep 2 of 3* on the block that's playing, when it plays more than once (ADR 0076).
    let repLabel: String
    let onTap: () -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    private var isRest: Bool { stage.kind == .rest }
    /// The blocks still to play stand out from the ones behind and the rests between.
    private var isQuiet: Bool { !isOnStage && (isFinished || isRest) }

    private var detail: String? {
        let parts = [repLabel, stage.detailLine ?? ""].filter { !$0.isEmpty }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    var body: some View {
        let length = stage.lengthLabel()
        Button(action: onTap) {
            Group {
                if textSize.isAccessibilitySize {
                    // Beside its number and its icon a name had half of the card.
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 12) {
                            place
                            icon
                            Spacer(minLength: 0)
                            time(length)
                        }
                        name
                        playing
                    }
                } else {
                    HStack(spacing: 12) {
                        place
                        icon
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                name
                                Spacer(minLength: 0)
                                time(length)
                            }
                            playing
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: isRest ? 60 : 82)
            .background {
                if isOnStage { RoundedRectangle(cornerRadius: 16).fill(PocketColor.practiceCardWash) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(RunCardButtonStyle())
        .accessibilityLabel("Block \(number), \(stage.title)")
        .accessibilityValue(spoken(length: length))
        .accessibilityHint(isOnStage ? "" : "Goes to this block")
        .accessibilityAddTraits(isOnStage ? .isSelected : [])
    }

    private var place: some View {
        Text("\(number)")
            .font(.pocketMono(.footnote))
            .foregroundStyle(isOnStage ? PocketColor.textPrimary : PocketColor.textSecondary)
            .frame(minWidth: 18)
    }

    private var name: some View {
        RowTitle(stage.title, symbol: nil)
            .font(.futura(.body, weight: isOnStage ? .bold : nil))
            .foregroundStyle(isQuiet ? PocketColor.textSecondary : PocketColor.textPrimary)
            .lineLimitUntilLarge(2)
            .multilineTextAlignment(.leading)
    }

    @ViewBuilder private func time(_ length: String?) -> some View {
        if let length {
            Text(length)
                .font(.futura(.footnote))
                .monospacedDigit()
                .foregroundStyle(isOnStage ? PocketColor.textPrimary : PocketColor.textSecondary)
                .fixedSize()
        }
    }

    @ViewBuilder private var playing: some View {
        if let detail {
            Text(detail)
                .font(.futura(.footnote))
                .foregroundStyle(isOnStage ? PocketColor.practice : PocketColor.textSecondary)
                .lineLimitUntilLarge(1)
        }
    }

    private var icon: some View {
        Image(systemName: isFinished && !isOnStage ? "checkmark" : stage.symbolName)
            .font(.futura(.subheadline, weight: .semibold))
            .foregroundStyle(isQuiet ? PocketColor.textSecondary : PocketColor.practice)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its circle doesn't grow
            .frame(width: 40, height: 40)
            .background(Circle().fill(isQuiet ? PocketColor.surfaceStandard : PocketColor.practiceCircleWash))
    }

    /// The block on stage says so by being selected: it may be stopped, so not that it's playing.
    private func spoken(length: String?) -> String {
        [isFinished && !isOnStage ? "finished" : nil, detail, length].compactMap { $0 }.joined(separator: ", ")
    }
}

/// What the block on stage adds under the list: its settings, or its staircase.
private struct AsideCard: View {
    let aside: RoutineBlockAside.Content
    let barHeight: CGFloat

    var body: some View {
        if let chart = aside.words.chart {
            RunChartCard(chart: chart, barHeight: barHeight)
                .fixedSize(horizontal: false, vertical: true)
        } else if let settings = aside.words.settings {
            VStack(spacing: 0) {
                PracticeSettingsRow(summary: settings, inCard: true, onOpen: aside.openSettings)
                if aside.words.canSave {
                    SaveChangesButton(accessibilityLabel: "Save changes to this block", action: aside.save)
                        .padding(.bottom, 12)
                }
            }
            .padding(.horizontal, RunPanes.sideCardPadding)
            .padding(.vertical, RunSideCardStyle.inset / 2)
            .fixedSize(horizontal: false, vertical: true)   // the list scrolls, so it gives up the height
            .runSideCard()
        }
    }
}
