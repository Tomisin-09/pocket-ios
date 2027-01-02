import SwiftUI

/// The drill-in levels and value projections behind `AddRoutineUnitSheet`. Split out of that file
/// when the picker gained multi-add (ADR 0127), to keep both under the 400-line cap.

/// A list of **sub-buckets** — the middle level of the picker (Exercises→templates,
/// Loops→songs). Each row is a group that drills into its `UnitPickList`. Kept dumb (a rendered
/// array of `PickGroup`) so the sheet owns all querying.
///
/// The grouping stays the **primary** way in, but it assumes you know which template a drill was
/// made under — so a first section offers **All …**, the same units flat and A→Z (ADR 0127). It's a
/// section of its own rather than a ninth group: it isn't a peer of the groups, it's the way past
/// them. Hidden when there's only one group, where it would just be that group again.
struct GroupPickList: View {
    let title: String
    let groups: [PickGroup]
    /// Every unit in this bucket, flat. Empty = no **All** row (the Songs bucket, already flat,
    /// never renders this level at all).
    var allRows: [PickRow] = []

    /// "Exercises" → "All exercises". The bucket already names itself; this only has to say *all*.
    private var allTitle: String { "All " + title.lowercased() }

    var body: some View {
        List {
            if groups.count > 1 && !allRows.isEmpty {
                Section {
                    NavigationLink {
                        UnitPickList(title: allTitle, rows: allRows)
                    } label: {
                        PickCountRow(icon: "list.bullet", title: allTitle, count: allRows.count)
                    }
                    .listRowBackground(PocketColor.background)
                }
            }

            if groups.isEmpty {
                Text("Nothing here yet.")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                    .listRowBackground(PocketColor.background)
            } else {
                ForEach(groups) { group in
                    NavigationLink {
                        UnitPickList(title: group.title, rows: group.rows)
                    } label: {
                        PickCountRow(icon: group.icon, title: group.title, count: group.rows.count)
                    }
                    .listRowBackground(PocketColor.background)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .readableRows()
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// **What a list in *Add to routine* holds, and how many**: a kind of thing, a group of them, or all of them.
///
/// At the accessibility text sizes the words go under the symbol and the count, as in the Toolkit's rows: between the two, and
/// the arrow iOS adds, *Improvise* was broken before its last letter (ADR 0440 D7).
struct PickCountRow: View {
    let icon: String
    let title: String
    /// A kind's own line, *Jam over a backing track*.
    var line: String?
    let count: Int
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Group {
            if textSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 14) { symbol; Spacer(minLength: 8); number }
                    words
                }
            } else {
                HStack(spacing: 14) { symbol; words; Spacer(minLength: 8); number }
            }
        }
        .padding(.vertical, line == nil ? 0 : 2)
        .accessibilityLabel("\(title), \(count)")
    }

    private var symbol: some View {
        Image(systemName: icon)
            .font(.futura(line == nil ? .body : .title3))
            .foregroundStyle(PocketColor.practice)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its column doesn't grow
            .frame(width: line == nil ? 28 : 32)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 2) {
            RowTitle(title, symbol: nil)
                .font(.futura(.body))
                .foregroundStyle(PocketColor.textPrimary)
            if let line {
                RowTitle(line, symbol: nil)
                    .font(.futura(.caption))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        }
    }

    private var number: some View {
        Text("\(count)")
            .font(.pocketMono(.body))
            .foregroundStyle(PocketColor.textSecondary)
    }
}

/// A flat, tappable list of pickable units — the leaf destination for a sub-bucket. Kept dumb
/// (a rendered array of `PickRow`) so the sheet owns all querying.
struct UnitPickList: View {
    let title: String
    let rows: [PickRow]
    /// The row currently auditioning (loops/ear), so only one plays at a time on this screen.
    @State private var playingID: String?

    var body: some View {
        List {
            if rows.isEmpty {
                Text("Nothing here yet.")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                    .listRowBackground(PocketColor.background)
            } else {
                ForEach(rows) { row in
                    AddRoutineUnitRow(row: row, playingID: $playingID)
                        .listRowBackground(PocketColor.background)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .readableRows()
        .background(PocketColor.background.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// A sub-bucket projected for display — a named, counted group of units that drills into its own
/// `UnitPickList`. Decouples the middle-level UI from `ExerciseTemplate`/`Song`.
struct PickGroup: Identifiable {
    let id: String
    let title: String
    let icon: String
    let rows: [PickRow]
}

/// A single pickable unit projected for display — the row's text plus the action that toggles it
/// in or out of the routine. Decouples the list UI from `Exercise`/`Loop` so both flow through one
/// row. `previewLoop` (loops/ear rows only) carries the loop to **audition** in the row (ADR 0104
/// Slice 2 follow-up) so indistinctly-named loops can be told apart by ear; `nil` = no preview
/// affordance. `isAdded` is owned by the editor, not the row: the sheet is handed the set of
/// already-added ids each render, so nothing about what's in the routine lives in this layer.
struct PickRow: Identifiable {
    let id: String
    let title: String
    let context: String?
    let progress: String
    /// Toggle: adds the unit to the routine, or removes the block this sheet session added.
    let pick: () -> Void
    var previewLoop: Loop?
    /// Whether this sheet session has already put the unit in the routine (ADR 0127).
    var isAdded: Bool = false
}
