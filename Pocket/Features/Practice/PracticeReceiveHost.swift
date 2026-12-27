import SwiftData
import SwiftUI

/// The app's **inbound door** for `.redmoonpractice` files (ADR 0188 S2, ADR 0209 D4) — both doors,
/// every payload kind — for `.redmoonpack`s a build from 1.4 to 1.6.1 sent, read for their practice and
/// never their audio (ADR 0355 D5), and for a plain audio file shared from another app, which lands as a
/// song (ADR 0273).
///
/// Applied **once** at the app root: one host means one preview sheet for the whole app, and the two
/// doors cannot present different things or write by different rules.
///
/// **Why the root and not the Routines library.** Tap-to-open is the door ADR 0188 D3 spends its
/// length defending, and it can arrive with no screen of the app's own on top — from Messages, Mail,
/// Files or AirDrop, on a cold launch. There is no view further down the tree that is guaranteed to
/// be mounted when the URL lands, so the receiver has to be the one view that always is. The in-app
/// pickers then call the same code through `\.receivePracticeFile` rather than owning a copy of it.
///
/// **It does not care which library the file belongs in.** A drill picked from the Routines screen
/// lands in Exercises and says so; that is a property of the file, not of where it was opened, and
/// making the pickers kind-specific would mean four doors to keep in step instead of one.
private struct PracticeReceiveHost: ViewModifier {
    @Environment(\.modelContext) private var context
    @Environment(RootNavigation.self) private var root: RootNavigation?
    @Environment(PlanStore.self) private var plan: PlanStore?

    @State private var pending: PendingReceive?
    @State private var failure: String?
    /// Why a link couldn't be opened: `failure` for the other way in, whose words say *link* (ADR 0392 D6).
    @State private var linkFailure: String?
    @State private var saveFailed = false
    /// What just landed, for the *Added* alert.
    @State private var landed: WhatLanded?
    /// Where a shared song opens (ADR 0273 D3): Home says whether it can, and takes the song if so.
    @State private var arrival = SharedSongArrival()
    /// While a shared audio file is being read for its waveform, a full-file decode: the overlay **+**
    /// shows, so a long recording doesn't look like nothing happened.
    @State private var readingAudio = false
    /// What to say once what landed is saved. Kept through a save that fails, so **Try again** says it too.
    @State private var onceSaved: (() -> Void)?
    /// A metronome preset to play once its preview has closed (ADR 0415 D5).
    @State private var toPlay: MetronomePresetSetting?
    /// Which of these is up. They wait for what's open to close, and for one another.
    @State private var shown: WaitsItsTurn.Kind?
    private var wanted: [WaitsItsTurn.Kind] {
        let all: [(WaitsItsTurn.Kind, Bool)] = [(.saveFailed, saveFailed), (.failure, failure != nil),
                                                (.linkFailure, linkFailure != nil), (.landed, landed != nil),
                                                (.preview, pending != nil)]
        return all.filter(\.1).map(\.0)
    }

    func body(content: Content) -> some View {
        content
            // The second door's entry point. `removingSource: false` is the whole reason this is a
            // parameter: a picked URL points at the player's *own* file, wherever they keep it, and
            // deleting it would be the app tidying up somebody else's Files app.
            .environment(\.receivePracticeFile, { url in open(url, removingSource: false) })
            .environment(arrival)
            // The first door. A tapped file arrives as a copy the system has already placed in this
            // app's own inbox, so it is ours to remove once read — and nothing ever reads it again.
            .onOpenURL { arrive($0) }
            #if DEBUG
            // The UI tests' files, opened as a tapped file would be.
            .modifier(ReceiveDoorTestFiles { arrive($0) })
            #endif
            .overlay { if readingAudio { ImportProgressOverlay(progress: SongImportProgress(completed: 0, total: 1)) } }
            .modifier(WaitsItsTurn(wanted: wanted, shown: $shown))
            .sheet(item: shown == .preview ? $pending : .constant(nil), onDismiss: playIfAsked) { preview($0) }
            .saveFailedAlert(isPresented: shown == .saveFailed ? $saveFailed : .constant(false), retry: saveWhatLanded)
            .alert("Couldn’t open that file", isPresented: presenting($failure, as: .failure)) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(failure ?? "")
            }
            .alert("Couldn’t open that link", isPresented: presenting($linkFailure, as: .linkFailure)) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(linkFailure ?? "")
            }
            .alert("Added", isPresented: presenting($landed, as: .landed), presenting: landed) { landed in
                buttonToOpen(landed)
                if let added = landed.added {
                    Button("Undo") { takeBack(added) }
                }
                Button("OK", role: .cancel) {}
            } message: { landed in
                Text(landed.words)
            }
            .modifier(SharedSongCover())
    }

    /// What arrived, before any of it is written.
    ///
    /// None of it waits for the plan: what somebody sent is read and kept without it (ADR 0393 D1, 0399). All but a
    /// metronome preset, which is played without it and kept with it, by the preview's own **Add** (ADR 0415 D5).
    @ViewBuilder private func preview(_ arrival: PendingReceive) -> some View {
        switch arrival.practice {
        case let .routine(received):
            ReceivedRoutinePreviewSheet(received: received, contents: arrival.contents,
                                        songTitles: arrival.songTitles) {
                add(received, songTitles: arrival.songTitles)
            }
        case let .exercise(received):
            ReceivedExercisePreviewSheet(received: received) { add(received) }
        case let .song(received):
            let title = arrival.songTitles.first ?? received.displayTitle
            if arrival.ownSongs.isEmpty {
                ReceivedSongPreviewSheet(received: received, title: title) { add(received, as: title) }
            } else {
                ReceivedLoopsSheet(received: received, songs: arrival.ownSongs, separateTitle: title,
                                   onAddTo: addOnto, onAddSeparately: { add(received, as: title) })
            }
        case let .toolkit(received):
            let landing = arrival.toolkit ?? ToolkitLanding(name: received.displayName)
            ReceivedToolkitPreviewSheet(received: received, landing: landing, onPlay: { toPlay = $0 },
                                        onAdd: { add(received, as: landing.name) })
        }
    }

    /// The *Added* alert's **Open**, for a song that landed over another screen (ADR 0273 D3), a routine or an exercise.
    /// Home opens the last two, and asks first about anything the player hasn't saved (ADR 0387 D1).
    @ViewBuilder private func buttonToOpen(_ landed: WhatLanded) -> some View {
        if let song = landed.song {
            Button("Open") {
                // What's playing underneath would go on under the cover, and it can be this very song.
                NowPlayingHub.shared.pauseAll()
                root?.playingShared = song
            }
        }
        if let unit = landed.unit {
            Button("Open") { NotificationRouter.shared.open(unit) }
        }
    }

    private func playIfAsked() {
        defer { toPlay = nil }
        if let toPlay { root?.play(toPlay) }
    }

    /// Offer what arrived, whichever door it came through.
    private func present(_ practice: ReceivedPractice) {
        pending = PendingReceive(practice, in: context)
    }

    /// Read a file and offer what is in it — or say why not.
    private func open(_ url: URL, removingSource: Bool) {
        // Runs whichever way this returns: nothing will ever read an inbox copy again.
        defer { if removingSource { try? FileManager.default.removeItem(at: url) } }
        // Bracketed the way the app's four audio importers already bracket a picked URL. Harmless on
        // an inbox copy, which is inside this app's own container and needs no scope.
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        if url.pathExtension.lowercased() == PracticePack.fileExtension { return openPack(url) }
        if SharedAudio.isAudio(url) { return openAudio(url) }
        // Never read past the largest a practice file can be (ADR 0356): a stranger's file mustn't get
        // to name the allocation.
        let data: Data
        do {
            data = try ReceivedPracticeLimits.contents(of: url)
        } catch let reason as ReceiveFailure {
            failure = reason.message
            return
        } catch {
            failure = "That file couldn’t be read."
            return
        }
        switch ReceivedPracticeBuilder.evaluate(data: data) {
        case let .success(practice):
            present(practice)
        case let .failure(reason):
            failure = reason.message
        }
    }

    /// A pack a build from 1.4 to 1.6.1 sent (ADR 0236 D8): copied into `tmp/` while the file is still in
    /// scope, since a picked URL's scope closes when `open` returns and the zip is read memory-mapped, then
    /// read off the main actor. **Only its `practice.json` is read** (ADR 0355 D5): the audio beside it is
    /// never unpacked, and what it holds lands as a song or routine sent without audio does.
    private func openPack(_ url: URL) {
        let staging = FileManager.default.temporaryDirectory
            .appending(path: "RedMoonInbox", directoryHint: .isDirectory)
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        let copy = staging.appending(path: "received.\(PracticePack.fileExtension)", directoryHint: .notDirectory)
        do {
            try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: url, to: copy)
        } catch {
            try? FileManager.default.removeItem(at: staging)
            failure = "That file couldn’t be read."
            return
        }
        root?.isReading = true
        Task {
            defer { root?.isReading = false }
            let read = await Task.detached { () -> Result<SharedPractice, ReceiveFailure> in
                do {
                    return .success(try PracticePack.read(copy))
                } catch let reason as ReceiveFailure {
                    return .failure(reason)
                } catch {
                    return .failure(.corrupt)
                }
            }.value
            try? FileManager.default.removeItem(at: staging)
            switch read.flatMap(ReceivedPracticeBuilder.evaluate) {
            case let .success(practice):
                present(practice)
            case let .failure(reason):
                failure = reason.message
            }
        }
    }

    /// An audio file shared from another app (ADR 0273): copied into `tmp/` under its own name while
    /// it's still in scope, since the name is the song's title and the inbox copy is removed when `open`
    /// returns, then read and kept off the main actor the way an import is. No preview: the player
    /// chose Red Moon in the share sheet, and that is the yes (D2).
    ///
    /// Then it opens on its waveform if Home can take it, the way **+** opens a single import. If not,
    /// another screen is up or a routine is running, so nothing moves: the alert names the song and
    /// offers **Open**, which shows it over that screen (D3).
    private func openAudio(_ url: URL) {
        let staging = FileManager.default.temporaryDirectory
            .appending(path: "RedMoonInbox", directoryHint: .isDirectory)
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        let copy = staging.appending(path: url.lastPathComponent, directoryHint: .notDirectory)
        do {
            try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: url, to: copy)
        } catch {
            try? FileManager.default.removeItem(at: staging)
            failure = SharedAudio.unreadable
            return
        }
        readingAudio = true
        root?.isReading = true
        Task {
            defer {
                try? FileManager.default.removeItem(at: staging)
                readingAudio = false
                root?.isReading = false
            }
            do {
                let prepared = try await Task.detached { try SongImporter.prepareReceived(from: copy) }.value
                let song = SongImporter.persist(prepared, into: context)
                save {
                    // Home can have a sheet up that it doesn't count, like the one a few songs import with.
                    if arrival.homeCanOpen, root?.isUncovered != false {
                        arrival.open(song)
                    } else {
                        landed = WhatLanded(words: SharedAudio.landed(title: song.title), song: song)
                        haptic(.medium)
                    }
                }
            } catch {
                failure = SharedAudio.unreadable
            }
        }
    }
}

// MARK: - Writing what arrived

private extension PracticeReceiveHost {

    /// Write a routine — one of the places in the receiving path that touch the store.
    ///
    /// The graph comes back uninserted and `HydratedRoutine.insert` knows the one order that works,
    /// so this is a hand-off rather than an assembly.
    ///
    /// With songs (ADR 0236 D6), each is built under the name the preview showed (D5), with its loops and
    /// markers and no audio (ADR 0355 D4), and the routine's blocks are bound to them.
    private func add(_ received: ReceivedRoutine, songTitles: [String]) {
        let landing = ReceivedRoutineBuilder.landing(received, songTitles: songTitles)
        landing.insert(into: context)
        save {
            landed = WhatLanded(words: ReceivedRoutineContents.added(name: received.displayName,
                                                                     songs: landing.songs.count,
                                                                     planIsOff: plan.showsPlanLocks),
                                unit: .routine(landing.routine.uid))
            haptic(.medium)
        }
    }

    /// Write a drill (ADR 0209 D4). One row, and the asymmetry with the routine's three is the point
    /// of having the two functions rather than one that branches inside.
    ///
    /// A drill on a template this build cannot name is still added — its raw value survives into the
    /// model for a build that can read it. (Until ADR 0237 the receive gate refused such a file
    /// outright.)
    private func add(_ received: ReceivedExercise) {
        let landing = ReceivedPracticeBuilder.materialize(received)
        landing.insert(into: context)
        save {
            landed = WhatLanded(words: received.added(planIsOff: plan.showsPlanLocks),
                                unit: .exercise(landing.exercise.uid))
            haptic(.medium)
        }
    }

    /// Land a received song (ADR 0236 D4): its loops and markers under the name the preview showed, and no
    /// audio (ADR 0355 D4). **Open**, on the alert, shows it over whatever screen is up, where Find the
    /// file is waiting, as a shared audio file's alert does (ADR 0273 D3).
    private func add(_ received: ReceivedSong, as title: String) {
        let song = ReceivedSongBuilder.song(from: received, title: title)
        context.insert(song)
        save {
            let words = "“\(title)” is in your songs. Open it and choose your copy of the recording to play it."
            landed = WhatLanded(words: words, song: song)
            haptic(.medium)
        }
    }

    /// Put the picked loops and markers on the player's own song (ADR 0395). Nothing else about it is written.
    private func addOnto(_ mine: OwnSong) {
        let added = ReceivedSongBuilder.add(mine.plan.landing(), to: mine.song, in: context)
        save {
            landed = WhatLanded(words: LoopsOntoSong.addedLine(loops: added.loops.count, markers: added.markers.count,
                                                               title: mine.song.title),
                                song: mine.song, added: added)
            haptic(.medium)
        }
    }

    /// The *Added* alert's **Undo**.
    private func takeBack(_ added: LoopsAdded) {
        onceSaved = nil
        if !ReceivedSongBuilder.takeBack(added, in: context) { saveFailed = true }
    }

    /// Land a chord, a progression, a tab or a metronome preset under the name the preview showed (ADR 0394). One row.
    private func add(_ received: ReceivedToolkitItem, as name: String) {
        context.insert(ReceivedToolkitBuilder.landed(received, named: name))
        save {
            landed = WhatLanded(words: ToolkitCopy.landed(name, on: received.content.shelf))
            haptic(.medium)
        }
    }

    /// Saved rather than left to autosave: Door A can land practice seconds before the player
    /// switches back to the app that sent it, and a receive that has to survive being backgrounded is
    /// not a good candidate for "the context will get to it".
    ///
    /// Nothing says *Added* until it's saved: a failed save says *Couldn’t save* instead (ADR 0318), and **Try again**
    /// says *Added* once it works, with the same way to open what landed or take it back.
    private func save(then say: @escaping () -> Void) {
        onceSaved = say
        saveWhatLanded()
    }

    private func saveWhatLanded() {
        guard context.saveOrLog() else { saveFailed = true; return }
        let say = onceSaved ?? { haptic(.medium) }
        onceSaved = nil
        say()
    }

    /// A `Bool` binding over an optional message, the idiom `LibraryView.importErrorBinding` uses:
    /// the alert clears the message when it is dismissed, so a second failure presents again.
    private func presenting<Message>(_ message: Binding<Message?>, as kind: WaitsItsTurn.Kind) -> Binding<Bool> {
        Binding(get: { shown == kind && message.wrappedValue != nil },
                set: { if !$0 { message.wrappedValue = nil } })
    }
}

extension View {
    /// Install the app-wide receiving door (once, at the root).
    func practiceReceiveHost() -> some View {
        modifier(PracticeReceiveHost())
    }
}

// MARK: - What was tapped outside the app

extension PracticeReceiveHost {
    /// Something was tapped outside the app: a file the system copied into this app's inbox, which is ours to
    /// remove once read, or a practice link (ADR 0392). Anything else is somebody else's address, and is left alone.
    private func arrive(_ url: URL) {
        if url.isFileURL {
            open(url, removingSource: true)
        } else if let door = WidgetDoor(url) {
            WidgetDoors.shared.open(door)   // a widget (ADR 0396), which Home opens
        } else if url.scheme == "https" {
            openLink(url)
        }
    }

    /// Read a link and offer what is in it, or say why not. It holds the same bytes a `.redmoonpractice` does, so
    /// past this point nothing knows which one it was.
    private func openLink(_ url: URL) {
        switch PracticeLink.contents(of: url).flatMap(ReceivedPracticeBuilder.evaluate(data:)) {
        case let .success(practice): present(practice)
        case let .failure(reason): linkFailure = reason.linkMessage
        }
    }
}
