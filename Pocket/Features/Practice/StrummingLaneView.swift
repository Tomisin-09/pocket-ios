import SwiftUI

/// The **presentational strum lane** (ADR 0065): a row of down/up/rest slots grouped by beat, with
/// an optional `activeIndex` lit. Holds no timing logic — the caller decides which slot is active
/// (the live `StrummingLaneView` computes it from the clock; the run-setup preview passes `nil` for
/// a static "here's the pattern" read on entry). Reused so the on-entry preview and the running
/// lane are pixel-identical.
///
/// **T10** — every colour resolves through a semantic `PocketColor` role: the active stroke in the
/// content `tint`, other strokes/rests via the ink roles, beat separators via the subtle surface
/// role — so the lane reskins under light/dark and any future theme.
struct StrumLane: View {
    let pattern: StrumPattern
    /// The slot lit now, or `nil` for a static (nothing-lit) read.
    var activeIndex: Int?
    var tint: Color = PocketColor.practice
    /// Over the phone's size: a lane across a run's card on an iPad is drawn as tall for its width as a phone's
    /// (`RunShapeSize.laneScale`, ADR 0382 D4).
    var scale: CGFloat = 1

    /// The lane keeps to the width it's given, whatever the text size and however many strokes (ADR 0414 D5): one
    /// wider than the screen pushed the whole run off both its sides. So past a bar of sixteenths the arrows and the
    /// gaps draw in, and with the largest text they stop growing while there's still room between them.
    private var crowding: CGFloat { min(1, 16 / CGFloat(max(1, pattern.slotCount))) }
    private var largestType: DynamicTypeSize { pattern.slotCount > 8 ? .xxxLarge : .accessibility2 }

    var body: some View {
        HStack(spacing: 5 * crowding) {
            ForEach(Array(pattern.slots.enumerated()), id: \.offset) { index, slot in
                if index > 0, index % pattern.slotsPerBeat == 0 { beatSeparator }
                slotCell(slot, isActive: index == activeIndex)
            }
        }
        .dynamicTypeSize(...largestType)
        .frame(maxWidth: .infinity)
        .frame(height: RunShapeSize.phoneLane * scale)
    }

    /// A slot's glyph, with a reserved row above it for the literal `>` accent mark (opacity-toggled,
    /// not conditionally inserted, so every cell reserves the same height and the row never reflows).
    /// Weight/scale alone read as too subtle on-device to notice an accented stroke at a glance, so
    /// the mark now carries the signal explicitly; weight/scale stay as secondary reinforcement.
    @ViewBuilder
    private func slotCell(_ slot: StrumSlot, isActive: Bool) -> some View {
        VStack(spacing: 0) {
            Text(">")
                .font(.futura(.caption2, weight: .heavy, scaledBy: scale * crowding))
                .opacity(slot.accented ? 1 : 0)
            if slot.isStroke {
                Image(systemName: slot.symbolName)
                    .font(.futura(.title3, weight: slot.accented ? .heavy : .semibold, scaledBy: scale * crowding))
            } else {
                // A rest: a small dot the hand passes through without sounding.
                Image(systemName: slot.symbolName)
                    .font(.system(size: 6 * scale * crowding))
            }
        }
        .foregroundStyle(color(for: slot, isActive: isActive))
        .scaleEffect((isActive ? 1.35 : 1.0) * (slot.accented ? 1.15 : 1.0))
        // Narrower than its arrow if it has to be: the gaps beside it are room too.
        .frame(minWidth: 0, maxWidth: .infinity)
        .animation(.easeOut(duration: 0.07), value: isActive)
    }

    /// Slot colour by role (T10): the active stroke in the content `tint`, other strokes the
    /// primary ink dimmed, rests the secondary ink — nothing literal.
    private func color(for slot: StrumSlot, isActive: Bool) -> Color {
        if slot.isStroke {
            return isActive ? tint : PocketColor.textPrimary.opacity(0.4)
        }
        return isActive ? tint.opacity(0.7) : PocketColor.textSecondary.opacity(0.35)
    }

    /// A hairline between beats so the eye groups slots into beats — the subtle surface role.
    private var beatSeparator: some View {
        RoundedRectangle(cornerRadius: 1)
            .fill(PocketColor.surfaceBorder)
            .frame(width: 1, height: 20 * scale)
    }
}

/// The **live** strum lane over the shared metronome clock (ADR 0065 T3/T5): a thin skin over
/// `StrumLane` that asks where the run has got to (`RunWalk`), and the pure `StrumPattern` which slot is
/// active there. A `TimelineView(.animation)` walks it within each beat, which the engine only publishes
/// whole. While paused nothing lights.
///
/// **Shown throughout the count-in (static), the pattern beginning where the count-in ends**, on the first
/// musical downbeat, and again on the first after a pause. So the lane sits static (fully plotted) during
/// the count instead of disappearing and popping back.
struct StrummingLaneView: View {
    let engine: StandaloneMetronomeEngine
    let pattern: StrumPattern
    var tint: Color = PocketColor.practice

    @State private var walk = RunWalk()
    /// The walking-highlight preference — **on by default** (ADR 0157), and forced off under the
    /// system Reduce Motion setting. Off shows a static, fully-plotted lane.
    @AppStorage(AppSettings.Key.exerciseAnimates) private var animates = AppSettings.exerciseAnimatesDefault
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.runShapeSize) private var size

    var body: some View {
        let scale = size.laneScale(withChords: false)
        Group {
            if animates && !reduceMotion {
                TimelineView(.animation) { context in
                    StrumLane(pattern: pattern, activeIndex: activeSlot(at: context.date), tint: tint, scale: scale)
                }
            } else {
                StrumLane(pattern: pattern, activeIndex: nil, tint: tint, scale: scale)
            }
        }
        .onChange(of: engine.currentBeat, initial: true) { _, beat in walk.hear(beat) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Strumming pattern: \(accessibilitySummary)")
    }

    /// The pattern's slot sounding at `now`, where the run has got to.
    private func activeSlot(at now: Date) -> Int? {
        walk.position(at: now, in: engine).flatMap(pattern.activeSlotIndex(atBeat:))
    }

    private var accessibilitySummary: String {
        pattern.slots.map(\.label).joined(separator: ", ")
    }
}

#Preview("Strumming lane") {
    VStack(spacing: 24) {
        StrumLane(pattern: .folk, activeIndex: 2)
        StrummingLaneView(engine: StandaloneMetronomeEngine(), pattern: .folk)
    }
    .padding()
    .background(PocketColor.background)
    .preferredColorScheme(.dark)
}
