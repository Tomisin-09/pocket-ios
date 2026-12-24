import SwiftData
import SwiftUI

/// **Send this routine** (ADR 0236 D6, D7): who it's from, whether its songs go with it, what goes and
/// what stays, shown before anything is sent. *Send…*, in the bar, writes a `.redmoonpractice` and opens
/// the share sheet. With *Include the songs* on, each song goes with its loops and markers and **without
/// its audio** (ADR 0355 D3), which heads *Stays with you*.
///
/// **Link | File** heads it while links are on (ADR 0392): the routine packed inside an address, or the file. A
/// routine with no songs comes here too then, for that choice, and without the songs' rows; with links off it goes
/// straight to the share sheet, as it always has (`RoutineDetailView+Share`). The words are about handing your own
/// work to someone (D1): a lesson to a student, a set to a bandmate. It never says *share*.
struct SendRoutineSheet: View {
    let routine: Routine

    @Query private var profiles: [Profile]
    @Environment(\.dismiss) private var dismiss
    /// *Include the songs*: on by default, and only shown for a routine that plays some.
    @State private var includeSongs = true
    /// What was tapped. Link each time the screen opens, rather than whatever was used last (ADR 0392).
    @State private var chosen = SendWay.link
    /// The routine as it would go now, as a link: `nil` when it's too long for one.
    @State private var link: PracticeLinkMessage?
    /// Too long with its songs, short enough without them.
    @State private var fitsWithoutSongs = false
    @State private var preparing = false
    @State private var sent = false
    @State private var failure: String?

    var body: some View {
        NavigationStack {
            Form {
                if PracticeLinkSending.isOn {
                    SendWaySection(title: title, way: way, fitsInALink: link != nil,
                                   note: SendWay.note(.routine, chosen: chosen, fitsInALink: link != nil,
                                                      fitsWithoutSongs: fitsWithoutSongs),
                                   choose: { chosen = $0 })
                }

                Section {
                    LabeledContent {
                        Text(senderName ?? "No artist name")
                            .font(.futura(.body))
                            .foregroundStyle(senderName == nil ? PocketColor.textSecondary : PocketColor.textPrimary)
                    } label: {
                        Text("Sent as").font(.futura(.body)).foregroundStyle(PocketColor.textPrimary)
                    }
                    .listRowBackground(PocketColor.background)
                } header: {
                    if !PracticeLinkSending.isOn { Text(title) }
                } footer: {
                    note(nameNote)
                }

                if !played.isEmpty {
                    Section {
                        Toggle(isOn: $includeSongs) {
                            Text("Include the songs").font(.futura(.body)).foregroundStyle(PocketColor.textPrimary)
                        }
                        .listRowBackground(PocketColor.background)
                    } footer: {
                        note(switchNote)
                    }

                    if includeSongs { songsSection }
                }

                Section {
                    detail("Blocks", "\(routine.items.count)")
                    detail("Exercises", "\(exerciseCount)")
                } header: {
                    Text("Goes with it")
                } footer: {
                    if let line = Self.going(with: routine) { note(line) }
                }

                Section {
                    ForEach(Self.staying(songs: !played.isEmpty), id: \.self) { line in
                        Text(line)
                            .font(.futura(.body))
                            .foregroundStyle(PocketColor.textPrimary)
                            .listRowBackground(PocketColor.background)
                    }
                } header: {
                    Text("Stays with you")
                } footer: {
                    note(way == .link
                         ? "Send opens the share sheet, for Messages, Mail or any chat app. They tap the link to "
                           + "open it in Red Moon."
                         : "Send opens the share sheet, for AirDrop, Messages, Mail or Files, and they open it "
                           + "in Red Moon.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle("Send this routine")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(sent ? "Done" : "Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if preparing {
                        ProgressView()
                    } else {
                        Button("Send…", action: send)
                    }
                }
            }
            .alert("Couldn’t send the routine", isPresented: Binding(get: { failure != nil },
                                                                     set: { if !$0 { failure = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(failure ?? "")
            }
        }
        .tint(PocketColor.practice)
        .onChange(of: includeSongs, initial: true) { pack() }
    }

    // MARK: - What goes, and what stays

    /// What goes that somebody might not expect to: the tempo they practise each exercise at (ADR 0398 D3), and anything
    /// they wrote about the routine or an exercise, which under their own fields is called a note to yourself. One you
    /// play your own way has no tempo, and nor has a round of puzzles.
    static func going(with routine: Routine) -> String? {
        let exercises = routine.items.compactMap(\.exercise)
        let hasTempos = exercises.contains { $0.template != .freeform && $0.template != .quiz }
        let hasDescriptions = !routine.notes.isEmpty || exercises.contains { !$0.notes.isEmpty }
        return switch (hasTempos, hasDescriptions) {
        case (true, true):
            "Each exercise goes with your tempo for it, as a place to start. Its description goes too, and so does the "
                + "routine’s."
        case (true, false): "Each exercise goes with your tempo for it, as a place to start."
        case (false, true): "Its description goes with it, and so does each exercise’s."
        case (false, false): nil
        }
    }

    /// What stays with the sender: every song's audio first (ADR 0355 D3), then their own practice. **Not "your
    /// notes"**, which *Send this song* can say and this can't: the routine's description goes, and each
    /// exercise's (ADR 0188 D4). Nor *the speeds you've reached*, since each exercise's tempo goes too.
    static func staying(songs: Bool) -> [String] {
        (songs ? ["The songs’ audio files", "Their pieces and tab, and your notes on them"] : [])
            + ["Mastery, and your progress",
               "Takes and journal notes",
               "Your folders, collections and links",
               "When you last practised"]
    }

    // MARK: - The songs

    /// Every song a block plays, in the order the sitting reaches them. All of them go when the switch is
    /// on: a song goes as its record, so none needs Red Moon's copy of its audio (ADR 0355 D3).
    private var played: [Song] { SharedPracticeBuilder.songsPlayed(by: routine) }

    @ViewBuilder
    private var songsSection: some View {
        Section {
            ForEach(played, id: \.sourceID) { song in
                LabeledContent {
                    Text(song.loops.count == 1 ? "1 loop" : "\(song.loops.count) loops")
                        .font(.pocketMono(.body))
                        .foregroundStyle(PocketColor.textSecondary)
                } label: {
                    Text(song.title.isEmpty ? "Untitled song" : song.title)
                        .font(.futura(.body))
                        .foregroundStyle(PocketColor.textPrimary)
                }
                .listRowBackground(PocketColor.background)
            }
        } header: {
            Text("Songs")
        }
    }

    /// What the switch does, in a line: what goes with each song, or what happens to their blocks.
    private var switchNote: String {
        guard includeSongs else {
            return "Its song and loop blocks arrive named, in their place, for them to point at their own songs."
        }
        return "Each song goes with its loops and markers, ready to practise, and without its audio: they "
            + "add their own copy of each recording."
    }

    // MARK: - Rows

    private var title: String {
        let name = routine.name.trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? "Practice routine" : name
    }

    /// The artist name as it travels (D7), or `nil`.
    private var senderName: String? { SharedSongBuilder.senderName(profiles.first?.artistName) }

    private var nameNote: String {
        guard senderName != nil else {
            return "No name is sent. Add an artist name in Settings ▸ You to sign what you send."
        }
        return played.isEmpty ? "They see this name."
            : "They see this name, and it labels their copy of a song they already have."
    }

    private var exerciseCount: Int {
        Set(routine.items.compactMap(\.exercise?.uid)).count
    }

    private func detail(_ label: String, _ value: String) -> some View {
        LabeledContent {
            Text(value).font(.pocketMono(.body)).foregroundStyle(PocketColor.textSecondary)
        } label: {
            Text(label).font(.futura(.body)).foregroundStyle(PocketColor.textPrimary)
        }
        .listRowBackground(PocketColor.background)
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.futura(.footnote)).foregroundStyle(PocketColor.textSecondary)
    }

    // MARK: - Sending

    private var way: SendWay { SendWay.used(chosen: chosen, fitsInALink: link != nil) }

    private func payload(songs: [Song]) -> SharedPractice {
        SharedPracticeBuilder.routine(
            routine, appVersion: SupportDiagnostics.currentAppVersion(bundle: Bundle.main),
            senderName: senderName, songs: songs)
    }

    /// Pack the routine as it would go now, to know whether it fits in a link. Milliseconds, so there's no
    /// spinner: nothing here reads a file or the store.
    private func pack() {
        guard PracticeLinkSending.isOn else { return }
        link = PracticeLinkMessage(payload(songs: includeSongs ? played : []))
        fitsWithoutSongs = link == nil && includeSongs && !played.isEmpty
            && PracticeLinkMessage(payload(songs: [])) != nil
    }

    /// The link, straight to the share sheet, or the file (ADR 0392).
    private func send() {
        if way == .link, let link {
            SharePresenter.present(link)
            sent = true
        } else {
            sendFile()
        }
    }

    /// Write the file off the main actor, then open the share sheet on it: the routine's JSON, with its
    /// songs' records when they go, and no audio either way (ADR 0355 D3).
    private func sendFile() {
        let payload = payload(songs: includeSongs ? played : [])
        let fileName = SharedPracticeFile.fileName(for: routine.name)
        preparing = true
        Task {
            defer { preparing = false }
            do {
                let url = try await Task.detached {
                    try ExportStaging.write(try ArchiveCoding.encode(payload), as: fileName)
                }.value
                SharePresenter.present(url)
                sent = true
            } catch {
                failure = error.localizedDescription
            }
        }
    }
}
