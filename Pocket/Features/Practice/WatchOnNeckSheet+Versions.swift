import SwiftUI

// A loop's versions in *Watch it on the neck* (ADR 0375 D6): which one is shown, the line that says so, and
// the pills that switch between them while it plays.

extension WatchOnNeckSheet {

    /// What the neck and the chips draw and follow: one version's run, and what's read from it once. A loop's
    /// sheet swaps it when a pill is picked (ADR 0375 D6); the song map's picks keep the one they open with.
    struct Shown {
        let run: SectionWatch.Run
        let labels: [PieceLabel?]
        let openMidi: [Int]
        let tuningLabel: String
        let lick: Set<NeckSpot>
        /// How many taps are placed on the neck, which the stopped sheet says.
        let onTheNeck: Int

        /// On the main actor, where the tuner's tuning is read.
        @MainActor
        init(_ run: SectionWatch.Run) {
            let tuner = CountTheNotesModel.tunerTuning()
            self.run = run
            labels = run.labels
            openMidi = run.openMidi ?? tuner.openMidi
            tuningLabel = run.tuningLabel ?? tuner.label
            lick = PieceNeck.spots(of: labels)
            onTheNeck = labels.filter { $0?.isOnTheNeck ?? false }.count
        }

        /// A loop's version, as you hear it.
        @MainActor
        init(_ loop: Loop, _ version: PieceVersion) {
            self.init(SectionWatch.run(of: loop.heardPiece(version), id: loop.uid, name: loop.name))
        }

        /// The fret the board opens centred on: the middle of the lick.
        var centre: Int? { PieceNeck.span(of: labels).map { PieceNeck.centre(of: $0) } }
    }

    /// One pill over the neck: a version Watch can open on.
    struct VersionPill: Identifiable {
        let version: PieceVersion
        /// *Frets 5–8*, or *8 notes, frets 3–5* for a different count (`PieceVersionLines.pill`).
        let words: String
        /// When it last changed, for VoiceOver: two versions can sit on the same frets.
        let date: String
        var id: String { version.tag }
    }

    /// The pills (D6): every version with a note on the neck, in Versions' order, the one in use first, or
    /// none when there's only one to watch.
    static func pills(for loop: Loop) -> [VersionPill] {
        let inUseCount = loop.transcription?.count
        let chords = loop.loopType == .chords
        let order = [PieceVersion.inUse] + loop.keptTranscriptions.indices.map(PieceVersion.kept)
        let pills = order.compactMap { version -> VersionPill? in
            guard let piece = loop.heardPiece(version), PieceNeck.canWatch(piece, on: loop),
                  let words = PieceVersionLines.pill(piece, inUseCount: inUseCount, chords: chords) else { return nil }
            return VersionPill(version: version, words: words, date: PieceVersionsSheet.date(of: piece))
        }
        return pills.count > 1 ? pills : []
    }

    /// The line under the loop's name when it has more than one version (D6, mine): ✓ *In use*, or how this
    /// one relates to it, then where it sits.
    struct VersionLine: Equatable {
        let lead: String
        let inUse: Bool
        let rest: String
    }

    /// That line, or `nil` for a loop with one version, where it would say nothing.
    static func versionLine(_ loop: Loop, _ version: PieceVersion) -> VersionLine? {
        guard !loop.keptTranscriptions.isEmpty, let piece = loop.heardPiece(version) else { return nil }
        let tuner = CountTheNotesModel.tunerTuning().openMidi
        let chords = loop.loopType == .chords
        let rest = PieceVersionLines.whereItSits(piece, chords: chords, tunerOpenMidi: tuner)
        guard version != .inUse, let inUse = loop.heardTranscription else {
            return VersionLine(lead: "In use", inUse: true, rest: rest)
        }
        let relation = PieceVersionLines.relation(of: piece, to: inUse, chords: chords, tunerOpenMidi: tuner)
        return VersionLine(lead: relation, inUse: false, rest: rest)
    }
}

/// Which version Watch shows (ADR 0375 D6): the line saying so, and the pills that switch it. Its own view so
/// the sheet's body stays the sheet's.
struct WatchVersionPicker: View {
    let loop: Loop
    @Binding var chosen: PieceVersion

    var body: some View {
        let pills = WatchOnNeckSheet.pills(for: loop)
        VStack(alignment: .leading, spacing: 8) {
            if let line = WatchOnNeckSheet.versionLine(loop, chosen) {
                text(of: line)
                    .font(.futura(.footnote))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("watch.version.line")
            }
            if !pills.isEmpty {
                FlowLayout(spacing: 6) {
                    ForEach(pills) { pill in
                        ToggleChip(isOn: pill.version == chosen) {
                            chosen = pill.version
                        } content: {
                            HStack(spacing: 4) {
                                if pill.version == .inUse { Image(systemName: "checkmark.circle.fill") }
                                Text(pill.words)
                            }
                            .font(.futura(.footnote, weight: .semibold))
                        }
                        .accessibilityLabel(([pill.version == .inUse ? "In use" : nil, pill.words, pill.date]
                            as [String?]).compactMap(\.self).joined(separator: ", "))
                        .accessibilityIdentifier("watch.version.\(pill.version.tag)")
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Versions")
            }
        }
    }

    /// *✓ In use* in green, or the relation, bold, then where it sits.
    private func text(of line: WatchOnNeckSheet.VersionLine) -> Text {
        let lead = Text(line.inUse ? "✓ \(line.lead)" : line.lead)
            .fontWeight(.bold)
            .foregroundStyle(line.inUse ? PocketColor.confirmText : PocketColor.textPrimary)
        return Text("\(lead) · \(line.rest)")
    }
}
