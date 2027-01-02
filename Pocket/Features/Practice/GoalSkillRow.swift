import SwiftUI

/// One skill in a goal editor's **Skills** list (ADR 0216 D4/D5): the keep/drop toggle, what the
/// skill actually pulls from the player's library, the ⓘ saying what it is, and — when a kept skill
/// pulls nothing — the one fix that would change that.
///
/// **Siblings, never nested.** The name area toggles and the ⓘ explains; a `Button` inside another
/// `Button`'s label fires both on one tap, so they sit side by side. The fix is a third sibling on
/// its own line. Every one of them is `.plain`, so a `List` row doesn't route a tap anywhere else.
struct GoalSkillRow: View {
    let skillID: String
    /// What to call it, and what its ⓘ says — from the section's `SkillVocabulary`, so a skill the
    /// player made shows its own name and description (ADR 0216 D7).
    let name: String
    let explanation: String
    let isKept: Bool
    /// What this skill reaches, or `nil` when the editor has nothing to measure against.
    let reach: SkillReach?
    let onToggle: () -> Void
    /// Called with the fix the player tapped — only the actionable ones reach here.
    let onFix: (SkillAssociation.Fix) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            NameAndInfo {
                Button(action: onToggle) {
                    SkillName(name: name, caption: reach.map(GoalReach.summary),
                              symbol: isKept ? "checkmark.circle.fill" : "circle", isKept: isKept)
                }
                .buttonStyle(.plain)
                // The label stays the skill's name — the reach is its *value* — so a test or a
                // VoiceOver user finds the row by the same words as before the reach line existed.
                .accessibilityLabel(name)
                .accessibilityValue(reach.map(GoalReach.summary) ?? "")
                .accessibilityAddTraits(isKept ? .isSelected : [])
            } info: {
                InfoPopoverButton(subject: name, info: explanation)
            }
            // Only under a skill that is kept and reaches nothing: a dropped skill schedules nothing
            // by choice, and one that reaches something needs no help.
            if isKept, let reach, reach.isEmpty { fixLine }
        }
    }

    @ViewBuilder private var fixLine: some View {
        let fix = SkillAssociation.fix(for: skillID)
        switch fix {
        case .makeExercise(let template):
            fixButton("New \(template.displayName) exercise", fix)
        case .savePuzzles:
            // Said as a drill's fix is; New puzzles opens on the puzzle (ADR 0380 D6).
            fixButton("New \(ExerciseTemplate.quiz.displayName) exercise", fix)
        case .makeFreeform:
            // The template's player-facing name, never the code's "freeform" (ADR 0216).
            fixButton("Write your own practice for it", fix)
        case .runLoopIn(let mode):
            hint(mode == .improvise
                 ? "Mark a loop as a backing track, then run it in Improvise."
                 : "Set a loop on one of your songs, then run it in Active listening.")
        case .pickTargetSong:
            hint("Pick a target song below.")
        }
    }

    private func fixButton(_ title: String, _ fix: SkillAssociation.Fix) -> some View {
        Button { onFix(fix) } label: {
            Label(title, systemImage: "plus.circle")
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.practice)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(UITestHooks.goalSkillFix(skillID))
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .font(.futura(.caption))
            .foregroundStyle(PocketColor.textSecondary)
    }
}

/// A skill's name, a line about it, and whether it's kept, for the lists you tap one in. At the accessibility text sizes the mark is
/// written after the name: in a column of its own it left *Syncopation* too little room, and broke it (ADR 0440 D7).
struct SkillName: View {
    let name: String
    let caption: String?
    let symbol: String
    let isKept: Bool
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let tint = isKept ? PocketColor.practice : PocketColor.textSecondary
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                RowTitle(name, symbol: symbol, tint: tint)
                    .font(.futura(.body))
                    .foregroundStyle(PocketColor.textPrimary)
                if let caption {
                    RowTitle(caption, symbol: nil)
                        .font(.futura(.caption))
                        .foregroundStyle(PocketColor.textSecondary)
                }
            }
            Spacer(minLength: textSize.isAccessibilitySize ? 0 : 8)
            if !textSize.isAccessibilitySize { Image(systemName: symbol).foregroundStyle(tint) }
        }
        .contentShape(Rectangle())
    }
}
