import SwiftData
import SwiftUI

/// A shared song opened from the receive host's *Added* alert (ADR 0273 D3): the song player, over the
/// screen the player was on, so closing it puts them back there. The player's back chevron dismisses,
/// and inside a cover that closes the cover.
///
/// A cover and not a sheet: the song player rotates (ADR 0042) and holds a keep-awake lease, and
/// neither survives a sheet (ADR 0172). Bool-bound for the identity-flip reason every song
/// presentation is (ADR 0090). The root holds which song, so a tapped reminder can close it (ADR 0387).
struct SharedSongCover: ViewModifier {
    @Environment(RootNavigation.self) private var root: RootNavigation?
    @Environment(\.modelContext) private var context

    func body(content: Content) -> some View {
        let song = root?.playingShared
        content.fullScreenCover(isPresented: Binding(get: { song != nil },
                                                     set: { if !$0 { root?.playingShared = nil } })) {
            if let song {
                NavigationStack { WaveformPracticeView(song: song, context: context) }
            }
        }
    }
}

/// What the *Added* alert says and offers. It can come up over the Toolkit, so that it worked has to be said, not shown.
struct WhatLanded {
    let words: String
    /// What **Open** shows: an audio file that landed somewhere Home couldn't open it (ADR 0273 D3), or a song somebody sent,
    /// which opens on Find the file (ADR 0355 D4).
    var song: Song?
    /// Or a routine or an exercise. Home opens it, as it opens a tapped reminder's (ADR 0393 D5, 0399).
    var unit: NotificationRouter.Arrival?
    /// What went on a song of the player's own, which **Undo** takes back (ADR 0395 D8).
    var added: LoopsAdded?
}

/// **What arrived waits its turn** (ADR 0406 D5). iOS makes room for an alert of the root's by closing whatever is up, so a
/// shared song's *Added* ended a routine that was being played, and dropped a sheet with words in it, and nobody was asked. So
/// the receive door's alerts and previews come up once nothing else is, one at a time: of two at once, iOS shows neither.
/// Until then a widget's tap works as it always does.
struct WaitsItsTurn: ViewModifier {
    enum Kind { case saveFailed, failure, linkFailure, landed, preview }

    /// What there is to say or to show, in the order it comes up.
    let wanted: [Kind]
    @Binding var shown: Kind?
    @Environment(RootNavigation.self) private var root: RootNavigation?

    func body(content: Content) -> some View {
        content
            .onChange(of: shown) { root?.isReceiving = shown != nil }
            .onChange(of: shown == nil && !wanted.isEmpty, initial: true) { _, waits in root?.isWaiting = waits }
            .task(id: wanted) {
                if let shown, wanted.contains(shown) { return }
                shown = nil
                guard let next = wanted.first else { return }
                // Before Home has been drawn, too: it may be about to ask its first-run questions.
                if let root, root.isTaken || root.stack == nil { await root.untilNothingIsUp() }
                if !Task.isCancelled { shown = next }
            }
    }
}

#if DEBUG
/// The UI tests' ways in to the receive door, each opened as a tapped file is: a sent song or routine
/// written at launch (ADR 0236 D4, D6), and an audio file shared from another app (ADR 0273), at launch
/// or on the first return from the background, over whatever screen the test left open. A tapped reminder
/// (`ReminderTapSeed`) comes in on that return too: it isn't a file, but it arrives the same way. So does a tapped
/// widget (`WidgetTapSeed`), at launch or on each return. Its ▶ is pressed as the app is left.
struct ReceiveDoorTestFiles: ViewModifier {
    let open: @MainActor (URL) -> Void
    /// The app has been in the background since launch, so the next return is the share arriving.
    @State private var wentToBackground = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var context

    func body(content: Content) -> some View {
        content
            .task {
                guard let pack = ReceivedPackSeed.packIfAsked() ?? ReceivedPackSeed.exerciseIfAsked() else { return }
                ReceivedPackSeed.prepareLibrary(in: context)
                open(pack)
            }
            .task { if let item = ReceivedToolkitSeed.fileIfAsked() { open(item) } }
            .task { if let audio = SharedAudioSeed.fileIfAsked() { open(audio) } }
            .task { if let link = UITestRuntime.parsePracticeLink(in: CommandLine.arguments) { open(link) } }
            .task { if let tap = WidgetTapSeed.addressAtLaunch(in: context) { open(tap) } }
            .onChange(of: scenePhase) { _, phase in
                if phase == .background {
                    wentToBackground = true
                    WidgetTapSeed.startClickIfAsked(.leaving)
                }
                guard phase == .active, wentToBackground else { return }
                ReminderTapSeed.tapOnReturnIfAsked(in: context)
                if let tap = WidgetTapSeed.addressOnReturn(in: context) { open(tap) }
                if let audio = SharedAudioSeed.fileOnReturnIfAsked() { open(audio) }
                let sent = ReceivedToolkitSeed.fileOnReturnIfAsked() ?? ReceivedPackSeed.exerciseIfAsked(onReturn: true)
                if let sent { open(sent) }
            }
    }
}
#endif
