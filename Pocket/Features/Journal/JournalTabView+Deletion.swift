import SwiftUI

/// **The Journal feed's row verbs** — removing a row (ADR 0100 amendment, 2026-08-05) and pinning one
/// (ADR 0190).
///
/// ADR 0100 made this space read-only — reflection, not authoring — and ADR 0143 opened exactly one
/// crack in it: a *session* note belongs to no unit, so no per-owner sheet could ever reach it. That
/// rule turned out to be one the app's own designer forgot while using it (device pass 2026-08-05),
/// and a rule the designer forgets is not one a player will hold. So delete now reaches **every** row
/// here. Editing does not: that still lives in the per-owner `JournalSheet` (ADR 0142 J2). This adds
/// removal, not a third editing surface.
///
/// ADR 0190 adds the second verb on the same reasoning. The rule 0100 wrote protects an entry's
/// **snapshot** — a claim about where its owner stood at write time, honest only from the screen that
/// wrote it. Deleting is not an edit to a snapshot, and neither is pinning; a pin is a fact about the
/// reader, not about the practice. Editing the text still lives where it always did.
///
/// Split out of `JournalTabView` for the 400-line cap, the same reason `JournalTakeRow` was.
extension JournalTabView {

    /// Every take but one on its way to being deleted: what *Then and now* may offer (ADR 0397).
    var keptTakes: [Recording] { takes.filter { !rowDeletion.isPending($0.uid) } }

    /// The **hold menu** — one of the two ways to delete from this feed, and the one VoiceOver and a
    /// player who never swipes will find.
    ///
    /// Until ADR 0285 it was the *only* way, on the reasoning that a note about how a session went has
    /// no source to rebuild it from, and a swipe is the gesture most easily fired while scrolling. The
    /// trailing swipe that now sits beside it answers that with `allowsFullSwipe: false`: the swipe
    /// only shows the button, so deleting still takes a second, deliberate tap. See `deleteSwipe(for:)`.
    ///
    /// Ordered by how often the verb is reached for and how much it costs: **Pin** first (every row,
    /// reversible by the same gesture), then **Rename** and **Export take…** on a take (ADR 0236 D2),
    /// then **Delete**.
    ///
    /// Pin is here rather than on a swipe (ADR 0190 D3). A take already spends its leading edge on
    /// Rename, so a swipe would either be asymmetric between the two row kinds or push Rename into
    /// second place — and ADR 0167 phase 1 paid for the general lesson: a swipe-only verb with nothing
    /// on the row announcing it is a verb most players never find. `JournalEntryRow` and
    /// `JournalTakeRow` show a `pin.fill` glyph so the *state* is legible without opening this menu,
    /// which is that same undiscoverability one level in.
    ///
    /// `role: .destructive` is right **here** and would be wrong on a swipe. In a menu it only colours
    /// the label; on a swipe button it plays SwiftUI's own row-removal animation the moment it's
    /// tapped, which under a *deferred* delete means the row leaves on a lie and never comes back on
    /// Undo. The row disappears here because `items` filters out anything pending — and reappears for
    /// the same reason.
    ///
    /// **Show all** (ADR 0286) sits above Delete when the row's unit has more rows than this one. It opens
    /// the same thread as the count on the row, and it is VoiceOver's way to it as well.
    @ViewBuilder func holdMenu(for item: JournalTimeline.Item, thread: JournalThreadLink? = nil) -> some View {
        Button {
            togglePin(item)
        } label: {
            Label(item.isPinned ? "Unpin" : "Pin",
                  systemImage: item.isPinned ? "pin.slash" : "pin")
        }
        if case .take(let take) = item {
            Button {
                renaming = StableRef(value: take)
            } label: {
                Label("Rename", systemImage: "pencil")
            }
            ExportTakeMenuItem(take: take)
        }
        if let thread {
            Button(action: thread.open) {
                Label("Show all \(thread.count) for \(thread.name)", systemImage: "square.stack")
            }
        }
        Button(role: .destructive) {
            requestDelete(item)
        } label: {
            Label("Delete", systemImage: "trash")
        }
    }

    /// The **trailing swipe's** Delete (ADR 0285) — the same deferred, undoable delete as the hold
    /// menu's, on a note or a take. Not on a piece, which belongs to its loop (ADR 0229).
    ///
    /// A plain button tinted danger, **never** `role: .destructive`: on a swipe that role plays
    /// SwiftUI's own row-removal animation on tap, which under the deferred delete removes the row on
    /// a lie that Undo can't take back (`RowUndoUITests`, cause 2). The row leaves because `items`
    /// filters out anything pending, and comes back on Undo for the same reason.
    @ViewBuilder func deleteSwipe(for item: JournalTimeline.Item) -> some View {
        Button {
            requestDelete(item)
        } label: {
            Label("Delete", systemImage: "trash")
        }
        .tint(PocketColor.danger)
    }

    /// Hide the row, raise the Undo toast, and schedule the real delete for when the window closes.
    ///
    /// A take's **audio file** goes with it (ADR 0069 retention) — and the deferral is precisely what
    /// makes offering that safe: nothing is removed from disk while Undo is still on screen. The
    /// player is stopped up front rather than in the deferred closure, since hearing a take you just
    /// deleted keep playing is its own kind of wrong.
    func requestDelete(_ item: JournalTimeline.Item) {
        let context = modelContext
        switch item {
        case .note(let entry):
            rowDeletion.request(PocketRowDelete(id: item.id, name: name(of: item)) {
                JournalWriter.delete(entry, from: context)
                context.saveOrLog()
            })
        case .take(let take):
            if player.isPlaying(take.fileName) { player.stop() }
            rowDeletion.request(PocketRowDelete(id: item.id, name: name(of: item)) {
                try? RecordingStore.delete(fileName: take.fileName)
                context.delete(take)
                context.saveOrLog()
            })
        case .piece:
            // A piece row has no hold menu (ADR 0229); it belongs to its loop, not to the feed.
            return
        }
        haptic(.light)
    }

    /// Pin or unpin a row (ADR 0190 D1) — the one **write** this feed makes that isn't a deletion.
    ///
    /// It sits inside ADR 0100's read-only rule rather than against it: the rule protects an entry's
    /// *snapshot*, which is a claim about where the owner stood at write time and is only honest from
    /// the screen that wrote it. A pin touches no snapshot and makes no claim about the practice — it
    /// records the **reader's** relationship to a record that is already written, from the screen the
    /// reading happens on.
    ///
    /// Saved immediately, and deliberately **not** routed through `RowDeletionCoordinator`'s deferred,
    /// undoable path: that machinery exists because a delete is irreversible once its window closes,
    /// and a pin's undo is the same gesture again.
    func togglePin(_ item: JournalTimeline.Item) {
        switch item {
        case .note(let entry): entry.isPinned.toggle()
        case .take(let take): take.isPinned.toggle()
        case .piece: return
        }
        modelContext.saveOrLog()
        haptic(.light)
    }

    /// What the toast calls the row — "Deleted this take". Deliberately short: a note's own text is
    /// often a paragraph, and a toast is not the place to quote it back.
    private func name(of item: JournalTimeline.Item) -> String {
        switch item {
        case .note(let entry):
            if case .session = entry.ownerKind { return "this session note" }
            return "this note"
        case .take(let take):
            return take.title.map { "“\($0)”" } ?? "this take"
        case .piece:
            return "this piece"
        }
    }
}
