import SwiftUI

/// The **session context** a routine player injects into a per-unit run screen (`ExerciseRunView` /
/// `LoopRunView`) so those screens keep *all* their training aids — fretboard/strum/chord preview,
/// Practice Settings, the ramp staircase, journal — and gain only the routine-specific
/// chrome: a session **progress strip** (with Start / Finish markers), a **Skip** control, an
/// **exit**, an optional **auto-start**, and the natural-completion hook the player advances on.
/// `nil` in standalone use, so a normal run screen is completely unaffected (ADR 0071).
///
/// The closures target the stable `RoutineSessionPlayer`, so it's safe for a run view to wire
/// `onFinished` to its engine once and hold it for the block's lifetime.
struct RoutineRunContext {
    /// 0-based position of this block, and the session's total — drive the progress strip.
    let stageIndex: Int
    let stageCount: Int
    /// Whether this block should begin on its own when it appears (Settings-gated; always false for
    /// the first block, which waits for a deliberate Start).
    let autoStart: Bool
    /// Whether there's a previous block to step back to (disables the ‹ control at the first block).
    let canGoBack: Bool
    /// The `uid` of the routine being played — copied into each logged unit-run so the practice log
    /// can attribute minutes to the routine they happened inside (ADR 0117). A loose id, never a
    /// relationship: deleting the routine must not erase the practice done in it. Defaulted so
    /// existing call sites are unchanged.
    var routineUID: UUID?
    /// "Rep 2 of 3" while a multi-rep block is in play, else empty (ADR 0076) — shown on the progress strip.
    var repLabel: String = ""
    /// Minutes this block was allotted by a **generated** session (ADR 0129), or `nil` for a
    /// hand-authored routine. The run screen fits its ramp to this rather than playing whatever length
    /// the exercise's own recipe implies, which is what makes a "5-minute block" actually take five
    /// minutes. Deliberately a *run-time* input, never written back: the stored recipe stays the
    /// player's (sub-decision 3), and `persist()` writes the edit state, not the fitted ramp.
    /// Defaulted so every other call site is unchanged.
    var plannedMinutes: Int?
    /// Whether this block was marked to capture a **take** while it runs (ADR 0179).
    ///
    /// A run screen reads this to arm its recorder on appearance; it never turns into a control. The
    /// decision was taken when the routine was authored, so the running block gains a status readout
    /// and nothing to tap — which is how this keeps ADR 0077's "a routine block stays focused" while
    /// still letting a player hear back the one block worth hearing. Defaulted so every existing call
    /// site is unchanged.
    var recordsTake = false
    /// The routine player in two panes, on an iPad on its side (ADR 0382 D4), or `nil` in one column. Its list of
    /// the routine's blocks stands beside this screen, so the progress strip has nothing left to say.
    var panes: RunPanes?
    /// What the list shows under its blocks for this one: its settings while it's stopped, its chart while it's
    /// paused. `nil` where there is no list.
    var aside: RoutineBlockAside?
    /// Which run of which block this is, so the list only shows what the block on stage says.
    var runID = ""
    /// Step back to the previous block (user-initiated).
    let onBack: () -> Void
    /// Jump to the next block now (user-initiated).
    let onSkip: () -> Void
    /// This block finished on its own (the ramp's last plateau) — advance automatically.
    let onFinished: () -> Void
    /// Leave the whole player. The routine player asks **Leave this routine?** first (ADR 0272), so a run
    /// screen calls this and never dismisses anything itself.
    let onExit: () -> Void

    /// What a block's own completion button says: **Finish** on the session's last block, where it
    /// ends the routine, and **Done** everywhere else, where it moves on.
    var finishTitle: String {
        stageIndex >= stageCount - 1 ? "Finish" : "Done"
    }
}

extension View {
    /// Adds the routine session chrome to a run screen — a leading **Close** and, below the nav bar,
    /// the **progress strip** — when a `RoutineRunContext` is present, and nothing at all when
    /// standalone. Keeps the screen's own title (the block name) and its trailing tools intact.
    func routineSessionChrome(_ context: RoutineRunContext?) -> some View {
        toolbar {
            if let context {
                ToolbarItem(placement: .topBarLeading) {
                    Button { context.onExit() } label: {
                        Image(systemName: "xmark")
                    }
                    .tint(PocketColor.textSecondary)
                    .accessibilityLabel("Close player")
                }
            }
        }
        .safeAreaInset(edge: .top) {
            // In two panes the list of the routine's blocks says all the strip does (ADR 0382 D4).
            if let context, context.panes == nil {
                RoutineProgressStrip(index: context.stageIndex, count: context.stageCount,
                                     canGoBack: context.canGoBack, repLabel: context.repLabel,
                                     onBack: context.onBack, onNext: context.onSkip)
            }
        }
    }
}

/// A slim per-block **progress strip + session navigator** for the routine player — one segment per
/// block (past filled, current bright, upcoming faint) with **Start** / **Finish** endcaps, flanked
/// by ‹ **previous** and **next** › chevrons. It replaces the cramped "N of M" beside the close
/// button and is the one place session navigation lives, leaving each block's transport for the drill
/// itself (ADR 0071).
struct RoutineProgressStrip: View {
    let index: Int
    let count: Int
    let canGoBack: Bool
    /// "Rep 2 of 3" for a multi-rep block (ADR 0076); empty for a single-run block (no rep line shown).
    var repLabel: String = ""
    let onBack: () -> Void
    let onNext: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            navButton(symbol: "chevron.left", label: "Previous block",
                      enabled: canGoBack, action: onBack)
            VStack(spacing: 4) {
                HStack(spacing: 4) {
                    ForEach(0..<max(count, 1), id: \.self) { position in
                        Capsule().fill(color(for: position)).frame(height: 4)
                    }
                }
                HStack {
                    Text("Start")
                    Spacer()
                    // The rep counter rides the centre while a multi-rep block runs, so "Rep 2 of 3"
                    // reads without stealing a row from the compact strip.
                    if !repLabel.isEmpty {
                        Text(repLabel)
                            .font(.futura(.caption2, weight: .semibold))
                            .foregroundStyle(PocketColor.practice)
                    }
                    Spacer()
                    Text("Finish")
                }
                .font(.futura(.caption2))
                .foregroundStyle(PocketColor.textSecondary)
            }
            navButton(symbol: "chevron.right", label: "Skip to next block",
                      enabled: true, action: onNext)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 8)
        .background(PocketColor.background.opacity(0.95))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Block \(min(index + 1, count)) of \(count)")
    }

    private func navButton(symbol: String, label: String,
                           enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.futura(.body, weight: .semibold))
                .foregroundStyle(enabled ? PocketColor.practice
                                         : PocketColor.textSecondary.opacity(0.35))
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its column doesn't grow
                .frame(width: 36, height: 36)
                .roomToTouch()
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .symbolButton(label, symbol)
    }

    /// Past blocks read as a dim wash, the current one bright, the rest barely there.
    private func color(for position: Int) -> Color {
        if position < index { return PocketColor.practice.opacity(0.45) }
        if position == index { return PocketColor.practice }
        return PocketColor.textSecondary.opacity(0.2)
    }
}

/// A brief **count-in** overlay shown before a routine block starts (ADR 0071) — a `3 · 2 · 1`
/// visual with a haptic tick per count, so an auto-started block never begins mid-stride and even a
/// tapped Start gets a moment to settle. Uniform for exercises and loops (no audio of its own; a
/// drill's own musical count-in, if enabled, still follows). Calls `onComplete` on reaching zero.
struct RoutineCountInOverlay: View {
    var onComplete: () -> Void
    @State private var value = 3

    var body: some View {
        ZStack {
            PocketColor.background.opacity(0.92).ignoresSafeArea()
            VStack(spacing: 8) {
                Text("\(value)")
                    .font(.pocketMono(.largeTitle))
                    .foregroundStyle(PocketColor.practice)
                    .contentTransition(.numericText())
                Text("Get ready")
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        }
        .task { await countDown() }
    }

    /// A block left while it counts in starts nothing. Leaving cancels this, and a cancelled sleep returns at once,
    /// so the rest of the count would run out there and then and start a run with no screen to stop it from.
    private func countDown() async {
        for count in stride(from: 3, through: 1, by: -1) {
            withAnimation { value = count }
            haptic(.medium)
            do { try await Task.sleep(for: .seconds(0.8)) } catch { return }
        }
        onComplete()
    }
}
