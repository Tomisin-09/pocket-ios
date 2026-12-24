import Foundation
import SwiftData

/// The app's side of the snapshot: what the store and the settings say now, in the words the screens use. Never in the
/// widgets, which link no SwiftData.
extension WidgetSnapshot {
    /// How many bars the waveform is drawn with, at a medium widget's width.
    static let barCount = 72

    @MainActor
    init(context: ModelContext, theme: MoonTheme, defaults: UserDefaults = .standard) {
        self.init(theme: theme, song: Self.lastSong(in: context),
                  click: LastPlayedClick.kept(in: defaults).map(LastClick.init) ?? LastClick(),
                  tuner: TunerSetting(defaults: defaults))
    }

    /// The song Home would jump back to (`HomeFeed.mostRecentlyPracticed`), fetched alone: each song carries its whole
    /// waveform, and this runs as the app is being left.
    @MainActor
    private static func lastSong(in context: ModelContext) -> LastSong? {
        var newest = FetchDescriptor<Song>(sortBy: [SortDescriptor(\.lastPracticed, order: .reverse)])
        newest.fetchLimit = 1
        return (try? context.fetch(newest))?.first.flatMap(LastSong.init)
    }

    /// `amplitudes` as at most `count` peaks, the loudest filling the height.
    static func bars(_ amplitudes: [Double], count: Int = barCount) -> [UInt8] {
        let levels = amplitudes.map { $0.isFinite ? max(0, $0) : 0 }
        guard count > 0, let loudest = levels.max(), loudest > 0 else { return [] }
        let count = min(count, levels.count)
        return (0..<count).map { bar in
            let slice = levels[(bar * levels.count / count)..<((bar + 1) * levels.count / count)]
            return UInt8(((slice.max() ?? 0) / loudest * 255).rounded())
        }
    }
}

extension WidgetSnapshot.LastSong {
    /// `nil` for a song that has never been practised.
    @MainActor
    init?(_ song: Song) {
        guard let practised = song.lastPracticed else { return nil }
        let loops = song.loopsByStart
        let speed = song.speedReading
        self.init(id: song.sourceID, title: song.title, artist: song.artist, practised: practised,
                  speed: speed?.stripLabel, spokenSpeed: speed?.accessibilityLabel,
                  bars: WidgetSnapshot.bars(song.amplitudes),
                  loops: loops.map { WidgetSnapshot.LoopMark($0, among: loops) })
    }
}

extension WidgetSnapshot.LoopMark {
    /// A loop keeps its ends as parts of the song, not as seconds, so they come across as they are.
    @MainActor
    init(_ loop: Loop, among loops: [Loop]) {
        let part = { (place: Double) in min(1, max(0, place)) }
        self.init(start: part(loop.start), end: part(loop.end), hex: loop.customColorHex,
                  slot: LoopColor.slot(for: loop, among: loops))
    }
}

extension WidgetSnapshot.LastClick {
    init(_ last: LastPlayedClick) {
        let setting = last.setting
        self.init(bpm: setting.bpm, marking: TempoMarking.marking(forBPM: Double(setting.bpm)).name,
                  meter: setting.signature.name)
    }
}

extension WidgetSnapshot.TunerSetting {
    /// As the tuner's own footer says it, and its row of strings.
    init(defaults: UserDefaults) {
        typealias Key = AppSettings.Key
        let instrument = AppSettings.resolvedInstrument(storedValue: defaults.string(forKey: Key.tunerInstrument))
        let name = defaults.string(forKey: Key.tunerTuning) ?? instrument.standardTuning.name
        let tuning = instrument.tuning(named: name)
        let pitch = "A\(AppSettings.resolvedTunerReference(storedValue: defaults.object(forKey: Key.tunerReferenceA)))"
        switch AppSettings.resolvedTunerMode(storedValue: defaults.string(forKey: Key.tunerMode)) {
        case .guided: self.init(line: "\(tuning.name) · \(pitch)", strings: tuning.stringLabels)
        case .chromatic: self.init(line: "Chromatic · \(pitch)", strings: [])
        }
    }
}
