import SwiftUI

// The loops panel at the bottom of the practice screen (brief §4.1 item 10), with its
// empty state and its multi-select mode (ADR 0125). The markers panel — same grammar,
// fewer bulk actions — lives in `WaveformPanels+Markers.swift`.

/// The multi-select seam a reference panel needs (ADR 0125): the state to render plus the
/// intents to raise, bundled so each panel doesn't grow half a dozen more parameters. The
/// closures default to no-ops so previews and any non-selecting host can ignore it
/// entirely — the same "closures in the environment, not the object" discipline the row
/// actions modifier uses, kept explicit here because there are only two call sites.
struct PanelSelectionSeam {
    var selection = PanelSelection()
    var begin: () -> Void = {}
    var toggle: (UUID) -> Void = { _ in }
    var toggleAll: () -> Void = {}
    var end: () -> Void = {}
    var delete: () -> Void = {}

    var isActive: Bool { selection.isActive }
}

// MARK: - 10. Loops panel

struct LoopsPanel: View {
    let loops: [Loop]
    @Binding var expanded: Bool
    let activeLoopID: UUID?
    let isPlaying: Bool
    /// How many snags sit inside each loop's span (ADR 0206 D1), keyed by `uid`. A loop with none is
    /// **absent from the dictionary**, not zero — the row draws nothing for it.
    var snagCounts: [UUID: Int] = [:]
    /// Tap the row — activate (and play / toggle) this loop.
    let onActivate: (Loop) -> Void
    /// Swipe-Edit or hold the row — open the edit sheet (ADR 0028). Replaces the pencil.
    let onEdit: (Loop) -> Void
    /// Swipe-Delete — remove the loop without opening the sheet first.
    let onDelete: (Loop) -> Void
    /// The fine-adjust control — lift this loop into the A/B span for a direct range edit
    /// on the waveform (ADR 0067). Replaces the old journal book, which moved into the loop
    /// edit sheet; the journal is authored from Practice (ADR 0058).
    let onAdjustRange: (Loop) -> Void
    /// The "A" control — open this loop's automator (speed ramp) sheet.
    let onAutomator: (Loop) -> Void
    /// Multi-select (ADR 0125). The bar itself is pinned above the scroll view by
    /// `PracticeReference`; the panel only needs the state and the row intents.
    var selection = PanelSelectionSeam()
    /// The row the first session's backing-track hint rings (ADR 0220 D4), if any.
    var hintedLoopID: UUID?
    /// Landscape drawer (ADR 0042): tighten each row (no range, closer icons).
    var compact: Bool = false

    var body: some View {
        CollapsiblePanel(title: "Loops",
                         summary: loops.isEmpty ? "None"
                            : "\(loops.count) loop\(loops.count == 1 ? "" : "s")",
                         expanded: $expanded,
                         onBeginSelection: loops.isEmpty ? nil : selection.begin,
                         isSelecting: selection.isActive,
                         hintsSelection: loops.count > 1) {
            if loops.isEmpty {
                EmptyPanelMessage(
                    systemImage: "repeat",
                    title: "No loops yet",
                    message: "Tap Loop to set the start, play on, tap again to set the end "
                        + "— it loops that section. Save it to keep, or hold-drag the waveform.")
            } else {
                VStack(spacing: 8) {
                    ForEach(loops) { loop in
                        LoopRow(loop: loop,
                                color: LoopColor.color(for: loop, among: loops),
                                isActive: loop.uid == activeLoopID,
                                isPlaying: isPlaying,
                                isSelecting: selection.isActive,
                                isSelected: selection.selection.contains(loop.uid),
                                snagCount: snagCounts[loop.uid] ?? 0,
                                isHinted: loop.uid == hintedLoopID,
                                onActivate: { onActivate(loop) },
                                onToggleSelection: { selection.toggle(loop.uid) },
                                onAdjustRange: { onAdjustRange(loop) },
                                onAutomator: { onAutomator(loop) },
                                onEdit: { onEdit(loop) },
                                onDelete: { onDelete(loop) },
                                compact: compact)
                    }
                }
            }
        }
    }
}

private struct LoopRow: View {
    let loop: Loop
    /// The loop's identity colour (ADR 0023) — now carried by the row itself, so a song's
    /// loops read as the same set of hues in the list as on the waveform and minimap.
    let color: Color
    let isActive: Bool
    let isPlaying: Bool
    let isSelecting: Bool
    let isSelected: Bool
    /// Marks inside this loop's span (ADR 0206 D1); `0` draws nothing.
    let snagCount: Int
    /// Ringed by the backing-track hint (ADR 0220 D4): this is the row to hold.
    var isHinted = false
    let onActivate: () -> Void
    let onToggleSelection: () -> Void
    let onAdjustRange: () -> Void
    let onAutomator: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void
    /// Landscape drawer: drops the row's time range and tightens the adjust/automator
    /// pair so the panel fits a narrower drawer with room to spare (ADR 0042).
    var compact: Bool = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // At the accessibility sizes the pair goes under the name, which beside them was *Ver…* (ADR 0438).
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .trailing, spacing: 4))
                                                  : AnyLayout(HStackLayout(spacing: 10))
        layout {
            // Tap the play area to activate (and play / toggle) the loop; press and
            // hold it (with a haptic) to open the edit sheet — rename, range, delete
            // all live there now (ADR 0028). No pencil, no swipe: the hold is the one
            // way in, which keeps the row's gestures clear of the scroll view. It's a
            // bare tap target rather than a Button so tap + long-press compose cleanly.
            // While selecting, both gestures are re-pointed at the selection (ADR 0125).
            HStack(spacing: 10) {
                // Active accent (green) down the leading edge. It stays green now that the
                // glyph carries the identity colour: two coloured elements and nothing would
                // be left saying *which loop is playing*.
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(isActive ? PocketColor.active : Color.clear)
                    .frame(width: 3, height: 38)
                glyph
                VStack(alignment: .leading, spacing: 2) {
                    Text(loop.name)
                        .font(.futura(.subheadline))
                        .foregroundStyle(PocketColor.textPrimary)
                        .lineLimit(1)
                    // Speed/repeats live in the automator (ADR 0013); the range plus the
                    // command tempo make the row glanceable — shown only when set, so an
                    // untouched loop reads as just a range (ADR 0039, ADR 0359 D1).
                    LoopRowProgress(loop: loop, snagCount: snagCount, compact: compact)
                }
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: isSelecting ? onToggleSelection : onActivate)
            .onLongPressGesture(minimumDuration: 0.4) {
                // While selecting, the toggle brings its own lighter haptic — a hold and a
                // tap must not feel like two different weights of the same action.
                if isSelecting {
                    onToggleSelection()
                } else {
                    haptic(.medium)     // confirm the hold landed before the sheet appears
                    AppSettings.retireGestureHint(.loopRow)
                    onEdit()
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityAddTraits(isSelecting && isSelected ? .isSelected : [])
            // VoiceOver can't long-press, so surface the same actions explicitly.
            .accessibilityActions {
                if !isSelecting {
                    Button("Edit") { AppSettings.retireGestureHint(.loopRow); onEdit() }
                    Button("Adjust range", action: onAdjustRange)
                    Button("Delete", action: onDelete)
                }
            }
            // Round the part that takes the hold, not the adjust pair beside it.
            .overlay {
                if isHinted && !isSelecting {
                    HintRing(color: color, shape: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .padding(-4)
                }
            }
            // The hold tip (ADR 0244) rings the same part, for the same reason.
            .gestureHintTarget(.loopRow, when: !isSelecting, scrolls: true)

            // Adjust + automator read as a pair; in the narrow landscape drawer they sit
            // closer together (their 44pt targets keep a usable gap) to reclaim width.
            // Both hide while selecting so a mis-tap can't open a sheet over the selection.
            if !isSelecting {
                HStack(spacing: compact ? -6 : 10) {
                    AdjustRangeButton(action: onAdjustRange)
                        .accessibilityLabel("Adjust range for \(loop.name)")
                    AutomatorButton(isOn: loop.automatorEnabled, action: onAutomator)
                        .accessibilityLabel(loop.automatorEnabled
                                            ? "Automator on for \(loop.name)" : "Set up automator for \(loop.name)")
                }
            }
        }
    }

    /// The row's leading glyph. Browsing, it's the transport control in the loop's identity
    /// colour — **muted unless this is the armed loop**, so hue reads as identity and
    /// saturation reads as state. Selecting, it becomes the selection circle in that same
    /// hue, filling when chosen (ADR 0125).
    private var glyph: some View {
        Image(systemName: glyphName)
            .font(.futura(.title2))
            .foregroundStyle(color.opacity(isSelecting ? (isSelected ? 1 : 0.55)
                                                       : (isActive ? 1 : 0.55)))
    }

    private var glyphName: String {
        if isSelecting { return isSelected ? "checkmark.circle.fill" : "circle" }
        return isActive && isPlaying ? "pause.circle.fill" : "play.circle.fill"
    }

    private var accessibilityLabel: String {
        if isSelecting { return isSelected ? "\(loop.name), selected" : loop.name }
        return isActive && isPlaying ? "Pause \(loop.name)" : "Play \(loop.name)"
    }
}

/// The loop row's second line (ADR 0039): the time range, plus a command-tempo badge **only when
/// it is set**. Absence is the unmeasured signal — an untouched loop shows just its range, so
/// nothing fake renders. Command is the loop's one measure (ADR 0359 D1), so it reads as a small
/// pill badge; the rating dots that sat beside it are gone.
private struct LoopRowProgress: View {
    let loop: Loop
    /// Marks inside this loop's span (ADR 0206 D1). Shown only when there are some — the row's own
    /// rule for command tempo, and the reason an untouched loop reads as just a range.
    var snagCount: Int = 0
    /// Landscape drawer: drop the time range (it's on the waveform) to keep the narrow
    /// row uncluttered — just the command-tempo badge remains (ADR 0042).
    var compact: Bool = false

    @Environment(\.dynamicTypeSize) private var typeSize

    /// The dots go with the line: at the accessibility sizes each of these has one of its own.
    private var isOneLine: Bool { !typeSize.isAccessibilitySize }

    var body: some View {
        let layout = isOneLine ? AnyLayout(HStackLayout(spacing: 6))
                               : AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
        layout {
            if !compact {
                Text("\(timecode(loop.startSeconds))–\(timecode(loop.endSeconds))")
                    .font(.pocketMono(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            if let percent = LoopProgressFormat.percent(loop.commandTempo) {
                if !compact, isOneLine { Text("·").foregroundStyle(PocketColor.textSecondary) }
                Text("\(percent)%")
                    .font(.pocketMono(.caption2).weight(.semibold))
                    .foregroundStyle(PocketColor.textPrimary)
                    .lineLimit(1)
                    .fixedSize()   // keep the badge on one line; the range truncates first
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(PocketColor.surfaceStandard))
                    .accessibilityLabel("Command tempo \(percent) percent")
            }
            // Where the marks are, never how many mistakes were made (ADR 0200). It is the same
            // count the Snags panel shows and the same set that draws bright on the canvas, because
            // all three read position rather than the loop a mark was tapped under (ADR 0203 D1).
            // Kept in the compact drawer too: it is two glyphs wide and it is the row's only reason
            // to say "start here."
            if snagCount > 0 {
                if !compact, isOneLine { Text("·").foregroundStyle(PocketColor.textSecondary) }
                HStack(spacing: 3) {
                    SnagCatch()
                        .stroke(PocketColor.oracle,
                                style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
                        .frame(width: 11, height: 11)
                    Text("\(snagCount)")
                        .font(.pocketMono(.caption2).weight(.semibold))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                .fixedSize()
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(snagCount) snag\(snagCount == 1 ? "" : "s")")
            }
        }
    }
}

/// The fine-adjust control on a loop row, left of the "A" (ADR 0067) — lifts the loop into
/// the A/B span so its bounds can be dragged on the waveform, the same handle mechanics as
/// the edit sheet's "Adjust range." It has **no on/off state** (unlike the automator, which is
/// genuinely armed): it's just a door, so it always reads the same neutral way. Same 44pt
/// target / compact badge as the automator button so the two read as a pair.
private struct AdjustRangeButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "slider.horizontal.below.rectangle")
                .font(.futura(.subheadline, weight: .semibold))
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its circle doesn't grow
                .foregroundStyle(PocketColor.textSecondary)
                .frame(width: 30, height: 30)
                .background(Circle().fill(PocketColor.surfaceStandard))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The "A" speed-ramp control on a loop row — tinted in the theme's Practice colour when the loop's
/// automator is armed, as the automator sheet is. A 44pt touch target around a compact badge.
private struct AutomatorButton: View {
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("A")
                .font(.futura(.subheadline, weight: .bold))
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // as the slider's beside it
                .foregroundStyle(isOn ? PocketColor.practice : PocketColor.textSecondary)
                .frame(width: 30, height: 30)
                .background(Circle().fill(isOn ? PocketColor.practice.opacity(0.18) : PocketColor.surfaceStandard))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
