import SwiftData
import SwiftUI

/// **Send this chord**, **Send this progression** or **Send this tab** (ADR 0394 D4): what goes to another Red Moon,
/// and who it's from, shown before anything is sent (ADR 0236 D7). *Send…*, in the bar, opens the share sheet.
///
/// Presented from the root of the screen it was asked for on, never from a row or a menu: a sheet raised there loses
/// its write on iOS 18.
struct SendToolkitSheet: View {
    let item: SentToolkitItem

    @Query private var profiles: [Profile]
    @Environment(\.dismiss) private var dismiss
    @AppStorage(AppSettings.Key.accidentalPreference) private var accidentalRaw = NoteSpelling.default.rawValue
    /// What was tapped. Link each time the screen opens, as *Send this routine* does (ADR 0392).
    @State private var chosen = SendWay.link
    /// It as a link: `nil` when it's too long for one.
    @State private var link: PracticeLinkMessage?
    @State private var preparing = false
    @State private var sent = false
    @State private var failure: String?

    var body: some View {
        NavigationStack {
            Form {
                if PracticeLinkSending.isOn {
                    SendWaySection(title: item.displayName, way: way, fitsInALink: link != nil,
                                   note: SendWay.note(item.content.way, chosen: chosen, fitsInALink: link != nil),
                                   choose: { chosen = $0 })
                }

                Section {
                    Text(ToolkitCopy.what(item.content, preference: spelling))
                        .font(.futura(.body))
                        .foregroundStyle(PocketColor.textPrimary)
                        .listRowBackground(PocketColor.background)
                    LabeledContent {
                        Text(senderName ?? "No artist name")
                            .font(.futura(.body))
                            .foregroundStyle(senderName == nil ? PocketColor.textSecondary : PocketColor.textPrimary)
                    } label: {
                        Text("Sent as").font(.futura(.body)).foregroundStyle(PocketColor.textPrimary)
                    }
                    .listRowBackground(PocketColor.background)
                } header: {
                    // As it's written: iOS 18 puts a header in capitals, and Am7 in capitals is another chord.
                    if !PracticeLinkSending.isOn { Text(item.displayName).textCase(nil) }
                } footer: {
                    note(ToolkitCopy.sentAs(item.content.kind, senderName: senderName))
                }

                Section {
                } footer: {
                    note(ToolkitCopy.whatHappens(way))
                }
            }
            .scrollContentBackground(.hidden)
            .background(PocketColor.background.ignoresSafeArea())
            .sheetTitle(ToolkitCopy.sendTitle(item.content.kind))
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
            .alert(ToolkitCopy.couldNotSend(item.content.kind),
                   isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(failure ?? "")
            }
        }
        .tint(PocketColor.toolkit)
        .onAppear { if PracticeLinkSending.isOn { link = PracticeLinkMessage(payload) } }
    }

    private var spelling: NoteSpelling { NoteSpelling(rawValue: accidentalRaw) ?? .default }

    private var way: SendWay { SendWay.used(chosen: chosen, fitsInALink: link != nil) }

    /// The artist name as it travels (ADR 0236 D7), or `nil`.
    private var senderName: String? { SharedSongBuilder.senderName(profiles.first?.artistName) }

    private var payload: SharedPractice {
        var payload = item.payload
        payload.senderName = senderName
        return payload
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

    /// As it's called, signs and all: E♭ in a file called *E* is another chord. A routine's own namer keeps letters and
    /// numbers only.
    nonisolated static func fileName(for name: String) -> String {
        ExportStaging.fileName(stem: name, fileExtension: "redmoonpractice")
    }

    /// Write the file off the main actor, then open the share sheet on it: a `.redmoonpractice`, as a song's is.
    private func sendFile() {
        let payload = payload
        let fileName = Self.fileName(for: item.displayName)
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

/// **Send this progression…**, on a progression's own screen (ADR 0394 D4). It sends the chords on screen, saved or
/// not, as *Practice as triads* above it takes them. The sheet is the screen's: one raised from a row loses its write
/// on iOS 18.
struct SendProgressionSection: View {
    let draft: ProgressionDraft
    @Binding var sending: SentToolkitItem?

    var body: some View {
        Section {
            Button("Send this progression…", systemImage: "square.and.arrow.up") {
                sending = SharedToolkitBuilder.item(SavedProgression(draft))
            }
            .disabled(!ToolkitContent.progression(payload).canBeSent)
            .accessibilityIdentifier("progression.builder.send")
        }
    }

    private var payload: SavedProgressionPayload { SavedProgressionPayload(steps: draft.steps, tonic: draft.tonic) }
}
