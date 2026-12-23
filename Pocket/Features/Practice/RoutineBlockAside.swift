import SwiftUI

/// What the block on stage adds under the routine's list of blocks, on an iPad on its side (ADR 0382 D4): its
/// Practice Settings while it's stopped, and its staircase while it's paused. In one column both stand in the
/// block's own screen. Here the drill has that pane to itself, as it has on its own, and these go beside it.
///
/// The block says it (`reportsAside`) and the list draws it (`RoutineSetList`). Each block runs on a screen of its
/// own, so what is said is kept with the run it's about: the list never draws the last block's under the next.
@MainActor
@Observable
final class RoutineBlockAside {
    /// What there is to draw.
    struct Words: Equatable {
        /// Practice Settings' summary, while the block is stopped.
        var settings: String?
        /// The block's settings have unsaved edits it can save.
        var canSave = false
        /// The block's staircase, while it's paused.
        var chart: RunChart?
    }

    struct Content {
        let words: Words
        let openSettings: () -> Void
        let save: () -> Void
    }

    private var runID = ""
    private var said: Content?

    func say(_ content: Content, for runID: String) {
        self.runID = runID
        said = content
    }

    /// What this run of this block says, or `nil` when it has said nothing: a rest, or a block without a ramp.
    func content(for runID: String) -> Content? { self.runID == runID ? said : nil }
}

extension View {
    /// Says what this block adds under the routine's list, and again whenever it changes. Nothing outside a routine.
    func reportsAside(_ words: RoutineBlockAside.Words, to context: RoutineRunContext?,
                      openSettings: @escaping () -> Void, save: @escaping () -> Void) -> some View {
        onChange(of: words, initial: true) { _, words in
            guard let context else { return }
            context.aside?.say(.init(words: words, openSettings: openSettings, save: save), for: context.runID)
        }
    }
}
