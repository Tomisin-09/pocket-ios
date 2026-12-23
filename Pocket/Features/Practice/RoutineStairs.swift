import SwiftUI

/// A command-anchored routine drawn as a staircase: one bar per plateau, height ∝ BPM
/// (normalised across the routine's span) and **width ∝ how long it holds**, so the command
/// dwell reads as the wide bar and the backoff tail as the dip after the summit. A faithful
/// picture of what a run will play (ADR 0045/0046) — within a narrowest and a widest bar
/// (`barWidths`), so a very long hold can't squeeze the rest to slivers (ADR 0270).
///
/// Shared between the Practice run screen (`ExerciseRunView`) and the legacy in-metronome
/// Training Mode sheet — extracted from the latter so it survives the Slice 4 dismantling and
/// has one home in the Practice feature.
struct RoutineStairs: View {
    let plateaus: [CommandRamp.Plateau]
    /// The **command** tempo — used to pin the BPM signpost to the dwell plateau by tempo, not by
    /// "which bar is widest" (which lands on the warm-up when the dwell is a single interval).
    let command: Int
    let tint: Color
    /// The unit the plateau tempos read in (ADR 0082) — `.bpm` for an exercise (the default),
    /// `.percent` for a loop, so the signpost reads "85%" not a mislabelled "85 BPM".
    var unit: TempoUnit = .bpm
    /// The plateau the run has reached — lit while a run is paused, the only time a running run shows its
    /// staircase (ADR 0371 D1). `nil` in the stopped setup preview, where every bar reads at one even weight
    /// (the dwell is conveyed by its width, not a permanent highlight).
    var currentIndex: Int?
    /// The phase whose row is open in Practice Settings (ADR 0221 D1): its bars at full weight, the
    /// rest dimmed, its caption in the tint — what ties a control to the bars it changes. Only the
    /// copy pinned in `PracticeSettingsSheet` sets it; a screen's staircase never does (ADR 0366 D3).
    /// Ignored while a run is paused, where the live cursor owns the lighting. `nil` reads as it always has.
    var highlightedPhase: RampPhase?
    /// The run's length, stated under the captions (ADR 0221 D10) — `≈ 1 min 5 s · 16 bars`. A total,
    /// not a countdown: the host passes the same string while the run plays. `nil` draws no line.
    var lengthLine: String?
    /// The height of the bar region; the `<bpm> BPM` signpost sits in a reserved strip above it so it never
    /// clips the tallest bar. The phone's 96 pt everywhere but a run screen on an iPad, which keeps the bars in
    /// proportion to their width (`RunScreenLayout`, ADR 0382 D4) through `barHeight(_:)`.
    var barAreaHeight: CGFloat = RunScreenLayout.phoneStairsHeight

    /// The same staircase with its bars this tall.
    func barHeight(_ height: CGFloat) -> RoutineStairs {
        var stairs = self
        stairs.barAreaHeight = height
        return stairs
    }

    private static let labelStripHeight: CGFloat = 15
    /// Height of the phase-caption row below the bars — a touch taller than the top signpost strip so
    /// descenders ("warm-up") don't clip.
    private static let captionHeight: CGFloat = 18

    /// How bright a given bar reads: the plateau reached is lit and the rest dim while paused; in the
    /// stopped preview every bar sits at one even weight. ADR 0131's pre-light of the next plateau went with
    /// the staircase shown while a run plays (ADR 0371 D1): the warning is in the line under the tempo.
    private func fill(forIndex index: Int) -> Double {
        guard let currentIndex else {
            guard let lit = litRange else { return 0.55 }
            return lit.contains(index) ? 0.95 : 0.22
        }
        return index == currentIndex ? 0.95 : 0.25
    }

    /// Which bars each phase drew — the one source for the captions and the open-row lighting.
    private var phaseRanges: [RampPhase: Range<Int>] {
        CommandRamp.phaseRanges(of: plateaus, command: command)
    }

    /// The bars an open row lights, while stopped — `nil` when no row is open, a run is playing, or the
    /// open phase drew nothing.
    private var litRange: Range<Int>? {
        guard currentIndex == nil, let highlightedPhase else { return nil }
        return phaseRanges[highlightedPhase]
    }

    /// The **command dwell** plateau — the one held *at command*, signposted with its BPM so the
    /// anchor tempo is legible without reading the summary above. Found by tempo, not by "which bar is
    /// widest" (see `CommandRamp.phaseRanges`), so the signpost stays on command even when the dwell
    /// is a single interval.
    private var dwellIndex: Int? { phaseRanges[.command]?.lowerBound }

    private var chartHeight: CGFloat { barAreaHeight + Self.labelStripHeight + 4 }

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                let low = plateaus.map(\.bpm).min() ?? 0
                let high = plateaus.map(\.bpm).max() ?? 1
                let span = max(1, high - low)
                let spacing: CGFloat = 4
                let widths = barWidths(across: geo.size.width - spacing * CGFloat(plateaus.count - 1))
                ZStack(alignment: .topLeading) {
                    HStack(alignment: .bottom, spacing: spacing) {
                        ForEach(Array(plateaus.enumerated()), id: \.offset) { index, plateau in
                            RoundedRectangle(cornerRadius: 3)
                                .fill(tint.opacity(fill(forIndex: index)))
                                .frame(width: widths[index],
                                       height: barAreaHeight * heightFraction(plateau.bpm, low, span))
                                .animation(.easeInOut(duration: 0.25), value: currentIndex)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    dwellLabel(low: low, span: span, widths: widths, spacing: spacing)
                }
            }
            .frame(height: chartHeight)
            // A container with no label of its own: VoiceOver reads what it did, and a UI test can measure the
            // chart, which is otherwise bars that say nothing (`IPadRunUITests`).
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(UITestHooks.runStairs)
            captionRow
            if let lengthLine {
                Text(lengthLine)
                    .font(.futura(.caption2))
                    .monospacedDigit()
                    .foregroundStyle(PocketColor.textSecondary)
                    .accessibilityLabel("Run length \(lengthLine)")
                    .frame(maxWidth: .infinity)
            }
        }
    }

    /// Narrowest group that still gets a caption. Below this the label would be unreadable however
    /// far it scaled down, so the phase goes unnamed rather than adding noise — the bars still show it.
    private static let minCaptionWidth: CGFloat = 26

    /// The phase captions, each **centred under the bars it names** — `warm-up` over the climb, `dwell`
    /// over the command bar (sharing the BPM signpost's x), then `reach` over the ascent to the summit
    /// and `back off` over the descent as two **separate** labels (they name distinct phases, so they
    /// read clearer split than joined). Centring every caption on its own group (rather than an even
    /// split, which floated them off their unequal-width bars) keeps each lined up with its step. A
    /// caption is omitted when its phase has no bars — no warm-up climb, no reach above command, or no
    /// backoff tail.
    ///
    /// Each label is **bounded by its own group's width** rather than sized to its text. Free-sized
    /// labels overlapped whenever one phase dominated the staircase: a fitted ramp gave the command
    /// plateau most of the width and printed "reach" and "back off" on top of each other. Constrained,
    /// two captions can abut but can never collide; a tight-but-legible one scales down, and one with
    /// no room at all (`minCaptionWidth`) is dropped.
    private var captionRow: some View {
        GeometryReader { geo in
            let spacing: CGFloat = 4
            let widths = barWidths(across: geo.size.width - spacing * CGFloat(plateaus.count - 1))
            let metrics = CaptionMetrics(widths: widths, spacing: spacing, midY: geo.size.height / 2)
            ZStack {
                ForEach(RampPhase.allCases) { phase in
                    if let range = phaseRanges[phase] {
                        let style = captionStyle(for: phase)
                        caption(phase.caption, style.color, weight: style.weight, over: range,
                                metrics: metrics)
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .frame(height: Self.captionHeight)
    }

    /// How a phase's caption reads. With a row open, only that phase's is in the tint; otherwise
    /// command's is, as the anchor.
    private func captionStyle(for phase: RampPhase) -> (color: Color, weight: Font.Weight) {
        let lit = litRange != nil ? highlightedPhase == phase : phase == .command
        return lit ? (tint, .semibold) : (PocketColor.textSecondary, .regular)
    }

    /// The bar-layout figures every caption placement needs — grouped so each caption call site takes
    /// one parameter instead of three.
    private struct CaptionMetrics {
        /// Each bar's drawn width, from `barWidths(across:)`.
        let widths: [CGFloat]
        let spacing: CGFloat
        /// Vertical centre of the caption row — the same for every label.
        let midY: CGFloat
    }

    /// One phase caption, centred on and bounded by the bars it names.
    @ViewBuilder
    private func caption(_ text: String, _ color: Color, weight: Font.Weight,
                         over range: Range<Int>, metrics: CaptionMetrics) -> some View {
        let width = Self.groupWidth(of: range, widths: metrics.widths, spacing: metrics.spacing)
        if width >= Self.minCaptionWidth {
            Text(text)
                .font(.futura(.caption2, weight: weight))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .frame(width: width)
                .position(x: Self.centerX(of: range, widths: metrics.widths, spacing: metrics.spacing),
                          y: metrics.midY)
        }
    }

    /// The on-screen width of a contiguous group of bars, including the spacing between them.
    private static func groupWidth(of range: Range<Int>, widths: [CGFloat], spacing: CGFloat) -> CGFloat {
        range.reduce(CGFloat(0)) { $0 + widths[$1] } + spacing * CGFloat(max(0, range.count - 1))
    }

    /// The narrowest a bar draws, so a short rung beside a long hold stays a step you can see
    /// (ADR 0270). It gives way when the row can't spare this much for every bar.
    private static let minBarWidth: CGFloat = 10
    /// The largest share of the row one bar takes, so a long hold leaves the other phases room.
    private static let maxBarShare: CGFloat = 0.7

    private func barWidths(across usable: CGFloat) -> [CGFloat] {
        Self.barWidths(plateaus.map(\.intervals), usable: usable)
    }

    /// Each bar's width: **in proportion to how long it holds**, held between `minBarWidth` and
    /// `maxBarShare` of the row, and always filling `usable` (ADR 0270). A bar past a bound is pinned
    /// there and the rest share what's left in proportion, so an ordinary run draws as it always did
    /// and only a lopsided one bends. Widest first: pinning a long hold frees room for the short ones,
    /// which may then clear the floor on their own. A lone bar (command alone) fills the row.
    private static func barWidths(_ intervals: [Int], usable: CGFloat) -> [CGFloat] {
        guard !intervals.isEmpty, usable > 0 else { return intervals.map { _ in 0 } }
        let weights = intervals.map { CGFloat(max(1, $0)) }
        let floor = min(minBarWidth, usable / CGFloat(weights.count))
        // Never so wide that the other bars can't all have the floor beside it.
        let ceiling = max(floor, min(usable * maxBarShare, usable - floor * CGFloat(weights.count - 1)))
        var pinned = [CGFloat?](repeating: nil, count: weights.count)
        for _ in 0...weights.count {
            let free = weights.indices.filter { pinned[$0] == nil }
            guard !free.isEmpty else { break }
            let remaining = usable - pinned.reduce(0) { $0 + ($1 ?? 0) }
            let share = free.reduce(0) { $0 + weights[$1] }
            let proposed = free.map { (index: $0, width: remaining * weights[$0] / share) }
            let over = proposed.filter { $0.width > ceiling }
            let under = proposed.filter { $0.width < floor }
            if !over.isEmpty {
                over.forEach { pinned[$0.index] = ceiling }
            } else if !under.isEmpty {
                under.forEach { pinned[$0.index] = floor }
            } else {
                proposed.forEach { pinned[$0.index] = $0.width }
                break
            }
        }
        // Everything pinned can leave the row short (a lone bar stops at the ceiling): stretch to fill.
        let widths = pinned.map { $0 ?? 0 }
        let total = widths.reduce(0, +)
        return total > 0 ? widths.map { $0 * usable / total } : widths
    }

    /// A bar's height as a share of the bar area — 30% at the run's lowest tempo, full at its highest.
    /// A run that holds one tempo throughout (command only, ADR 0221 D2) has no span to scale against,
    /// so it draws at a fixed 62% rather than sitting on the 30% floor as if it were the slowest bar.
    private func heightFraction(_ bpm: Int, _ low: Int, _ span: Int) -> Double {
        guard plateaus.contains(where: { $0.bpm != low }) else { return 0.62 }
        return 0.3 + 0.7 * Double(bpm - low) / Double(span)
    }

    /// The `<bpm> BPM` signpost, centred over the dwell bar and dropped down to sit just above that
    /// bar's top edge. `.position` centres the label regardless of its own width, so a wide label can
    /// overhang a narrow bar without disturbing layout. The y is clamped into the reserved top strip
    /// so it never clips when the command bar is itself the tallest (a no-reach routine).
    @ViewBuilder
    private func dwellLabel(low: Int, span: Int, widths: [CGFloat], spacing: CGFloat) -> some View {
        if let dwell = dwellIndex {
            let barTop = chartHeight - barAreaHeight * heightFraction(plateaus[dwell].bpm, low, span)
            let labelY = max(Self.labelStripHeight / 2, barTop - Self.labelStripHeight / 2 - 2)
            Text(unit.signpost(plateaus[dwell].bpm))
                .font(.futura(.caption2, weight: .semibold))
                .foregroundStyle(tint)
                .fixedSize()
                .position(x: Self.centerX(of: dwell..<(dwell + 1), widths: widths, spacing: spacing),
                          y: labelY)
        }
    }

    /// The mid-x of a **contiguous group** of bars (`range`) — the leading offset to the group plus
    /// half the group's own width. Used to centre each phase caption (and the single-bar BPM signpost)
    /// under the bars it names, so every label lines up with its step whatever the bar widths.
    private static func centerX(of range: Range<Int>, widths: [CGFloat], spacing: CGFloat) -> CGFloat {
        let leading = (0..<range.lowerBound).reduce(CGFloat(0)) { $0 + widths[$1] + spacing }
        return leading + groupWidth(of: range, widths: widths, spacing: spacing) / 2
    }
}

/// What a run screen measures to size its step chart on an iPad (ADR 0382 D4), through `RunScreenLayout`: its
/// own size, the height it shows between its navigation bar (or the routine's strip) and its transport, and its
/// content's height with the bars that content was laid out with. On a phone it comes to the phone's 96 pt.
struct RunStairsMeasure: Equatable {
    var screen: CGSize = .zero
    var shown: CGFloat = 0
    private var content: CGFloat = 0
    private var contentBars: CGFloat = 0

    /// The bars' height, the phone's until the content has been measured with the chart in it.
    var bars: CGFloat {
        let room = content > 0 ? RunScreenLayout.stairsRoom(shown: shown, content: content, bars: contentBars) : 0
        return RunScreenLayout(screen: screen).stairsHeight(screen: screen, room: room)
    }

    /// The content measured `height` tall, with the chart in it at the bars it has now: those it was laid out with.
    mutating func laidOut(content height: CGFloat) {
        let laidOutBars = bars
        content = height
        contentBars = laidOutBars
    }
}

#Preview("Routine stairs") {
    RoutineStairs(plateaus: CommandRamp(working: 70, command: 96, target: 110, warmupSteps: 2,
                                        intervalCount: 4, unit: .bars, dwellIntervals: 4,
                                        includeBackoff: true).plateaus,
                  command: 96, tint: PocketColor.practice)
        .padding()
        .background(PocketColor.background)
}
