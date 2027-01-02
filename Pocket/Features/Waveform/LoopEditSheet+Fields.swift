import SwiftData
import SwiftUI

// `LoopEditSheet`'s field-building sections, split into this file to keep each file under the
// 400-line cap (the sheet's core lives in `WaveformEditSheets.swift`): **Practise** and **Progress**
// (ADR 0258). The rows that open a screen are in `+Categories`.
extension LoopEditSheet {

    // MARK: - Journal (ADR 0067 / 0088)

    /// The loop's practice journal — now **authorable** from here (ADR 0088, reversing 0058's
    /// waveform read-only), so a song loop can be journalled without launching a run; moved off the
    /// waveform loop row into settings (ADR 0067). The row reads simply **Journal**, with the count
    /// as the unrated-style absence signal (ADR 0039): "None" until there's something to see. The last
    /// row of Progress since ADR 0258, where it was a section of its own.
    private var journalRow: some View {
        Button {
            showingJournal = true
        } label: {
            LabeledContent {
                Text(loop.journal.isEmpty ? "None" : "\(loop.journal.count)")
                    .foregroundStyle(PocketColor.textSecondary)
            } label: {
                Label("Journal", systemImage: "book.closed")
                    .foregroundStyle(PocketColor.journal)
            }
        }
        .accessibilityLabel(loop.journal.isEmpty
                            ? "Journal, no entries"
                            : "Journal, \(loop.journal.count) "
                                + "entr\(loop.journal.count == 1 ? "y" : "ies")")
    }

    // MARK: - Practise: the ways to play it (ADR 0258)

    /// The four ways to play this loop, out of the fields they used to sit among, and the Backing track
    /// switch beside Improvise, whose shelf it puts the loop on.
    var practiseSection: some View {
        Section {
            // "Practice now" (ADR 0082): the trainer, gated as Practice → Loops is. That gate was a
            // command tempo, and since ADR 0347 it is audio that plays, so an unmeasured loop runs from
            // its own speed. Commits edits (writeEdits) so a just-set value takes, then the parent runs
            // it full-screen after the sheet dismisses.
            if LoopModeAccess.allows(.trainer, loop) {
                practiceNowButton
            }
            // "Active listening" (ADR 0104): ears-only playback of this loop to internalise by ear,
            // needing only audio, not a measured practice target. Opens in place (not a staged
            // full-screen run).
            earTrainingButton
            // "Watch it on the neck" (ADR 0254): the piece named on the neck, lit as the loop plays. Shown
            // only when there's something to watch: a note on the neck, and audio that plays here (D2).
            if PieceNeck.canWatch(loop) {
                watchButton
            }
            // "Improvise" (ADR 0135 B2): the loop as a backing track to solo over. A sibling row to
            // ear training in every respect — ungated by command tempo, since a bed needs audio and
            // not a measured target, and shown on **every** loop: the flag governs where the loop is
            // *resurfaced*, not permission to jam over the one you're looking at.
            improviseButton
            backingTrackRow
        } header: {
            Text("Practise")
        } footer: {
            // Names the switch it advises on: under the launches, advice that began "Mark a section…"
            // would read as being about all of them (ADR 0135's reason for a section of its own).
            Text("Turn on Backing track for a section you want to solo over. It'll show up under Backing "
                + "tracks in your loops library, with an Improvise button on its row. Works best over a "
                + "whole number of bars, with no vocal.")
        }
    }

    // MARK: - Progress fields (ADR 0036)

    /// The loop's command is its measure (ADR 0359 D1): the Mastery row and its *Rated at…* caption
    /// went with the rating (D10).
    var progressSection: some View {
        Section("Progress") {
            commandTempoRow
            focusRow
            journalRow
        }
    }

    // MARK: - Backing track (ADR 0135)

    /// The toggle's scroll anchor, for the backing-track hint (ADR 0220 D4).
    static let backingTrackRowID = "loop-edit-backing-track"

    /// The backing-track flag, the last row of Practise (ADR 0258); its guidance is that section's
    /// footer, which names it.
    ///
    /// The copy is deliberately *musical*, not technical: the audio seam already crossfades, so there
    /// is no click to warn about; what ruins a bed is a phrase that lands mid-bar or resolves where
    /// the next repeat can't follow. And it is **advice** — the app verifies nothing about the claim
    /// (B4a), so the wording must not imply that it does.
    private var backingTrackRow: some View {
        Toggle(isOn: $isBackingTrack) {
            // The icon in the secondary grey: it is a setting among launches, and right under Improvise's
            // coloured guitars the system blue it fell back to read as a mistake (pocket-369 screenshot).
            Label {
                Text("Backing track")
            } icon: {
                Image(systemName: "guitars").foregroundStyle(PocketColor.textSecondary)
            }
        }
        .tint(PocketColor.practice)
        .accessibilityHint("Shows this loop on the backing-tracks shelf in your loops library")
        // Rung until it is switched on, while the first session's hint points here (ADR 0220 D4).
        .overlay {
            if pointsAtBackingTrack && !isBackingTrack {
                HintRing(color: PocketColor.practice,
                         shape: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .padding(.horizontal, -10)
                    .padding(.vertical, -6)
            }
        }
        .id(Self.backingTrackRowID)
    }

    private var practiceNowButton: some View {
        Button {
            writeEdits()
            onPracticeNow()
            dismiss()
        } label: {
            Label("Practice now", systemImage: "play.circle.fill")
                .foregroundStyle(PocketColor.practice)
        }
        .accessibilityLabel("Practice this loop now")
        .accessibilityInputLabels(["Practice now"])
    }

    private var earTrainingButton: some View {
        Button {
            // Ear training brings its own engine, so hand the host a chance to stop what it was
            // playing first (the waveform pauses) — two streams over each other is the alternative.
            onOpenNestedAudio()
            showingEarTraining = true
        } label: {
            Label("Active listening", systemImage: "ear")
                .foregroundStyle(PocketColor.journal)
        }
        .accessibilityLabel("Active listening on this loop")
    }

    private var watchButton: some View {
        Button {
            // Its own engine too, so the host pauses first (ADR 0254 D6).
            onOpenNestedAudio()
            showingWatch = true
        } label: {
            Label(WatchOnNeckSheet.title, systemImage: WatchOnNeckSheet.symbol)
                .foregroundStyle(PocketColor.practice)
        }
        .accessibilityIdentifier("loopEdit.watch")
    }

    private var improviseButton: some View {
        Button {
            // Same engine collision as ear training, same fix.
            onOpenNestedAudio()
            showingImprovise = true
        } label: {
            Label("Improvise", systemImage: "guitars")
                .foregroundStyle(PocketColor.practice)
        }
        .accessibilityLabel("Improvise over this loop")
    }

    /// Loop type. A plain `Button` showing the current value that opens a bottom action sheet — **not**
    /// an interactive `Picker`/`Menu`, which in a `LabeledContent` value slot needs multiple taps and
    /// won't commit at this sheet's partial detent (device bug 2026-07-10). Each dialog Button's explicit
    /// `loopType =` write always lands; ⓘ stays in the independently-tappable label slot.
    var typeRow: some View {
        LabeledContent {
            Button(loopType.label) { showingTypeOptions = true }
                .foregroundStyle(PocketColor.textSecondary)
                .confirmationDialog("Type", isPresented: $showingTypeOptions, titleVisibility: .visible) {
                    ForEach(LoopType.pickerOrder) { type in
                        Button(type == .unset ? "None" : type.label) { loopType = type }
                    }
                }
        } label: {
            FieldInfoLabel(title: "Type", info: PracticeFieldInfo.loopType)
        }
    }

    /// Practice intent — Backburner / Active / Sharpening, or Not set (`nil`, ADR 0039). Stored as
    /// `Int?` per ADR 0036 (the planner reads the raw value); labels live in the view. Same Button +
    /// action-sheet pattern as `typeRow` (a Menu/Picker here won't commit, device bug 2026-07-10);
    /// each dialog Button writes `focus` directly.
    private var focusRow: some View {
        LabeledContent {
            Button(focusLabel) { showingFocusOptions = true }
                .foregroundStyle(PocketColor.textSecondary)
                .confirmationDialog("Focus", isPresented: $showingFocusOptions, titleVisibility: .visible) {
                    ForEach(Self.focusOptions, id: \.value) { option in
                        Button(option.label) { focus = option.value }
                    }
                }
        } label: {
            FieldInfoLabel(title: "Focus", info: PracticeFieldInfo.focus)
        }
    }

    /// The focus intents in dialog order (`nil` = Not set), shared by the action sheet and the label.
    private static let focusOptions: [(value: Int?, label: String)] =
        [(nil, "Not set"), (1, "Backburner"), (2, "Active"), (3, "Sharpening")]

    private var focusLabel: String {
        Self.focusOptions.first { $0.value == focus }?.label ?? "Not set"
    }

    /// Command tempo as a percentage of original (ADR 0036), or not yet measured (`nil`, ADR 0039).
    /// A slider can't express "unset," so when unmeasured the row offers a **Set** button (seeded
    /// from the loop's practice `speed`); once set, the slider shows with a **Clear** back to unset.
    private var commandTempoRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let value = commandTempo {
                LabeledContent {
                    HStack(spacing: 12) {
                        Text(LoopProgressFormat.percentLabel(value))
                            .font(.pocketMono(.body))
                            .foregroundStyle(PocketColor.textPrimary)
                        Button("Clear") { commandTempo = nil }
                            .font(.futura(.caption))
                            .foregroundStyle(PocketColor.textSecondary)
                    }
                } label: {
                    FieldInfoLabel(title: "Command tempo", info: PracticeFieldInfo.commandTempo)
                }
                Slider(value: Binding(get: { value }, set: { commandTempo = $0 }),
                       in: 0.25...1.5, step: 0.05)
                    .tint(PocketColor.practice)
            } else {
                LabeledContent {
                    Button("Set") { commandTempo = min(max(loop.speed, 0.25), 1.5) }
                        .foregroundStyle(PocketColor.practice)
                } label: {
                    FieldInfoLabel(title: "Command tempo", info: PracticeFieldInfo.commandTempo)
                }
            }
        }
    }
}

/// Scroll a row into view once, on appear, when asked. A modifier so the `Form` it wraps keeps its
/// indentation and the sheet's already-heavy body gains no closure for the type-checker to chew on.
struct ScrollsIntoView<ID: Hashable>: ViewModifier {
    let id: ID
    let when: Bool

    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            content.onAppear {
                guard when else { return }
                proxy.scrollTo(id, anchor: .center)
            }
        }
    }
}
