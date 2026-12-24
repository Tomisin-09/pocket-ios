import SwiftUI

/// What a shared routine holds, shown **before** it lands (ADR 0188 D9).
///
/// The alternative is to import and then report, which delivers the same information after the point
/// where the player could have said no. That matters more on this door than on any other surface in
/// the app: the file was written by somebody else, on a device this one knows nothing about, and the
/// two things a player most wants to know — is this the routine I was sent, and what won't work here
/// — are both answerable before a single row is written.
///
/// **It lists the blocks themselves** (ADR 0393 D2), read off the landing the host has already made, so the
/// list shown here and the routine that lands cannot disagree. It's the same with and without the plan.
struct ReceivedRoutinePreviewSheet: View {
    let received: ReceivedRoutine
    /// Its blocks and its length, as they'll land.
    let contents: ReceivedRoutineContents
    /// What each song that came with it will be called here (ADR 0236 D5), in `received.songs`' order.
    var songTitles: [String] = []
    /// Write it. The sheet doesn't own the store — the host does, because tap-to-open can arrive with
    /// no screen of the app's own on top.
    let onAdd: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                blocksSection
                if !received.songs.isEmpty { songsSection }
                if !received.routine.notes.isEmpty { notesSection }
                provenanceSection
            }
            .scrollContentBackground(.hidden)
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle("Add this routine?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        onAdd()
                        dismiss()
                    }
                    .tint(PocketColor.practice)
                }
            }
        }
    }

    /// The name, how much there is, and every block in the order it's played.
    private var blocksSection: some View {
        Section {
            ForEach(Array(contents.lines.enumerated()), id: \.element.id) { index, line in
                RoutineBlockLineRow(line: line, number: index + 1)
                    .listRowBackground(PocketColor.background)
            }
        } header: {
            VStack(alignment: .leading, spacing: 4) {
                Text(received.displayName)
                    .font(.futura(.title3, weight: .semibold))
                    .foregroundStyle(PocketColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(contents.sizeLine)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            // The sender's words, so never in the capitals an older iOS gives a header.
            .textCase(nil)
            .padding(.bottom, 6)
        } footer: {
            // Only when there is something to say. A routine of exercise and rest blocks crosses whole.
            if contents.hasNotSent {
                note("Where a block says “not on this device”, its song wasn’t sent. The block keeps its place "
                     + "and is skipped when the routine plays.")
            }
        }
    }

    /// The songs that came with it (ADR 0236 D6), each under the name it lands with, and a line for any
    /// that lands as a copy beside a song the library already has.
    private var songsSection: some View {
        Section {
            ForEach(Array(received.songs.enumerated()), id: \.offset) { index, song in
                songRow(song, title: songTitles.indices.contains(index) ? songTitles[index] : song.displayTitle)
                    .listRowBackground(PocketColor.background)
            }
        } header: {
            Text("Songs")
        } footer: {
            note(received.songs.count == 1
                 ? "It comes with its loops and markers. Choose your own copy of the recording to play it."
                 : "They come with their loops and markers. Choose your own copy of each recording to play them.")
        }
    }

    private func note(_ words: String) -> some View {
        Text(words).font(.futura(.footnote)).foregroundStyle(PocketColor.textSecondary)
    }

    private func songRow(_ song: ReceivedSong, title: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.futura(.body))
                    .foregroundStyle(PocketColor.textPrimary)
                Spacer(minLength: 12)
                Text(song.record.loops.count == 1 ? "1 loop" : "\(song.record.loops.count) loops")
                    .font(.futura(.subheadline).monospacedDigit())
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize()
            }
            if !song.record.artist.isEmpty {
                Text(song.record.artist)
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
            }
            if title != song.displayTitle {
                Text("You have a song called \(song.displayTitle). This one goes beside it.")
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        }
    }

    private var notesSection: some View {
        Section("Notes") {
            Text(received.routine.notes)
                .font(.futura(.body))
                .foregroundStyle(PocketColor.textPrimary)
                .listRowBackground(PocketColor.background)
        }
    }

    /// *The sender gave their name as Ade.* (ADR 0236 D7, ADR 0356 D4): the name is the file's word, not a fact, and
    /// reads as one.
    private var provenanceSection: some View {
        Section {
            Text(ReceivedProvenance.shortLine(senderName: received.senderName, appVersion: received.appVersion,
                                              exportedAt: received.exportedAt)
                 + " Adding it makes your own copy. Nothing in your library is changed or replaced.")
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                .listRowBackground(Color.clear)
        }
    }
}

#Preview("Received routine — with a block that stays behind") {
    // Built through the real record makers on uninserted models, so the preview shows the shapes the
    // door actually produces rather than a hand-written literal that can drift from them.
    let drill = Exercise(name: "Spider Walk")
    let song = Song.sample()
    let routine = Routine(name: "Tuesday warm-up")
    routine.notes = "Slow hands first. Don’t chase the tempo."
    routine.items = [RoutineItem.item(drill, order: 0), RoutineItem.rest(order: 1),
                     RoutineItem.item(song.loops[0], order: 2)]
    let payload = SharedPracticeBuilder.routine(routine, appVersion: "1.7 (16)", senderName: "Ade")
    let received = try? ReceivedRoutineBuilder.received(payload).get()
    return Group {
        if let received {
            ReceivedRoutinePreviewSheet(
                received: received,
                contents: ReceivedRoutineContents(ReceivedRoutineBuilder.landing(received, songTitles: [])),
                onAdd: {})
        }
    }
    .preferredColorScheme(.dark)
}
