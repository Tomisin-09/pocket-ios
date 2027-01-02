import SwiftUI

/// The **breadcrumb** above a practice library that is standing inside a folder (ADR 0210 D6).
///
/// Shown only when the walk has actually left the root, which is the same progressive disclosure the
/// instrument filter uses: at the root a library is exactly what it was before folders existed
/// (D6b), so a bar there would restate the navigation title and cost a strip of screen for nothing.
///
/// Every crumb is tappable, including the first — that is the way back out, and it is one tap from
/// any depth rather than one tap per level.
struct FolderBrowseBar: View {
    /// The trail, root first.
    let crumbs: [FolderCrumb]
    /// Jump to a crumb's path.
    let onSelect: (String) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(Array(crumbs.enumerated()), id: \.element.id) { index, crumb in
                    if index > 0 {
                        Image(systemName: "chevron.right")
                            .font(.futura(.caption2, weight: .semibold))
                            .foregroundStyle(PocketColor.textSecondary)
                    }
                    crumbButton(crumb, isLast: index == crumbs.count - 1)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
        }
        .readableWidth()
        // **No `.defaultScrollAnchor(.trailing)`.** The first draft had one, reasoning that a deep
        // trail should arrive scrolled to where you are — and it also pins a *short* trail against
        // the right margin, so `Exercises › chords` rendered on the far side of an empty bar. A
        // screenshot caught it; a green build could not. A trail is read from the left.
        .background(PocketColor.background)
    }

    private func crumbButton(_ crumb: FolderCrumb, isLast: Bool) -> some View {
        Button {
            guard !isLast else { return }
            onSelect(crumb.path)
            haptic(.light)
        } label: {
            Text(crumb.name)
                .font(.futura(.subheadline, weight: isLast ? .semibold : .regular))
                .foregroundStyle(isLast ? PocketColor.textPrimary : PocketColor.practice)
                .lineLimit(1)
                .wordsToTap(width: 0)      // as wide as the name: the next one is beside it
        }
        .buttonStyle(.plain)
        .disabled(isLast)
        .accessibilityLabel(isLast ? "\(crumb.name), current folder" : "Back to \(crumb.name)")
    }
}

/// One folder row in a library list — the thing you tap to walk into (ADR 0210 D6).
///
/// Sits **above** the template sections rather than replacing them: folders group by *intent* and
/// templates (ADR 0068) group by *kind*, which are orthogonal axes, and collapsing one does not want
/// to be the other.
struct FolderRow: View {
    /// The folder's leaf name — the path is where it is, this is what it is called.
    let name: String
    /// How many items sit at or below it. **These do not sum to the library total** (D6b): an item
    /// filed in two folders is counted in both, which is the price of multi-membership and is
    /// deliberate rather than an arithmetic bug.
    ///
    /// Named `itemCount`, not `count`: SwiftLint's `empty_count` reads any comparison against a
    /// property called `count` as an emptiness check written the long way.
    let itemCount: Int
    /// "6 exercises" / "2 routines" — spelled by the library, because the same row serves both.
    let countLabel: String
    let open: () -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Button {
            open()
            haptic(.light)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: itemCount > 0 ? "folder.fill" : "folder")
                    .font(.futura(.body))
                    .foregroundStyle(PocketColor.practice)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its column doesn't grow
                    .frame(width: 22)
                if textSize.isAccessibilitySize {
                    // The name has the row, and how many are in it goes under it in words (ADR 0440 D7).
                    VStack(alignment: .leading, spacing: 2) {
                        RowTitle(name).font(.futura(.body)).foregroundStyle(PocketColor.textPrimary)
                        Text(countLabel).font(.futura(.caption)).foregroundStyle(PocketColor.textSecondary)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text(name)
                        .font(.futura(.body))
                        .foregroundStyle(PocketColor.textPrimary)
                    Spacer(minLength: 8)
                    Text("\(itemCount)")
                        .font(.pocketMono(.caption))
                        .monospacedDigit()
                        .foregroundStyle(PocketColor.textSecondary)
                    Image(systemName: "chevron.right")
                        .font(.futura(.caption2, weight: .semibold))
                        .foregroundStyle(PocketColor.textSecondary)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(name) folder, \(countLabel)")
        .accessibilityHint("Opens this folder")
    }
}

/// The **invitation** to make a first folder (ADR 0210 D7), shown in a library that has none.
///
/// This is what the tag backfill used to be. That version filled a seeded library with ten
/// one-drill folders derived from preset tags — organisation nobody had asked for, arranged by a
/// vocabulary nobody had chosen — and it was obvious the moment it was on a phone. A folder is worth
/// having because a player decided it should exist, so the app offers to make one and otherwise says
/// nothing.
///
/// Modelled on the empty song library's offer to import (`LibraryEmptyState`), scaled to a row: the
/// library here is not empty, it simply has no folders yet, so a full-screen block would be talking
/// over content that is perfectly fine as it is. It disappears the moment a folder exists.
struct FolderInviteRow: View {
    /// "drills" / "sessions" — what this library holds, for the one line of why.
    let noun: String
    let create: () -> Void

    var body: some View {
        Button {
            create()
            haptic(.light)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "folder.badge.plus")
                    .font(.futura(.title3))
                    .foregroundStyle(PocketColor.practice)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its column doesn't grow
                    .frame(width: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text("New folder")
                        .font(.futura(.body, weight: .semibold))
                        .foregroundStyle(PocketColor.practice)
                    Text("Group \(noun) by grade, technique, or student.")
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("New folder")
        .accessibilityHint("Groups \(noun) however you like")
    }
}

#Preview("Folder browsing") {
    List {
        Section {
            FolderRow(name: "Beginner", itemCount: 6, countLabel: "6 exercises") {}
                .listRowBackground(PocketColor.background)
            FolderRow(name: "Grade 2", itemCount: 0, countLabel: "no exercises") {}
                .listRowBackground(PocketColor.background)
        } header: {
            Text("Folders").font(.futura(.caption))
        }
    }
    .scrollContentBackground(.hidden)
    .background(PocketColor.background.ignoresSafeArea())
    .safeAreaInset(edge: .top) {
        FolderBrowseBar(crumbs: [FolderCrumb(name: "Exercises", path: ""),
                                 FolderCrumb(name: "Beginner", path: "Beginner")]) { _ in }
    }
    .preferredColorScheme(.dark)
}
