import SwiftData
import SwiftUI

/// Where a widget or a Control Center button lands (ADR 0396 D4).
extension HomeView {
    /// Open the door that was asked for, if any: from `onChange` with the app running, and from `onAppear` on a cold
    /// launch, where the tap comes before any view does.
    ///
    /// It takes the place of whatever is open and asks first when that would lose something, as a tapped reminder does
    /// (ADR 0387). Somebody already there is left as they are: a song still playing plays on.
    func openFromWidget() {
        // The two first-run covers come first. The door waits, and opens when they've gone.
        guard !showingIntake, !showingNamePrompt, let door = widgetDoors.take() else { return }
        switch root.answer(to: door) {
        case .nothing: return
        case .clickHere: root.startClick(.asItStands)
        case .comeForward: root.callForSong()
        case .open: open(door)
        }
    }

    private func open(_ door: WidgetDoor) {
        switch door {
        case .song(let id):
            let song = try? context.fetch(FetchDescriptor<Song>(predicate: #Predicate { $0.sourceID == id })).first
            guard let song else { return }
            root.leaveFromOutside { openingSong = song }
        case .tuner:
            root.leaveFromOutside {
                root.show(.home)
                root.onceHomeIsClear { openingTuner = true }
            }
        case .metronome:
            root.leaveFromOutside {
                root.show(.home)   // or a song goes on playing under the click
                root.onceHomeIsClear {
                    root.startClick(.asLastPlayed)
                    root.openMetronome()
                }
            }
        case .routine(let uid): openRoutine(uid)
        case .startRoutine(let uid):
            // What a routine's ▶ does on the Practice hub, over Home. Closing it goes there.
            guard let routine = storedRoutine(uid) else { return }
            root.leaveFromOutside {
                root.show(.home)
                root.onceHomeIsClear { root.playingRoutine = routine }
            }
        case .practice:
            root.leaveFromOutside {
                guard !root.isClear(at: .practice) else { return }
                // By way of Home. Going to Practice from Practice changes nothing, and a routine being played from its card
                // would play on over it, with nothing left to ask about it.
                root.show(.home)
                root.onceHomeIsClear { root.show(.place(.practice)) }
            }
        }
    }
}

/// A click started outside, with Red Moon now in front (ADR 0405 D5).
extension HomeView {
    /// What Home would have said as it appeared, had anybody been there, it says now.
    func comeToTheFront() {
        meetTheClick()
        if appearedUnseen { maybeOfferProfileMoment() }
    }

    /// With nothing open but Home, the Metronome comes up with it, or there'd be a click and nothing on screen to stop it
    /// by. Any other screen stays as it was left.
    func meetTheClick() {
        // The same test a shared song has to pass, and no sheet either: Settings isn't closed for this. Nor is a tool that's
        // on its way up for a button of its own.
        guard LoneClick.shared.isGoingAlone, canOpenSharedSong, root.isHomeClear, !root.isOpeningTool else { return }
        widgetDoors.open(.metronome)
    }

    /// A first-run cover has gone, and what was waiting behind it comes now: the door that was asked for, or a click.
    func openWhatWaited() {
        if widgetDoors.pending != nil { openFromWidget() } else { meetTheClick() }
    }
}

/// Runs `perform` each time Red Moon comes to the front, and `uncovered` once something that came from outside and stood over
/// Home has closed. A modifier of its own, so that Home isn't drawn again for either.
struct ComesToTheFront: ViewModifier {
    let perform: () -> Void
    let uncovered: () -> Void
    @Environment(\.scenePhase) private var phase
    @Environment(RootNavigation.self) private var root: RootNavigation?

    func body(content: Content) -> some View {
        content
            .onChange(of: phase, initial: true) { if phase == .active { perform() } }
            .onChange(of: root?.coversClosed) { uncovered() }
    }
}
