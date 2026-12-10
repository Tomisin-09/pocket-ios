import SwiftData
import SwiftUI

/// **Send this routine** (ADR 0236 D6, D7): who it's from, whether its songs go with it, what goes and
/// what stays, shown before anything is sent. *Send…*, in the bar, writes a `.redmoonpractice` and opens
/// the share sheet. With *Include the songs* on, each song goes with its loops and markers and **without
/// its audio** (ADR 0355 D3), which heads *Stays with you*.
///
/// Only for a routine with a song or loop block; one without goes straight to the share sheet, as it
/// always has (`RoutineDetailView+Share`). The words are about handing your own work to someone (D1): a
/// lesson to a student, a set to a bandmate. It never says *share*.
struct SendRoutineSheet: View {
    let routine: Routine

    @Query private var profiles: [Profile]
    @Environment(\.dismiss) private var dismiss
    /// *Include the songs*: on by default, since this screen only opens on a routine that plays some.
    @State private var includeSongs = true
    @State private var preparing = false
    @State private var sent = false
    @State private var failure: String?

    var body: some View {
        NavigationStack {
            Form {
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
                    Text(title)
                } footer: {
                    note(senderName == nil
                         ? "No name is sent. Add an artist name in Settings ▸ You to sign what you send."
                         : "They see this name, and it labels their copy of a song they already have.")
                }

                Section {
                    Toggle(isOn: $includeSongs) {
                        Text("Include the songs").font(.futura(.body)).foregroundStyle(PocketColor.textPrimary)
                    }
                    .listRowBackground(PocketColor.background)
                } footer: {
                    note(switchNote)
                }

                if includeSongs { songsSection }

                Section("Goes with it") {
                    detail("Blocks", "\(routine.items.count)")
                    detail("Exercises", "\(exerciseCount)")
                }

                Section {
                    ForEach(Self.staying, id: \.self) { line in
                        Text(line)
                            .font(.futura(.body))
                            .foregroundStyle(PocketColor.textPrimary)
                            .listRowBackground(PocketColor.background)
                    }
                } header: {
                    Text("Stays with you")
                } footer: {
                    note("Send opens the share sheet, for AirDrop, Messages, Mail or Files, and they open it "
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
    }

    // MARK: - The songs

    /// What stays with the sender: every song's audio first (ADR 0355 D3), then their own practice.
    static let staying = ["The songs’ audio files"] + SendSongSheet.practiceStaying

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

    /// Write the file off the main actor, then open the share sheet on it: the routine's JSON, with its
    /// songs' records when they go, and no audio either way (ADR 0355 D3).
    private func send() {
        let payload = SharedPracticeBuilder.routine(
            routine, appVersion: SupportDiagnostics.currentAppVersion(bundle: Bundle.main),
            senderName: senderName, songs: includeSongs ? played : [])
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
