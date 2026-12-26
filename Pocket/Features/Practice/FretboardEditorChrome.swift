import SwiftUI

// Shared UI chrome for the fretboard-family editors (scale, arpeggio, picking-run, custom-drill).
// These four editors grew as siblings and hand-repeated the same header row, field labels, steppers,
// subdivision table and root-note picker; this file is the one home for those pieces so a fifth
// editor is cheap and a tweak lands everywhere at once. Nothing here holds timing logic — it's pure
// presentation over bindings the editors already own.

// MARK: - Hear lifecycle

extension View {
    /// Silence the shared `ToneEngine` when the view leaves the screen, so a Hear preview never keeps
    /// ringing after its chord sheet is dismissed. Replaces a hand-repeated
    /// `.onDisappear { ToneEngine.shared.stop() }` across every Hear surface (ADR 0097). Only a bass chord
    /// still sounds through it: the guitar's Hear plays the recordings and closes itself
    /// (`closesWhenUnseen`, ADR 0381).
    func hearStopsOnDisappear() -> some View {
        onDisappear { ToneEngine.shared.stop() }
    }
}

// MARK: - Subdivisions (shared table + label)

/// The note-density options the generative/fretboard editors offer, mapped to notes-per-beat. Distinct
/// from `Subdivision` (the metronome's sub-beat click model, whose `perBeat == 1` reads "None"); here
/// `perBeat == 1` reads "Quarters", because a run's density is a musical, not a click-count, choice —
/// which is exactly what `NoteRate` models, so the **labels come from there** and the editors' Rhythm
/// dropdown, the library rows and the detail sheet can't drift into three vocabularies.
enum FretboardSubdivisions {
    /// The four authored options, in increasing density — what the Rhythm dropdown lists.
    static let options: [(perBeat: Int, label: String)] =
        [NoteRate.quarters, .eighths, .triplets, .sixteenths].map { ($0.perBeat, $0.label) }

    /// The label for a notes-per-beat value. A value outside the table (only reachable from a decoded
    /// blob) describes itself — "6 per beat" — rather than being mislabelled as one of the four.
    static func label(forPerBeat perBeat: Int) -> String {
        NoteRate(perBeat: perBeat).label
    }
}

// MARK: - Display options bar (Hear · Watch · Display)

/// The header row every fretboard-family editor carries: **Hear** (the run on the recorded guitar, the board
/// walking with it, ADR 0381), **Watch** (a one-shot walk-through when the board isn't already animating) and
/// a **Display** menu for the note-caption mode and the arrows between notes. Owns both preferences through
/// `@AppStorage` so the menu stays correct; each editor reads the same keys for its own preview, and SwiftUI
/// keeps them in step.
struct FretboardDisplayOptionsBar: View {
    /// The one-shot token Hear and Watch set to restart the walk from note 0.
    @Binding var playToken: Date?
    var tint: Color = PocketColor.practice
    /// Whether this surface's drill names a tonal centre. `false` hides the **Interval** caption mode,
    /// which needs `FretboardDrill.rootPitchClass` and silently draws nothing without one — conditioned
    /// here, once, so a future rootless editor is covered without touching it (device feedback 2026-07-28).
    var hasRoot: Bool = true
    /// The drill Hear plays: the one the board under the bar walks. `nil`, or a drill on the bass neck, leaves
    /// Hear out (`FretboardHearButton.offers`).
    var heard: FretboardDrill?
    /// Hear's player, held here rather than in the button: the row measures both its layouts, so a player in
    /// the button would be one in each.
    @State private var hear = HearPlayer()

    @AppStorage("fretboardLabelMode") private var storedLabelMode = FretLabelMode.none.rawValue
    private var labelMode: FretLabelMode {
        (FretLabelMode(rawValue: storedLabelMode) ?? .none).resolved(hasRoot: hasRoot)
    }
    /// The arrow on each jump between notes (`MoveArrow`). Global, like the captions, so the editors' boards
    /// and the run screen's read the same.
    @AppStorage(AppSettings.Key.fretboardShowsMoves) private var showsMoves = AppSettings.fretboardShowsMovesDefault

    /// Reads the *resolved* mode so the picker never selects a hidden row (an inherited `.interval` on a
    /// rootless board shows as Off), but writes the raw choice straight to the global preference.
    private var labelModeBinding: Binding<String> {
        Binding(get: { labelMode.rawValue }, set: { storedLabelMode = $0 })
    }

    var body: some View {
        // Hear and Watch share the line with Display while they fit, and stack when they don't: side by side
        // at the accessibility text sizes, "Display" broke as "Displa/y" (`LabeledControlRow`, measured).
        LabeledControlRow(spacing: 16, stacksWhenTight: true) {
            HStack(spacing: 16) {
                if let heard, FretboardHearButton.offers(heard) {
                    FretboardHearButton(player: hear, drill: heard, tint: tint)
                }
                FretboardPlayOnceButton(playToken: $playToken, tint: tint)
            }
        } control: {
            displayMenu
        }
        .hearsAlong(hear, drill: heard, playToken: $playToken)
    }

    private var displayMenu: some View {
        Menu {
            Picker("Labels", selection: labelModeBinding) {
                ForEach(FretLabelMode.available(hasRoot: hasRoot)) { mode in
                    Text(mode.pickerLabel).tag(mode.rawValue)
                }
            }
            Divider()
            Toggle("Arrows between notes", isOn: $showsMoves)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "slider.horizontal.3")
                Text("Display")
            }
            .font(.futura(.caption, weight: .semibold))
            .foregroundStyle(tint)
        }
        .accessibilityLabel("Display options: labels \(labelMode.pickerLabel), "
                            + "arrows \(showsMoves ? "on" : "off")")
    }
}

// MARK: - Field label

/// A form field's leading label — the semibold Futura subheadline every editor row uses.
struct EditorFieldLabel: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text).font(.futura(.subheadline, weight: .semibold))
            .foregroundStyle(PocketColor.textPrimary)
    }
}

// MARK: - A form row: label + trailing control

/// A form row: a field label on the left, a trailing control (usually a menu picker) on the right.
/// Generic over the trailing view, so callers pass the picker directly without `AnyView` erasure.
/// At the accessibility text sizes the control goes under the label (`LabeledControlRow`).
struct LabeledMenuRow<Trailing: View>: View {
    let label: String
    /// An ⓘ beside the label, for a word the label alone doesn't explain (*Repeats*). `nil` for none.
    var info: String?
    @ViewBuilder let trailing: Trailing

    var body: some View {
        LabeledControlRow {
            HStack(spacing: 2) {
                EditorFieldLabel(label)
                if let info {
                    // Beside the label, never in the menu's own; its 32-pt target doesn't grow the row.
                    InfoPopoverButton(subject: label, info: info)
                        .padding(.vertical, -8)
                }
            }
        } control: {
            trailing
        }
    }
}

// MARK: - Stepper

/// A ‹ › stepper row shared by the run editors. `.expanding` centres a long value between the controls
/// (the scale/arpeggio root-anchor label, "Root on low E · Fret 5", ADR 0091); `.compact` keeps a
/// short value snug against them (the picking-run's base fret / shift counts). Both fire a light haptic
/// on each step.
///
/// Both widths set the value in **Futura** (ADR 0293), at the menus' size (ADR 0414 D4). `.compact` was
/// monospace, which the design brief keeps for times and BPM: on a fret count it made a word like "Off" read
/// as "0ff", in a third face beside the Futura labels and the menus.
///
/// The arrows are **chevrons**, not ∓: minus/plus read as "remove/add a thing" rather than "move
/// through a list of positions", which is what these actually do (device feedback 2026-07-28). Note the
/// stepper is shared by all four fretboard editors, so this lands on every one of them — deliberately,
/// since the same misreading applies to the base-fret and shift counts.
struct EditorStepper: View {
    enum Width { case expanding, compact }

    let value: String
    var width: Width = .compact
    let canGoDown: Bool
    let canGoUp: Bool
    var tint: Color = PocketColor.practice
    let stepDown: () -> Void
    let stepUp: () -> Void

    /// Tap target for the bare chevrons — the glyph itself is far smaller than the old filled circles,
    /// so the hit area is set explicitly rather than left to the glyph's bounds.
    private static let arrowHitSize: CGFloat = 30

    var body: some View {
        HStack(spacing: 14) {
            arrow("chevron.left", enabled: canGoDown, action: stepDown)
            if width == .expanding { Spacer(minLength: 12) }
            valueText
            if width == .expanding { Spacer(minLength: 12) }
            arrow("chevron.right", enabled: canGoUp, action: stepUp)
        }
        .font(.title3)
        .tint(tint)
    }

    private func arrow(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button { action(); haptic(.light) } label: {
            Image(systemName: symbol)
                .fontWeight(.semibold)
                .frame(width: Self.arrowHitSize, height: Self.arrowHitSize)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .disabled(!enabled)
    }

    @ViewBuilder private var valueText: some View {
        switch width {
        case .expanding:
            // Futura, not the monospace used for numeric readouts: this slot carries prose ("Root on
            // low E · Fret 10"), and mono made it read like code rather than a place on the neck.
            Text(value).font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.textPrimary)
                .multilineTextAlignment(.center)
        case .compact:
            Text(value).font(.futura(.subheadline)).frame(minWidth: 36)
                .foregroundStyle(PocketColor.textPrimary)
        }
    }
}

// MARK: - Root-note picker (scale + arpeggio)

/// The root-note menu shared by the scale and arpeggio editors — pitch classes in menu order from A.
/// Each entry is named by `name`, which the editor supplies so a root reads the way the run it would
/// make reads: the scale/quality already chosen decides the spelling for each candidate root, and only
/// where that key declines (C, F♯/G♭) does the accidental preference show through (ADR 0123). The
/// default keeps a caller that supplies nothing on the sharp reading.
struct RootNotePicker: View {
    @Binding var pitchClass: Int
    var tint: Color = PocketColor.practice
    /// The current root's name, for VoiceOver ("Root note, C♯").
    let accessibilityValue: String
    /// How to name a candidate root pitch class.
    var name: (Int) -> String = { NoteSpelling.default.name(pitchClass: $0) }

    /// Root notes in menu order, starting at A (pitch classes, A = 9 … G♯ = 8).
    private static let noteOrder = [9, 10, 11, 0, 1, 2, 3, 4, 5, 6, 7, 8]

    var body: some View {
        EditorMenu(value: name(pitchClass), tint: tint) {
            Picker("Root", selection: $pitchClass) {
                ForEach(Self.noteOrder, id: \.self) { pitchClass in
                    Text(name(pitchClass)).tag(pitchClass)
                }
            }
        }
        .accessibilityLabel("Root note, \(accessibilityValue)")
    }
}

// MARK: - "Most common" badge (flagship box)

/// A tint capsule flagging the flagship box (ADR 0091) so the common shape reads as the front door
/// without hiding the others. Shared by the scale and arpeggio position rows.
struct MostCommonBadge: View {
    var tint: Color = PocketColor.practice

    var body: some View {
        Text("Most common")
            .font(.futura(.caption, weight: .semibold))
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(tint.opacity(0.16), in: Capsule())
            .foregroundStyle(tint)
            .accessibilityLabel("Most common position")
    }
}

// MARK: - Disclosure (Advanced / Movement)

/// The header row of a disclosure whose contents are **sibling Form rows** (ADR 0293), not the inside of
/// a `DisclosureGroup`: a title, a terse summary of what's inside, and a chevron. Opening it inserts rows
/// into the `Section` instead of growing the row it sits in, so an editor whose preview redraws every
/// frame doesn't re-measure that preview each time. The caller lays the rows out under it behind its own
/// `if isExpanded`. Every run editor's disclosure is one of these: the picking-run editor's **Movement**,
/// and the scale and arpeggio editors' **Advanced** (1.5, item 2d). The `DisclosureGroup` shell they used
/// before is gone.
///
/// Its title is an `EditorFieldLabel`, the same component every other setting row uses, because a
/// hand-rolled title once rendered a shade lighter and read as secondary chrome next to the controls it
/// governs (device feedback 2026-07-28). **"Advanced" means one thing** (triage decision, 2026-07-28):
/// each editor has at most one disclosure by that name.
struct EditorDisclosureHeader: View {
    let title: String
    @Binding var isExpanded: Bool
    /// What's on inside, one item per setting that deviates from its default: spelled out for the first
    /// two, `+N` after (`EditorSummary.line`).
    let summaryParts: [String]
    var tint: Color = PocketColor.practice
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button {
            withAnimation(.snappy(duration: 0.25)) { isExpanded.toggle() }
        } label: {
            HStack(spacing: 10) {
                if typeSize.isAccessibilitySize {
                    // The summary goes under the title at the accessibility text sizes: beside it, the title
                    // broke as "Movemen/t" and the summary shrank to a glyph (2026-12-14).
                    VStack(alignment: .leading, spacing: 2) {
                        EditorFieldLabel(title)
                        if !summaryParts.isEmpty { summary }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    EditorFieldLabel(title)
                        .layoutPriority(1)
                    Spacer(minLength: 8)
                    summary
                        .lineLimit(1)
                }
                Image(systemName: "chevron.right")
                    .font(.futura(.subheadline, weight: .semibold))
                    .foregroundStyle(tint)
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(summaryParts.joined(separator: ", "))
        .accessibilityHint(isExpanded ? "Hides its settings" : "Shows its settings")
    }

    private var summary: some View {
        Text(EditorSummary.line(summaryParts))
            .font(.futura(.subheadline))
            .foregroundStyle(PocketColor.textSecondary)
    }
}

extension View {
    /// A row that only exists because the row above it is on: Coming back under Up and back, Passes
    /// under Shift up. Inset behind a hairline in the tint, so the dependency reads without a word.
    func editorDependentRow(tint: Color) -> some View {
        padding(.leading, 12)
            .overlay(alignment: .leading) {
                Capsule().fill(tint.opacity(0.3)).frame(width: 2)
            }
    }

    /// An editor's control rows sit close together, as they did in one stack before they were rows (ADR
    /// 0293). Each row gets the list's own padding above and below, and on iOS 26 that put about 64pt
    /// between one menu and the next, where the stack had about 50 (measured in a hosted window on
    /// 2026-11-21, after the Scales and Arpeggios editors became rows). With this it's about 52, which is
    /// iOS 26's own minimum row height: a 34pt menu with 5pt either side would be 44, but only the whole
    /// list's `defaultMinListRowHeight` lowers that floor (set on a row, it does nothing), and that would
    /// reshape every row on the form. A two-line row (Position) gets the full 20pt back. Only the top and
    /// bottom change; the sides keep the list's own margins, so the rows still line up with the form.
    ///
    /// The modifier that sets only some edges is iOS-26-SDK-only, so `#if compiler` keeps it out of CI's
    /// Xcode 16 build, as `KeyboardButtonSurface` does. Before iOS 26 the rows keep the list's padding.
    func editorRowInsets() -> some View {
        modifier(EditorRowInsets())
    }
}

private struct EditorRowInsets: ViewModifier {
    /// The padding above and below each control row. The list's 52pt minimum still holds a one-line row.
    static let vertical: CGFloat = 5

    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content.listRowInsets(.vertical, Self.vertical)
        } else {
            content
        }
        #else
        content
        #endif
    }
}

/// The collapsed-disclosure summary line. Spells out the first `limit` items and counts the rest as
/// `+N`, so the row stays one line and legible however many settings deviate — the alternative, letting
/// it truncate mid-word, hid *that* there was more as well as what (2026-07-28). The count is the
/// affordance: it says the row is holding something without pretending to list it.
enum EditorSummary {
    static func line(_ parts: [String], showing limit: Int = 2) -> String {
        guard limit > 0 else { return parts.isEmpty ? "" : "+\(parts.count)" }
        guard parts.count > limit else { return parts.joined(separator: " · ") }
        return parts.prefix(limit).joined(separator: " · ") + " +\(parts.count - limit)"
    }
}
