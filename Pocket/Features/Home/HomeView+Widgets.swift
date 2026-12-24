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
        }
    }
}
