#if DEBUG
import Foundation
import SwiftData

/// A sent chord, progression, tab or metronome preset to receive, for the UI tests of the receive door (ADR 0394, 0415):
/// *Toolkit chord*, *Toolkit changes*, *Toolkit riff* and *Toolkit preset*, sent by *Tester*.
///
/// Written by the code that writes a real one (`SharedToolkitBuilder`, then `ExportStaging.write`, as the send screen
/// does) and opened by the host as a tapped file is, so what a test drives from the preview onward is the real path. A
/// UI test can't hand the app a file of its own.
enum ReceivedToolkitSeed {

    static let chordName = "Toolkit chord"
    static let progressionName = "Toolkit changes"
    static let tabName = "Toolkit riff"
    static let presetName = "Toolkit preset"
    static let sender = "Tester"

    /// The file to open at launch, when the launch asks for one: `-receiveToolkit chord`, `progression`, `tab` or `preset`.
    @MainActor
    static func fileIfAsked() -> URL? { file(after: UITestHooks.receiveToolkitArgument) }

    /// Whether the return-from-background file has been handed over yet: once per launch.
    @MainActor private static var handedOverOnReturn = false

    /// The file to open on the app's first return from the background, over whatever the test left open.
    @MainActor
    static func fileOnReturnIfAsked() -> URL? {
        guard !handedOverOnReturn else { return nil }
        handedOverOnReturn = true
        return file(after: UITestHooks.receiveToolkitOnReturnArgument)
    }

    @MainActor
    private static func file(after argument: String) -> URL? {
        let arguments = CommandLine.arguments
        guard arguments.contains(UITestHooks.launchArgument),
              let flag = arguments.firstIndex(of: argument),
              arguments.indices.contains(flag + 1),
              let kind = SharedPracticeKind(rawValue: arguments[flag + 1]),
              let item = item(kind) else { return nil }
        var payload = item.payload
        payload.senderName = sender
        guard let data = try? ArchiveCoding.encode(payload) else { return nil }
        return try? ExportStaging.write(data, as: SharedPracticeFile.fileName(for: item.name, fallback: "toolkit"))
    }

    @MainActor
    static func item(_ kind: SharedPracticeKind) -> SentToolkitItem? {
        switch kind {
        case .chord:
            return SharedToolkitBuilder.item(SavedChord(ChordVoicing(chordName, frets: [3, 3, 0, 2, 3, nil])),
                                             appVersion: "UI test")
        case .progression:
            let draft = ProgressionDraft(name: progressionName, tonic: 7,
                                         steps: [ProgressionStep(0), ProgressionStep(7), ProgressionStep(9, .minor),
                                                 ProgressionStep(5, bars: 2)])
            return SharedToolkitBuilder.item(SavedProgression(draft), appVersion: "UI test")
        case .tab:
            let labels = [(3, 5), (3, 7), (2, 5), (2, 7), (1, 5), (1, 8), (1, 5), (2, 7)].map {
                PieceLabel.fretted(string: $0.0, fret: $0.1)
            }
            let content = TabContent(labels: labels, bars: [4])
            let payload = WrittenTabPayload(content: content, openMidi: FretboardDrill.guitarOpenMidi,
                                            tuningLabel: "Guitar · Standard")
            let tab = WrittenTab(title: tabName, tabData: payload.encoded)
            return SharedToolkitBuilder.item(tab, appVersion: "UI test")
        case .preset:
            return SharedToolkitBuilder.item(MetronomePreset(name: presetName, setting: preset), appVersion: "UI test")
        case .routine, .exercise, .song:
            return nil
        }
    }

    /// 72 in 6/8 with a drone and chords of its own, which nothing in the seeded library or on a new metronome has.
    static var preset: MetronomePresetSetting {
        let meter = TimeSignature.presets.first { $0.name == "6/8" } ?? .standard
        var band = BandSetup()
        band.drone.isOn = true
        band.chords.isOn = true
        band.chords.loop.fill(from: [ProgressionStep(0, .minor), ProgressionStep(8), ProgressionStep(3)], tonic: 4)
        return MetronomePresetSetting(bpm: 72, signature: meter, beats: BeatState.defaults(for: meter),
                                      grouping: meter.defaultGrouping, band: band)
    }

    /// Take what an earlier test added back out, on a UI-test launch that didn't ask for one, so the next test finds
    /// the library it expects. By name: a received row's id is minted fresh.
    @MainActor
    static func removeLeftovers(from context: ModelContext, arguments: [String] = CommandLine.arguments) {
        guard arguments.contains(UITestHooks.launchArgument),
              !arguments.contains(UITestHooks.receiveToolkitArgument) else { return }
        let chords = ((try? context.fetch(FetchDescriptor<SavedChord>())) ?? []).filter { $0.name == chordName }
        let progressions = ((try? context.fetch(FetchDescriptor<SavedProgression>())) ?? [])
            .filter { $0.name.hasPrefix(progressionName) }
        let tabs = ((try? context.fetch(FetchDescriptor<WrittenTab>())) ?? []).filter { $0.title.hasPrefix(tabName) }
        let presets = ((try? context.fetch(FetchDescriptor<MetronomePreset>())) ?? []).filter { $0.name == presetName }
        guard !(chords.isEmpty && progressions.isEmpty && tabs.isEmpty && presets.isEmpty) else { return }
        chords.forEach(context.delete)
        progressions.forEach(context.delete)
        tabs.forEach(context.delete)
        presets.forEach(context.delete)
        context.saveOrLog()
    }
}
#endif
