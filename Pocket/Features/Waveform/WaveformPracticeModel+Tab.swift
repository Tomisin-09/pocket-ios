import SwiftUI

// MARK: - The song's tab beside the player (ADR 0386)

extension WaveformPracticeModel {

    /// The song's tab as the map draws it, less any loop or marker whose delete is waiting out its Undo.
    var songTab: SongTab {
        SongTab.drawn(from: song, hiding: pendingDeletedLoopUIDs.union(pendingDeletedMarkerUIDs))
    }

    /// The stretch of the song going round, saved as a loop or not.
    var loopedStretch: Range<TimeInterval>? {
        engine.loopRegion.flatMap { $0.start < $0.end ? $0.start..<$0.end : nil }
    }

    /// Tap a line of the tab: the song goes there, playing or stopped as it was, like a tap on the waveform. A
    /// line the armed loop doesn't reach lets the loop go first, or the song would only be sent back to the
    /// loop. A span being made or resized is never let go: it isn't saved.
    func jump(to place: SongTab.Place, in follow: SongTabFollow) {
        guard let jump = follow.jump(to: place, loop: loopedStretch,
                                     canLeave: activeLoopID != nil && !abActive) else { return }
        switch jump {
        case .seek(let time):
            engine.seek(toSeconds: time)
        case .leaveLoop(let time):
            clearActiveLoop()
            engine.seek(toSeconds: time)
        }
        haptic(.light)
    }

    /// *Active listening* on a loop, from *Tab · None*. It plays the loop itself, so this screen goes quiet first.
    func listen(to loop: Loop) {
        pauseForNestedAudio()
        listeningTo = StableRef(value: loop)
    }
}
