import SwiftData
import SwiftUI

/// **Note capture straight into a unit's Journal** (ADR 0058 / 0100 / 0142), tagged with the
/// surface's own `EntryKind` — 👂 for ear training, 🎸 for a jam, 📝 for a freeform block or a
/// running loop. The words being written are the **screen's** (ADR 0400 D6): it's what's left, so it's what asks, and a
/// row in a form comes and goes as it scrolls.
///
/// Started life as `LoopModeNoteSection`, hard-wired to a `Loop` because ear training and improvise
/// were its only two hosts. It takes a **`JournalOwner`** now (ADR 0142): the same field belongs on
/// any surface with room for it, and a freeform block's owner is an `Exercise`. The write still goes
/// through `JournalWriter`, so the per-owner snapshot logic is untouched — an exercise note carries an
/// absolute BPM, a loop note mastery + percent, and neither can cross.
///
/// Two shapes, one composer:
/// - **`.formSection`** — a `Section` for a `Form` host (`ImproviseView`, `EarTrainingView`).
/// - **`.card`** — a self-contained card for a `ScrollView` host (`FreeformRunView`, the loop
///   trainer's live readout), where there is no `Form` to hang a section on.
///
/// The tally drives a quiet "saved" confirmation and is deliberately **not** a count of anything the
/// player did well (ADR 0070 / 0135 B5): it's a receipt that the write landed.
struct JournalNoteComposer: View {
    /// How the composer renders — see the type's note. The two differ only in chrome; the field, the
    /// button and the write are identical.
    enum Style {
        case formSection
        case card
    }

    let owner: JournalOwner
    let kind: EntryKind
    let header: String
    let placeholder: String
    var style: Style = .formSection
    @Binding var draft: String

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var savedThisSession = 0
    @State private var saveFailed = false
    @FocusState private var noteFocused: Bool

    private var canAdd: Bool { draft.hasWords }

    var body: some View {
        switch style {
        case .formSection:
            Section {
                noteField
                saveButton
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
            } header: {
                Text(header)
            } footer: {
                Text(footer)
            }
        case .card:
            VStack(alignment: .leading, spacing: 10) {
                Text(header)
                    .font(.futura(.footnote, weight: .semibold))
                    .foregroundStyle(PocketColor.textSecondary)
                noteField
                    .padding(12)
                    .background(PocketColor.surfaceStandard, in: RoundedRectangle(cornerRadius: 12))
                saveButton
                Text(footer)
                    .font(.futura(.caption2))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// In large text what it asks is written over the field, whole: in an empty one it had three lines, and ended in *…*.
    @ViewBuilder private var noteField: some View {
        if textSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                Text(placeholder.trimmingCharacters(in: .whitespaces))
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                    .accessibilityHidden(true)      // the field says it
                field(hint: "").accessibilityLabel(placeholder)
            }
        } else {
            field(hint: placeholder)
        }
    }

    private func field(hint: String) -> some View {
        TextField(hint, text: $draft, axis: .vertical)
            // Three lines to start, eight before it scrolls (item 5a, 2026-11-03): at two, a sentence or two
            // about how a run went filled the box before it was finished, and looked like a one-liner field.
            .lineLimit(3...8)
            // Needs a `KeyboardFollowingScroll` around the host's container — every host has one;
            // inert if a new one forgets.
            .scrollsIntoViewWhenFocused("mode-note", focused: $noteFocused)
            // On the field, which both styles draw and is never disabled: the button is, once the
            // draft clears, and a disabled host can grey out an alert's own buttons (ADR 0318).
            .saveFailedAlert(isPresented: $saveFailed, retry: commit)
    }

    private var saveButton: some View {
        Button {
            addNote()
        } label: {
            Text("Save to Journal")
                .font(.futura(.headline))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(canAdd ? PocketColor.background : PocketColor.textSecondary)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(canAdd ? PocketColor.journal : PocketColor.surfaceBorder))
        }
        // `.borderless` so the button is its own hit-target inside the Form row (matches
        // JournalSheet's composer — the default row-wide button swallows the first tap).
        .buttonStyle(.borderlessInSheet)
        .disabled(!canAdd)
    }

    private var footer: String {
        savedThisSession == 0
            ? "Optional — saves to \(owner.displayName)'s Journal tagged \(kind.emoji), on the same "
                + "timeline as your practice notes."
            : "Saved to Journal \(kind.emoji) · \(savedThisSession) this session"
    }

    /// Write the note through the shared Journal path (ADR 0058), snapshotting the owner's context
    /// like any note. Trims/ignores empty (JournalWriter enforces it too).
    private func addNote() {
        guard JournalWriter.add(to: owner, text: draft, kind: kind, into: modelContext)
        else { return }
        // The note is written either way, so the field clears: adding it again would write it twice.
        draft = ""
        commit()
    }

    /// The save after a note is written, which *Try again* repeats. The receipt counts a note once it's
    /// saved, since the receipt is what says the write landed (ADR 0318).
    private func commit() {
        guard modelContext.saveOrLog() else { saveFailed = true; return }
        haptic(.light)
        savedThisSession += 1
    }
}

extension View {
    /// **A block in a routine keeps a note half written** (ADR 0400 D3), as *Save to Journal* would have: it can end by
    /// itself, with nobody to ask, and a routine doesn't stop to. However it ends: Done, Skip, back a block, its time
    /// running out, or the routine being left. On its own (`when` false) the screen asks instead.
    func keepsNote(_ note: Binding<String>, of owner: JournalOwner, as kind: EntryKind,
                   when inRoutine: Bool) -> some View {
        modifier(KeepsNote(note: note, owner: owner, kind: kind, inRoutine: inRoutine))
    }
}

private struct KeepsNote: ViewModifier {
    @Binding var note: String
    let owner: JournalOwner
    let kind: EntryKind
    let inRoutine: Bool
    @Environment(\.modelContext) private var context

    func body(content: Content) -> some View {
        content.onDisappear {
            guard inRoutine, JournalWriter.add(to: owner, text: note, kind: kind, into: context) else { return }
            note = ""
            context.saveOrLog()     // no screen left to say that it failed
        }
    }
}

#Preview("Note composer — card") {
    let exercise = Exercise.commandAnchored(name: "Sight-reading", command: 90, template: .freeform)
    return KeyboardFollowingScroll {
        ScrollView {
            JournalNoteComposer(owner: .exercise(exercise), kind: .note,
                                header: "Note what happened",
                                placeholder: "Anything worth keeping?",
                                style: .card, draft: .constant(""))
                .padding(20)
        }
    }
    .background(PocketColor.background)
    .preferredColorScheme(.dark)
}
