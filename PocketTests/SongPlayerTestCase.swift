import SwiftUI
@testable import Pocket

/// Everything the song player can be doing, for the tests that lay it out at every size: `SongPlayerRailTests` with a
/// phone on its side, `SongPlayerUprightTests` with it upright. It has no tests of its own.
@MainActor
class SongPlayerTestCase: SongTabTestCase {

    enum Doing: CaseIterable {
        case nothing, noOneSet, noTempo, firstTap, aSpan, movingALoopsEnds, aLoop, aLoopAtItsCommand
        case placingTheOne, correctingTheOne
        case offered, loopIt, slowItWithTheClick, keepIt, firstLoopKept, whereToEditIt

        /// The first song's guide is beside the waveform.
        var hasGuide: Bool {
            switch self {
            case .offered, .loopIt, .slowItWithTheClick, .keepIt, .firstLoopKept, .whereToEditIt: true
            default: false
            }
        }
        /// It has a sentence on it, which can take a second line: the guide's, or the one for placing the 1.
        var hasASentence: Bool { hasGuide || self == .placingTheOne || self == .correctingTheOne }
    }

    /// The demo song with its tempo, its 1, two loops and two markers, raised by two semitones so its chip is there.
    func player(_ doing: Doing, song title: String = "Slow Bend") throws -> WaveformPracticeModel {
        let song = Song.sample()
        song.title = title
        song.downbeatSeconds = 0.4
        song.pitchShift = 2
        let model = try model(song)
        switch doing {
        case .nothing: break
        case .noOneSet: song.downbeatSeconds = nil
        case .noTempo: song.bpm = nil
        case .firstTap: model.abSpan = .armed(0.2)
        case .aSpan:
            song.duration = 3000        // 10:00 – 20:00, near enough as wide as *Save as loop* beside it
            model.abSpan = .set(start: 0.2, end: 0.4)
        case .movingALoopsEnds, .aLoop, .aLoopAtItsCommand:
            song.loops[0].commandTempo = 0.75
            model.activeLoopID = song.loops[0].uid      // on while its ends move too, so the command's row is there
            model.speed = doing == .aLoopAtItsCommand ? 0.75 : 0.85
            if doing == .movingALoopsEnds {
                model.abSpan = .set(start: 0.2, end: 0.4)
                model.abEditingLoop = song.loops[0]
            }
        case .placingTheOne:
            song.downbeatSeconds = nil
            model.downbeatDraft = 0.2
        case .correctingTheOne:
            song.extraDownbeatSeconds = [12, 20]
            model.downbeatDraft = 0.2
        default: guide(doing, on: model)
        }
        return model
    }

    /// The first song's guide, as far as `doing`, with the loop or the span it has got the player to by then.
    private func guide(_ doing: Doing, on model: WaveformPracticeModel) {
        if [.firstLoopKept, .whereToEditIt].contains(doing) { model.activeLoopID = model.song.loops[0].uid }
        if [.slowItWithTheClick, .keepIt].contains(doing) { model.abSpan = .set(start: 0.2, end: 0.4) }
        if doing == .slowItWithTheClick {
            model.starterHints = StarterTrackHints()
            model.starterHints?.loopStarted(click: .off)
        }
        var guide = SongWalkthrough(entry: doing == .offered ? .offered : .started, ceremonyAlreadyShown: false)
        if doing != .offered, doing != .loopIt { guide.record(.spanClosed) }
        if [.keepIt, .firstLoopKept, .whereToEditIt].contains(doing) { guide.record(.speedChanged(to: 0.5)) }
        if [.firstLoopKept, .whereToEditIt].contains(doing) { guide.record(.loopSaved) }
        if doing == .whereToEditIt {
            guide.dismissCeremony()
            model.starterHints = StarterTrackHints(onStarterTrack: false)
            model.starterHints?.loopKept(id: model.song.loops[0].uid, start: 8.7, end: 14.1)
        }
        model.walkthrough = guide
    }
}
