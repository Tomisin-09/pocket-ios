import Observation
import SwiftData

/// The routine screen's private copy of its routine (ADR 0071): a context of its own over the shared store, with autosave
/// off, and the routine in it. Nothing changed here is kept until the screen saves it.
///
/// **The screen makes it when it first draws, once a visit** (`@MadeOnce`, ADR 0401), and never in its `init`. SwiftUI makes
/// a screen far more often than it opens one: `navigationDestination(isPresented:)` makes its page with every redraw of the
/// screen it's on, open or not. For a session built for you that was a whole routine, out of every exercise, loop and song
/// there is, and *Song details* built one with each letter typed in its notes.
@MainActor @Observable
final class RoutineSandbox {
    private let container: ModelContainer
    private(set) var context: ModelContext
    private(set) var routine: Routine
    /// How the routine was when the screen opened, which is what Back compares it with (ADR 0400 D1).
    let opened: FormFields

    #if DEBUG
    /// How many have been made since launch, so a test can tell that drawing another screen made none.
    private(set) static var madeSoFar = 0
    #endif

    /// `make` finds the routine in the context it's given, or builds one there.
    init(container: ModelContainer, _ make: (ModelContext) -> Routine) {
        #if DEBUG
        Self.madeSoFar += 1
        #endif
        let context = Self.context(over: container)
        let routine = make(context)
        self.container = container
        self.context = context
        self.routine = routine
        self.opened = RoutineDetailView.fields(of: routine)
    }

    /// Drop every change and find the routine again, as the store has it now.
    func rebuild() {
        let context = Self.context(over: container)
        if let local = context.model(for: routine.persistentModelID) as? Routine { routine = local }
        self.context = context
    }

    private static func context(over container: ModelContainer) -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }
}
