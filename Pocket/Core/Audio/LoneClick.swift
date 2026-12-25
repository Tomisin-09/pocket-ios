import Foundation
import SwiftData
import WidgetKit

/// **The Metronome's click, for a button outside Red Moon** (ADR 0405): its widget's ▶ and its Control Center switch, with
/// the app closed or behind whatever's on screen.
///
/// While a Metronome is open the button is that Metronome's own, and does what the lock screen's does. With none open this
/// plays a click of its own, one with no screen, until it's stopped or paused, until something else of Red Moon's plays, or
/// until the Metronome opens and takes it over with the beat still going.
///
/// It also tells the widgets. A click can start and stop with no view awake to notice, so it's said here, as it happens.
///
/// Observed for `isGoingAlone`, by Home, and for nothing else.
@MainActor
@Observable
final class LoneClick {
    static let shared = LoneClick()

    /// The one with no screen. It's going or it's gone: there's nowhere to see one that's paused.
    private var alone: StandaloneMetronomeEngine?
    /// The open Metronomes, the newest last. On an iPad one opened from a song can stand over another.
    @ObservationIgnored private var screens: [Screen] = []
    /// What a pause leaves on the lock screen: a ▶ that starts another (ADR 0405 D7).
    @ObservationIgnored private var offer: NowPlayingController?

    private struct Screen { weak var engine: StandaloneMetronomeEngine? }
    /// The one the button outside belongs to.
    private var screen: StandaloneMetronomeEngine? { screens.last { $0.engine != nil }?.engine }

    private let folder: URL?
    private let defaults: UserDefaults
    private let redraw: @MainActor () -> Void
    private let isRecording: @MainActor () -> Bool
    /// Puts the time a click with no screen sounded in the practice log.
    @ObservationIgnored private var log: @MainActor (DateInterval) -> Void

    init(folder: URL? = WidgetSnapshot.folder(), defaults: UserDefaults = .standard,
         log: @escaping @MainActor (DateInterval) -> Void = { _ in },
         redraw: @escaping @MainActor () -> Void = LoneClick.redrawButtons,
         isRecording: @escaping @MainActor () -> Bool = { RecordingController.isRolling }) {
        self.folder = folder
        self.defaults = defaults
        self.log = log
        self.redraw = redraw
        self.isRecording = isRecording
    }

    /// Called once as the app launches, before a press that launched it can arrive.
    func connect(to store: ModelContainer) {
        log = { time in
            PracticeLogWriter.log(kind: .metronome, startedAt: time.start, endedAt: time.end, unitUID: nil,
                                  into: store.mainContext)
        }
        ClickSwitch.flip = { [weak self] isOn in self?.turn(on: isOn) }
        // Red Moon can be ended with the click going, and nothing runs then to say it stopped.
        Task { tellWidgets() }
    }

    // MARK: - The button

    /// Whichever is clicking, or `nil`.
    private var going: StandaloneMetronomeEngine? { [screen, alone].compactMap { $0 }.first(where: \.isPlaying) }

    var isGoing: Bool { going != nil }
    /// Whether it's going with no screen of its own.
    var isGoingAlone: Bool { alone?.isPlaying == true }

    /// Start or stop the click. What the widgets read is right by the time this returns, which is when iOS looks.
    func turn(on isOn: Bool) {
        endIfPaused()
        if isOn, !isGoing {
            if screen == nil, isRecording() { return tellWidgets() }    // it would be in the take
            // One thing at a time: a song stops for it, as it would for another app's.
            NowPlayingHub.shared.pauseAll()
        }
        if let screen {
            if screen.isPlaying != isOn { screen.toggle() }   // never through the arm: a button out here starts no take
        } else if !isOn {
            end()
        } else if alone == nil {
            start()
        }
        tellWidgets()
    }

    /// As the Metronome last played (ADR 0396 D4), over the band as it was left.
    private func start() {
        let engine = StandaloneMetronomeEngine(band: .metronome)
        engine.allowsClickWithdrawal = true     // it's the Metronome's click, its silent bars and all
        if let last = LastPlayedClick.kept(in: defaults) { engine.load(last) }
        engine.start()
        guard engine.isPlaying else { return }  // iOS can refuse, and the button goes back
        engine.nowPlaying.givesWay { [weak self] in self?.end(givingWay: true) }
        follow(engine)
        alone = engine
    }

    /// Stop the click with no screen, and log the time it sounded, as the Metronome's own ■ does (ADR 0242). `givingWay` to
    /// something that's taking its place: a take being played counts on the audio session and has no claim on it, so
    /// switching that off behind the click would silence the take.
    func end(givingWay: Bool = false) {
        withdrawOffer()
        guard let alone else { return }
        self.alone = nil
        let sounded = alone.elapsed         // before the stop, which zeroes it
        alone.stop(leavingSession: givingWay)
        if let from = alone.startedAt { log(DateInterval(start: from, duration: max(0, sounded))) }
        tellWidgets()
    }

    // MARK: - A pause

    /// Paused from the lock screen or by headphones, or cut by a call, a click with no screen ends (ADR 0405 D7). Its engine
    /// would run on in silence, keeping Red Moon awake and other music waiting, and iOS could end the app before anybody
    /// was back, with the time it sounded. The lock screen goes on showing it, and ▶ there starts another.
    private func endIfPaused() {
        guard let alone, !alone.isPlaying else { return }
        let next = NowPlayingController()
        let again: @MainActor () -> Void = { [weak self] in self?.turn(on: true) }
        // Before the claim it takes over from goes, or the lock screen would blink.
        next.activate(onPlay: again, onPause: {}, onToggle: again)
        next.update(alone.lockScreenState)
        end()
        offer = next
        next.givesWay { [weak self] in self?.withdrawOffer() }  // to whatever plays next, the click it starts as well
    }

    private func withdrawOffer() {
        offer?.teardown()
        offer = nil
    }

    /// iOS is ending the app, sometimes with the click going.
    func redMoonIsClosing() {
        end()
        screens = []
        tellWidgets()
    }

    // MARK: - The Metronome

    /// The click with no screen, for the Metronome that's opening to have. `nil` when there isn't one. On a screen it gives way
    /// to nothing, and a take played over it has the lock screen as it would over any other.
    func handOver() -> StandaloneMetronomeEngine? {
        guard let going = alone else { return nil }
        going.nowPlaying.givesWay(nil)
        alone = nil
        return going
    }

    /// A Metronome is open. One that came with a tempo of its own took nothing over, so what was going ends here.
    func opened(_ engine: StandaloneMetronomeEngine) {
        end()
        closed(engine)
        screens.append(Screen(engine: engine))
        follow(engine)
    }

    func closed(_ engine: StandaloneMetronomeEngine) {
        screens.removeAll { $0.engine == nil || $0.engine === engine }
    }

    // MARK: - The widgets

    /// Its button and its tempo. After the change that set it off has finished: the click is on its way out, and a file can wait.
    private func follow(_ engine: StandaloneMetronomeEngine) {
        engine.onTransport = { [weak self] in
            Task {
                self?.endIfPaused()
                self?.tellWidgets()
            }
        }
    }

    /// Say what the click is doing, where the widgets look for it, and have its two buttons drawn again if that's news.
    /// Not only as the app is left (ADR 0396 D2): Control Center comes down over Red Moon too.
    func tellWidgets() {
        guard let folder else { return }
        var told = WidgetSnapshot.read(from: folder) ?? WidgetSnapshot()
        told.click = whatTheButtonsSay
        if (try? told.write(to: folder)) == true { redraw() }
    }

    /// Whether it's going, and at what tempo: the one it's at, the one a paused Metronome would go on at, or the one a press
    /// would start.
    var whatTheButtonsSay: WidgetSnapshot.LastClick {
        let held = going ?? screen.flatMap { $0.transport == .paused ? $0 : nil }
        let last = held.map { LastPlayedClick($0.presetSetting) } ?? LastPlayedClick.kept(in: defaults)
        var click = last.map(WidgetSnapshot.LastClick.init) ?? WidgetSnapshot.LastClick()
        click.isOn = isGoing ? true : nil
        return click
    }

    static func redrawButtons() {
        WidgetCenter.shared.reloadTimelines(ofKind: ClickButton.widget)
        if #available(iOS 18.0, *) { ControlCenter.shared.reloadControls(ofKind: ClickButton.control) }
    }
}
