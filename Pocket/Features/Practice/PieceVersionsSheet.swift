import SwiftData
import SwiftUI

/// A loop's piece and its other versions (ADR 0233 D4, ADR 0375): **other ways to play it**. One card per
/// version (`PieceVersionCard`): the one in use first, with a green ✓ and edge, then the rest, newest first,
/// each dated and drawn as the Transcribe card draws it (0375 D1).
///
/// Each card says where it sits on the neck and how it relates to the one in use, from the names alone
/// (`PieceVersionLines`, D2, D3), and offers **Name the notes**, **Play it another way** and **Watch it on the
/// neck**. An earlier one adds **Use this version** and **Delete**: using one swaps it in and keeps the one it
/// takes over from, so switching never loses anything, and the one in use can't be deleted (0233 D4).
///
/// Opened from the Transcribe card (ADR 0374) and from the map's tab sheet. From the map there's no naming,
/// since no loop plays there to name against (0375 D8): `naming` is `nil`. Name the notes and Watch are
/// presented from this sheet's root (ADR 0090), never from a card.
struct PieceVersionsSheet: View {
    let loop: Loop
    let spelling: NoteSpelling
    /// What naming needs, or `nil` from the song map (D8).
    var naming: VersionNaming?
    /// Quiet before naming or Watch plays anything: Active listening finishes any take and stops its loop
    /// (ADR 0225), the map pauses the song (ADR 0254 D6).
    var quiet: () -> Void = {}

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    /// The earlier version *Delete this version?* is about, by its place in the list.
    @State private var deleting: Int?
    @State private var confirmingDelete = false
    /// Name the notes on a version, or on a copy of one (D4, D5).
    @State private var request: NamingRequest?
    /// The request last opened, with how many earlier versions there were then: once it has gone, whether a
    /// copy was kept says which version the all-named banner's Watch opens on.
    @State private var opened: (request: NamingRequest, kept: Int)?
    /// *Watch it on the neck* on a version (D6), from its card or, once Name the notes has gone, from its
    /// all-named banner (ADR 0373 D6).
    @State private var watching: WatchedVersion?
    @State private var watchAfterNaming = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Every count you save, and every other way you play it, is kept here. The song map, "
                         + "its tab and the Journal show the one in use.")
                        .font(.futura(.footnote))
                        .foregroundStyle(PocketColor.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    // As you hear them (ADR 0305 D5), like every other place a piece is shown.
                    if let inUse = loop.heardTranscription {
                        VStack(alignment: .leading, spacing: 6) {
                            card(.inUse, inUse, inUse: inUse)
                            Text("The song map, its tab and the Journal's Pieces show this one.")
                                .font(.futura(.caption))
                                .foregroundStyle(PocketColor.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, 16)
                        }
                        ForEach(Array(loop.heardKeptTranscriptions.enumerated()), id: \.offset) { index, piece in
                            card(.kept(index), piece, inUse: inUse)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .scrollsPastItsButtons()
            .background(PocketColor.background.ignoresSafeArea())
            .navigationTitle("Versions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .sheet(item: $request, onDismiss: namingClosed) { request in
            if let naming {
                NameTheNotesSheet(request: request, loop: loop, player: naming.player, spelling: spelling,
                                  onWatch: { watchAfterNaming = true },
                                  onDone: { naming.counting.finishNaming(request, result: $0, context: modelContext) })
            }
        }
        .sheet(item: $watching) { watched in
            WatchOnNeckSheet(loop: loop, version: watched.version)
        }
    }

    // MARK: - A card (D2, D3)

    private func card(_ version: PieceVersion, _ piece: PieceTranscription,
                      inUse: PieceTranscription) -> some View {
        let tuner = CountTheNotesModel.tunerTuning().openMidi
        let chords = loop.loopType == .chords
        return PieceVersionCard(
            piece: piece, version: version,
            relation: version == .inUse ? nil
                : PieceVersionLines.relation(of: piece, to: inUse, chords: chords, tunerOpenMidi: tuner),
            whereItSits: PieceVersionLines.whereItSits(piece, chords: chords, tunerOpenMidi: tuner),
            date: Self.date(of: piece), chords: chords, spelling: spelling,
            onName: naming == nil ? nil : { name(version) },
            onAnotherWay: naming == nil ? nil : { playAnotherWay(version) },
            onWatch: PieceNeck.canWatch(piece, on: loop) ? { watch(version) } : nil
        ) {
            if case .kept(let index) = version {
                Divider()
                HStack {
                    Button("Use this version") { use(index) }
                        .buttonStyle(.borderlessInSheet)
                        .foregroundStyle(PocketColor.textPrimary)
                        .accessibilityIdentifier("versions.use.\(version.tag)")
                    Spacer(minLength: 12)
                    deleteButton(index)
                        .accessibilityIdentifier("versions.delete.\(version.tag)")
                }
                .font(.futura(.subheadline))
            }
        }
    }

    /// When the piece last changed (0229 D2), or *Undated* for one saved before pieces kept a date.
    static func date(of piece: PieceTranscription) -> String {
        piece.changedAt?.formatted(date: .abbreviated, time: .shortened) ?? "Undated"
    }

    // MARK: - Naming (D4, D5)

    /// Name a version where it is (D4): the one in use, or an earlier one without using it first.
    private func name(_ version: PieceVersion) {
        open(naming?.counting.request(for: version))
    }

    /// *Play it another way* (D5): Name the notes on a copy of the version, on Fret & string. Nothing is
    /// added until Done, so Cancel leaves no copy behind; Done keeps it as the newest earlier version.
    private func playAnotherWay(_ version: PieceVersion) {
        open(naming?.counting.request(for: version, copy: true))
    }

    private func open(_ request: NamingRequest?) {
        guard let request else { return }
        quiet()
        opened = (request, loop.keptTranscriptions.count)
        self.request = request
    }

    /// The naming sheet has gone: silence, as Active listening's own naming does, then Watch if its banner
    /// asked for it (ADR 0373 D6), on the copy if one was kept, else on the version named.
    private func namingClosed() {
        naming?.player.stop()
        guard watchAfterNaming, let opened else { return }
        watchAfterNaming = false
        let copyKept = opened.request.isCopy && loop.keptTranscriptions.count > opened.kept
        watch(copyKept ? .kept(0) : opened.request.version)
    }

    private func watch(_ version: PieceVersion) {
        guard loop.heardPiece(version) != nil else { return }
        quiet()
        watching = WatchedVersion(version: version)
    }

    // MARK: - Use and delete (ADR 0233 D4)

    /// An earlier version's **Delete**, with *Delete this version?* hung on the button itself, not the list:
    /// on iOS 26 the dialog is a popover pointing at the view it hangs from.
    private func deleteButton(_ index: Int) -> some View {
        Button(role: .destructive) {
            deleting = index
            confirmingDelete = true
        } label: { Text("Delete").deleteWords() }
        .buttonStyle(.borderlessInSheet)
        .confirmationDialog("Delete this version?", isPresented: confirming(index), titleVisibility: .visible) {
            Button("Delete", role: .destructive) { delete(index) }
        } message: {
            Text("It's removed from this loop for good. The version in use doesn't change.")
        }
    }

    /// Whether *Delete this version?* is up for this version: one flag, read per button, so only the
    /// button that was tapped presents it.
    private func confirming(_ index: Int) -> Binding<Bool> {
        Binding(get: { confirmingDelete && deleting == index },
                set: { if !$0 { confirmingDelete = false } })
    }

    private func use(_ index: Int) {
        loop.pieceVersions.use(index)
        modelContext.saveOrLog()
        haptic(.success)
    }

    private func delete(_ index: Int) {
        loop.pieceVersions.delete(index)
        modelContext.saveOrLog()
    }
}

/// What Versions needs to name a version (ADR 0375 D4, D5): the visit's count, which makes the request and
/// keeps the result, and its player, which Name the notes plays slices on. Active listening passes it; the
/// song map doesn't (D8).
struct VersionNaming {
    let counting: CountTheNotesModel
    let player: ContinuousLoopPlayer
}

/// A version to watch, for `.sheet(item:)`.
struct WatchedVersion: Identifiable {
    let version: PieceVersion
    var id: String { version.tag }
}

/// **Versions · 3**, the way into `PieceVersionsSheet` (ADR 0233 D4). The count is every version, the one in
/// use included. The Transcribe card shows it once there's a piece, since *Play it another way* starts there
/// (ADR 0375 D7); the map's tab sheet once there's an earlier version.
struct PieceVersionsRow: View {
    let count: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Label("Versions", systemImage: "clock.arrow.circlepath")
                    .foregroundStyle(PocketColor.practice)
                Spacer()
                Text("\(count)")
                    .foregroundStyle(PocketColor.textSecondary)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(PocketColor.textSecondary)
            }
        }
        .accessibilityLabel("Versions, \(count)")
        .accessibilityHint("Shows every version of this piece")
        .accessibilityIdentifier("versions.row")
    }
}
