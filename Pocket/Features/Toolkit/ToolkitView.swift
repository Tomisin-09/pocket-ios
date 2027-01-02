import SwiftData
import SwiftUI

/// The **Toolkit** hub landing (ADR 0096 Slice 1) — the app's free, deterministic *reference*
/// destination, distinct from the exercise editors (which *author* practice content). Reached from the
/// fourth home card; relies on an ambient `NavigationStack` (pushed from Home, like `PracticeView` /
/// `LibraryView`) rather than owning one, so its sections push onto the home stack.
///
/// Slice 1 carried the first zero-dependency tenants (ADR 0096 D5): **My Chords** (the `SavedChord`
/// library promoted from the in-context menu to a full screen) and a static **Glossary**, joined by the
/// **Tuner** (ADR 0115) and now **Help & FAQs** (ADR 0145) — the same animal as the glossary, a static
/// catalog rendered by a thin screen, and the app's first in-app support path. **My Progressions**
/// (ADR 0218) sits beside My Chords as its counterpart for progressions the player writes. *Hear* sounds a saved
/// chord from its detail (ADR 0097 Slice 1); the identifier/scales/ear-training sections remain later
/// slices with their own ADRs. The landing is a simple list of sections in the Toolkit's "study/reference"
/// accent (`PocketColor.toolkit`), one visual level down from the home cards.
///
/// Help living inside it is deliberate: a player can read what the app does and reach us from the same
/// place they find the tuner.
struct ToolkitView: View {
    /// Drives the "N saved" count on the My Chords row — the same `@Query` the library screen reads.
    @Query private var savedChords: [SavedChord]
    /// The same count for My Progressions (ADR 0218).
    @Query private var savedProgressions: [SavedProgression]
    /// And for My tabs (ADR 0235).
    @Query private var writtenTabs: [WrittenTab]
    /// Every reference row, for References' *N to file* or count of sources (ADR 0264 D4).
    @Query private var references: [ReferenceLink]
    /// The tuner's instrument, which is what its row states. Bound to `Instrument.default`, never a
    /// literal, so an unset key reads the same here as on the tuner itself.
    @AppStorage(AppSettings.Key.tunerInstrument) private var tunerInstrumentRaw = Instrument.default.rawValue

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                // One list, `ToolkitSection` (ADR 0235 D2).
                // Every row is free (ADR 0263 D1), so none draws a lock.
                ForEach(ToolkitSection.allCases) { section in
                    NavigationLink { ToolkitDestination(section: section) } label: {
                        ToolkitSectionRow(icon: section.info.icon,
                                          title: section.info.title,
                                          subtitle: section.info.subtitle,
                                          trailing: trailing(for: section))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(spokenLabel(for: section))
                }
            }
            .padding(20)
            // Cap to a readable column at regular width (iPad / landscape); no-op at compact width (ADR 0105).
            .readableWidth()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle("Toolkit")
        .navigationBarTitleDisplayMode(.inline)
        .tint(PocketColor.toolkit)
    }

    /// What sits at a row's end: how many the player has made, or the tool's own state.
    private func trailing(for section: ToolkitSection) -> String {
        switch section {
        case .myChords: savedCountLabel(savedChords.count)
        case .myProgressions: savedCountLabel(savedProgressions.count)
        case .myTabs: savedCountLabel(writtenTabs.count)
        case .references: ReferenceLibrary.toolkitValue(ReferenceLibrary.sources(references))
        // Said "Free" until ADR 0237, which was the app stating a tier; the tuner states its own.
        case .tuner: AppSettings.resolvedInstrument(storedValue: tunerInstrumentRaw).displayName
        case .glossary: "\(GlossaryTerm.all.count)"
        case .help: "\(FAQEntry.all.count)"
        }
    }

    /// The things you make and keep say their count; the tools say what they are.
    private func spokenLabel(for section: ToolkitSection) -> String {
        switch section {
        case .myChords, .myProgressions, .myTabs, .references: "\(section.info.title), \(trailing(for: section))"
        case .tuner, .glossary, .help: section.info.spoken
        }
    }

    /// "12 saved" / "1 saved" / "None yet" — a count-aware trailing state.
    private func savedCountLabel(_ count: Int) -> String {
        count == 0 ? "None yet" : "\(count) saved"
    }
}

/// One section row on the Toolkit landing — icon + name + one-line purpose + a count/state, in the
/// Toolkit accent. The hub's own presentational card, a level down from the home cards.
///
/// Where one of its words would be broken, the words have the card's whole width, under the symbol and the count (ADR 0440 D7).
/// At 235% on an iPhone SE they had 60 points, and *Tuner* was broken in two.
struct ToolkitSectionRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let trailing: String
    @Environment(\.dynamicTypeSize) private var textSize

    /// The words go under the symbol and the count where a word of them would break beside the two, and in every row at the
    /// accessibility text sizes: one row that could do without, *Help & FAQs*, stood in a column three words tall among the rest.
    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                inAColumn
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 14) {
                        symbol
                        words
                        Spacer(minLength: 8)
                        count
                    }
                    inAColumn
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(PocketColor.toolkitCardWash))
        .accessibilityElement(children: .ignore)
    }

    private var inAColumn: some View {
        VStack(alignment: .leading, spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 14) {
                    symbol
                    Spacer(minLength: 8)
                    count
                }
                // At the largest text, on a phone with its display zoomed.
                VStack(alignment: .leading, spacing: 10) {
                    symbol
                    count
                }
            }
            words
        }
    }

    private var symbol: some View {
        Image(systemName: icon)
            .font(.futura(.title3))
            .foregroundStyle(PocketColor.toolkit)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its circle doesn't grow
            .frame(width: 40, height: 40)
            .background(Circle().fill(PocketColor.toolkitCircleWash))
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 2) {
            WholeWords(title)
                .font(.futura(.headline))
                .foregroundStyle(PocketColor.textPrimary)
            WholeWords(subtitle)
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
        }
        .multilineTextAlignment(.leading)
    }

    private var count: some View {
        HStack(spacing: 14) {
            Text(trailing)
            Image(systemName: "chevron.right")
        }
        .font(.futura(.footnote, weight: .semibold))
        .foregroundStyle(PocketColor.textSecondary)
        .fixedSize()
    }
}

// Regular-width variant (ADR 0105): caps to a centred column at iPad / landscape width.
#Preview("Toolkit — regular width (iPad groundwork)") {
    NavigationStack { ToolkitView() }
        .environment(\.horizontalSizeClass, .regular)
        .frame(width: 1024, height: 900)
}

#Preview("Toolkit") {
    NavigationStack { ToolkitView() }
        .modelContainer(for: [SavedChord.self, SavedProgression.self, WrittenTab.self, ReferenceLink.self],
                        inMemory: true)
        .preferredColorScheme(.dark)
}
