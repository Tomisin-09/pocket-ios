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
        case .puzzle(let question):
            root.leaveFromOutside {
                root.show(.home)
                root.onceHomeIsClear { goOn(with: question) }
            }
        }
    }

    /// A round that starts with the question the widget had up, or the list of puzzles where that can't be asked.
    ///
    /// When the tap is what started Red Moon, the App Store hasn't said yet whether there's a plan. Until it does nothing is
    /// locked, here as on the list: the widget wouldn't have had the puzzle otherwise.
    private func goOn(with question: UUID) {
        root.playingPuzzles = WidgetRound.model(for: question, in: context, isLocked: plan.showsPlanLocks)
        if root.playingPuzzles == nil { root.show(.place(.puzzles)) }
    }
}

/// A click started outside, with Red Moon now in front (ADR 0405 D5).
extension HomeView {
    /// Whether there's nothing here but Home, and nothing on its way: no page, no cover, no file being read and nothing to say
    /// about one. A sheet of Home's own is `RootNavigation.isHomeClear`'s to say.
    var isQuiet: Bool {
        canOpenSharedSong && root.playingShared == nil && !root.isReceiving && !root.isReading && !root.isWaiting
    }

    /// What Home would have said as it appeared, had anybody been there, it says now. Unless what was tapped is over it: an
    /// invitation under a routine would be seen by nobody, and hold back every widget until it was.
    func comeToTheFront() {
        meetTheClick()
        if appearedUnseen, isQuiet, root.isHomeClear { maybeOfferProfileMoment() }
    }

    /// Red Moon is being left, or a click has started with it in front: is this its Home? Something that came and is waiting
    /// for an answer doesn't change where it was, and nor does a first-run cover, which only Home has.
    func noteWhereItsLeft() {
        root.wasLeftAtHome = showingIntake || showingNamePrompt
            || (canOpenSharedSong && root.playingShared == nil && (root.isReceiving || root.isHomeClear))
    }

    /// The Metronome comes up, or there'd be a click and nothing on screen to stop it by. Only if Red Moon was left at its
    /// Home, so a click can be taken from one place to another, and only once Home is all there is: what brought Red Moon
    /// forward comes first, and it can say so a moment after.
    func meetTheClick() {
        guard LoneClick.shared.isGoingAlone, root.wasLeftAtHome, isQuiet, !root.isOpeningTool else { return }
        root.onceHomeIsClear(after: .milliseconds(100)) {
            // Straight there. The widget's door would start the click again if it had just been stopped.
            if LoneClick.shared.isGoingAlone, isQuiet { root.openMetronome() }
        }
    }
}

/// Says when Red Moon has come to the front and when it's being left, and when a click with no screen is there for Home to
/// meet: something else has closed, or the click started with Red Moon in front, as the Action button's can. A modifier of its
/// own, so that Home isn't drawn again as Red Moon comes and goes, or for the click.
struct ComesToTheFront: ViewModifier {
    let isQuiet: Bool
    var click = LoneClick.shared
    let arrived: () -> Void
    let left: () -> Void
    let meet: () -> Void
    @Environment(\.scenePhase) private var phase

    func body(content: Content) -> some View {
        content
            .onChange(of: phase, initial: true) { before, phase in
                if phase == .active { arrived() } else if before == .active { left() }
            }
            .onChange(of: isQuiet) { if isQuiet, phase == .active { meet() } }
            .onChange(of: click.isGoingAlone) { _, isGoing in
                guard isGoing, phase == .active else { return }
                left()
                meet()
            }
    }
}
