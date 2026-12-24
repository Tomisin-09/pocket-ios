import SwiftData
import SwiftUI

/// **Send this song** (ADR 0236 D4, D7): what goes to another Red Moon, what stays, and who it's from,
/// shown before anything is sent. *Send…*, in the bar, writes the file and opens the share sheet.
///
/// **The audio stays** (ADR 0355 D2), and it heads *Stays with you*: the song's loops, markers and tempo
/// go, and the receiver adds their own copy of the recording. Red Moon never carries one from one player
/// to another (0355 D1).
///
/// The words are about handing your own work to someone (D1): a teacher, a bandmate, your other phone.
/// It never says *share this song*.
///
/// **Link | File** heads it while links are on (ADR 0392), as it does *Send this routine*.
///
/// Presented from Song details' `NavigationStack`, never from the row inside its `Form`: a presentation
/// raised there is lost (`ReferenceLinkEditing`). The share sheet goes through `SharePresenter` for the
/// same reason.
struct SendSongSheet: View {
    let song: Song

    @Query private var profiles: [Profile]
    @Environment(\.dismiss) private var dismiss
    /// What was tapped. Link each time the screen opens, as *Send this routine* does (ADR 0392).
    @State private var chosen = SendWay.link
    /// The song as a link: `nil` when it's too long for one.
    @State private var link: PracticeLinkMessage?
    @State private var preparing = false
    @State private var sent = false
    @State private var failure: String?

    var body: some View {
        NavigationStack {
            Form {
                if PracticeLinkSending.isOn {
                    SendWaySection(title: title, way: way, fitsInALink: link != nil,
                                   note: SendWay.note(.song, chosen: chosen, fitsInALink: link != nil),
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
                    note(senderName == nil
                         ? "No name is sent. Add an artist name in Settings ▸ You to sign what you send."
                         : "They see this name, and it labels their copy if they already have a song "
                           + "with this title.")
                }

                Section("Goes with it") {
                    detail("Loops", "\(song.loops.count)")
                    detail("Markers", "\(song.markers.count)")
                    if let tempo { detail("Tempo and beat grid", tempo) }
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
                    note("They add their own copy of the recording to play it. "
                         + (way == .link
                            ? "Send opens the share sheet, for Messages, Mail or any chat app. They tap the link "
                              + "to open it in Red Moon."
                            : "Send opens the share sheet, for AirDrop, Messages, Mail or Files, and they open "
                              + "it in Red Moon."))
                }
            }
            .scrollContentBackground(.hidden)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle("Send this song")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(sent ? "Done" : "Cancel") { dismiss() }
                }
                // In the bar, as Add is on a receive preview: always in reach, whatever the form's length.
                ToolbarItem(placement: .confirmationAction) {
                    if preparing {
                        ProgressView()
                    } else {
                        Button("Send…", action: send)
                    }
                }
            }
            .alert("Couldn’t send the song", isPresented: Binding(get: { failure != nil },
                                                                  set: { if !$0 { failure = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(failure ?? "")
            }
        }
        .tint(PocketColor.library)
        .onAppear { if PracticeLinkSending.isOn { link = PracticeLinkMessage(payload) } }
    }

    private var title: String { song.title.isEmpty ? "Untitled song" : song.title }

    private var way: SendWay { SendWay.used(chosen: chosen, fitsInALink: link != nil) }

    private var payload: SharedPractice {
        SharedSongBuilder.payload(song, senderName: senderName,
                                  appVersion: SupportDiagnostics.currentAppVersion(bundle: Bundle.main))
    }

    /// What D4 keeps with the sender, in the player's words: the audio first (ADR 0355 D2).
    static let staying = ["The audio file"] + practiceStaying

    /// What stays of the sender's own practice. *Send this routine* has its own list: a routine's words about
    /// itself go with it.
    private static let practiceStaying = [
        "Pieces and tab",
        "Mastery, and the speeds you’ve reached",
        "Takes and journal notes",
        "Your notes, collections and links",
        "When you last practised"
    ]

    /// The artist name as it travels (D7), or `nil`.
    private var senderName: String? { SharedSongBuilder.senderName(profiles.first?.artistName) }

    private var tempo: String? {
        guard let bpm = song.tempoBPM else { return nil }
        return "\(Int(bpm.rounded())) BPM · \(song.beatsPerBar)/\(song.noteValue)"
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

    /// The link, straight to the share sheet, or the file (ADR 0392).
    private func send() {
        if way == .link, let link {
            SharePresenter.present(link)
            sent = true
        } else {
            sendFile()
        }
    }

    /// Write the file off the main actor, then open the share sheet on it: a `.redmoonpractice`, named the
    /// way a routine's or a drill's is, holding the song's record and no audio (ADR 0355 D2).
    private func sendFile() {
        let payload = payload
        let fileName = SharedPracticeFile.fileName(for: song.title, fallback: "song")
        preparing = true
        Task {
            defer { preparing = false }
            do {
                let file = try await Task.detached {
                    try ExportStaging.write(try ArchiveCoding.encode(payload), as: fileName)
                }.value
                SharePresenter.present(file)
                sent = true
            } catch {
                failure = error.localizedDescription
            }
        }
    }
}
