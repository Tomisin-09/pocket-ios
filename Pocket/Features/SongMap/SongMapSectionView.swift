import SwiftUI

/// One section of the song map (ADR 0232 D6): its heading, which opens the marker that starts it, or picks the
/// section while picking (ADR 0308 D1), and its rows.
struct SongMapSectionView: View {
    let section: SongMap.Section
    let map: SongMap
    let loops: [UUID: Loop]
    let actions: SongMapActions
    /// Pieces just reached from a row of the Tab view (D10), drawn heavier for a moment.
    let highlighted: Set<UUID>
    /// The pieces picked (ADR 0308 D1), while picking. `nil` otherwise.
    var selected: Set<UUID>?
    /// *Watch it on the neck* for this section (ADR 0289): the heading's eye and its hold menu, or `nil` behind
    /// the gate.
    var onWatch: (() -> Void)?

    var body: some View {
        // A section with no pieces has nothing to pick.
        let holds = !SongMapPicking.pieces(in: section, of: map).isEmpty
        VStack(alignment: .leading, spacing: 14) {
            SongMapSectionHeading(heading: section.heading, bars: section.bars, start: section.start,
                                  end: section.end, sameAs: section.sameAs, openMarker: actions.openMarker,
                                  showSection: actions.showSection, onWatch: selected == nil ? onWatch : nil,
                                  mark: selected.map { SongMapPicking.mark(of: section, picked: $0, in: map) },
                                  onPick: holds ? { actions.pickSection(section) } : nil)
            ForEach(section.rows) { row in
                SongMapRowView(row: row, map: map, loops: loops, actions: actions, highlighted: highlighted,
                               selected: selected)
                    .id(SongMapAnchor.row(row.start))
            }
        }
        .id(SongMapAnchor.section(section.start))
    }
}

/// Where the Tab view scrolls the board to, and where *as Verse 1* goes. Typed, so a row's start time
/// can't be mistaken for another view's id that happens to be the same number.
enum SongMapAnchor: Hashable {
    case row(TimeInterval)
    case section(TimeInterval)
}

/// A section's heading, on the board and in the Tab view alike: the marker's label, which opens the
/// marker (D6), *as Verse 1* when it repeats an earlier section (D8), and the bars or times it covers.
struct SongMapSectionHeading: View {
    let heading: SongMap.SectionHeading
    let bars: ClosedRange<Int>?
    let start: TimeInterval
    let end: TimeInterval
    let sameAs: SongMap.SectionRef?
    let openMarker: (UUID) -> Void
    /// Go to the section this one repeats.
    let showSection: (TimeInterval) -> Void
    /// *Watch it on the neck* for the section (ADR 0289): the eye beside its bars (ADR 0310 D1), and its hold
    /// menu. The Tab view passes none.
    var onWatch: (() -> Void)?
    /// While picking (ADR 0308 D1), how much of the section is picked; `nil` otherwise, and in the Tab view.
    var mark: SongMapPicking.Mark?
    /// Pick every piece in the section (ADR 0308 D1): a tap on the name while picking, *Pick this section*
    /// from its hold menu before. `nil` for a section with no pieces, and in the Tab view.
    var onPick: (() -> Void)?

    var body: some View {
        switch heading {
        case .none:
            EmptyView()
        case .start:
            if let mark, let onPick {
                headingRow(pickButton("Start", mark: mark, action: onPick), name: "Start")
            } else {
                headingRow(Text("Start").foregroundStyle(PocketColor.textSecondary), name: "Start")
            }
        case .marker(let uid, _):
            let name = heading.name ?? "Section"
            if let mark, let onPick {
                headingRow(pickButton(name, mark: mark, action: onPick), name: name)
            } else {
                headingRow(Button { openMarker(uid) } label: {
                    Text(name).foregroundStyle(PocketColor.textPrimary)
                }
                .buttonStyle(.plain)
                .disabled(mark != nil)
                .accessibilityHint("Opens the marker that starts this section"), name: name)
            }
        }
    }

    /// The name while picking (ADR 0308 D1): a filled check when all of the section is picked, a dash when
    /// some is, an empty circle when none is. A tap picks it all, or lets it all go.
    private func pickButton(_ name: String, mark: SongMapPicking.Mark, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: Self.symbol(mark))
                    .foregroundStyle(mark == .empty ? PocketColor.textSecondary : PocketColor.practice)
                Text(name).foregroundStyle(PocketColor.textPrimary)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityValue(Self.spoken(mark))
        .accessibilityHint(mark == .all ? "Lets every piece in it go" : "Picks every piece in it")
        .accessibilityAddTraits(mark == .all ? .isSelected : [])
    }

    nonisolated static func symbol(_ mark: SongMapPicking.Mark) -> String {
        switch mark {
        case .all: "checkmark.circle.fill"
        case .part: "minus.circle.fill"
        case .empty: "circle"
        }
    }

    private static func spoken(_ mark: SongMapPicking.Mark) -> String {
        switch mark {
        case .all: "All picked"
        case .part: "Some picked"
        case .empty: "None picked"
        }
    }

    @ViewBuilder private func headingRow(_ title: some View, name: String) -> some View {
        let row = HStack(alignment: .firstTextBaseline, spacing: 10) {
            title.font(.futura(.headline))
            if let sameAs { repeatLink(sameAs) }
            Spacer(minLength: 8)
            // The section's own door (ADR 0310 D1), in sight rather than behind a hold, and before the bars so
            // every section's bars keep one right edge. Not while picking, when a tap on the name picks.
            if mark == nil, let onWatch { watchButton(name, action: onWatch) }
            Text(Self.range(bars: bars, start: start, end: end))
                .font(.pocketMono(.caption))
                .foregroundStyle(PocketColor.textSecondary)
        }
        // The name's hold menu (ADR 0308 D1): straight to the sheet for the section, or start picking with it
        // picked. None while picking, when a tap on the name picks.
        if mark == nil, onWatch != nil || onPick != nil {
            row.contextMenu {
                if let onWatch {
                    Button(action: onWatch) {
                        Label(WatchOnNeckSheet.title, systemImage: WatchOnNeckSheet.symbol)
                    }
                }
                if let onPick {
                    Button(action: onPick) { Label("Pick this section", systemImage: "checkmark.circle") }
                }
            }
        } else {
            row
        }
    }

    /// The eye before the bars: *Watch it on the neck* for this section, one tap (ADR 0310 D1). Its tap area
    /// runs wider than the glyph, mostly to the left, so it reaches 44pt without pushing the bars along.
    private func watchButton(_ name: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: WatchOnNeckSheet.symbol)
                .font(.futura(.subheadline, weight: .semibold))
                .foregroundStyle(PocketColor.practice)
                .frame(width: 44, height: 32, alignment: .trailing)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.trailing, -4)
        .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 5 }
        .accessibilityLabel("Watch \(name) on the neck")
        .accessibilityIdentifier("map.section.watch")
    }

    /// *as Verse 1*: a chart's way of writing a repeat, drawn as a label rather than copied pieces (D8).
    private func repeatLink(_ sameAs: SongMap.SectionRef) -> some View {
        let name = sameAs.label.isEmpty ? "Section" : sameAs.label
        return Button { showSection(sameAs.start) } label: {
            Label("as \(name)", systemImage: "repeat")
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
                .lineLimit(1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Same as \(name)")
        .accessibilityHint("Goes to \(name)")
    }

    /// *Bars 5–12*, or *0:23–0:45* when the map is in seconds.
    nonisolated static func range(bars: ClosedRange<Int>?, start: TimeInterval, end: TimeInterval) -> String {
        if let bars {
            return bars.count == 1 ? "Bar \(bars.lowerBound)" : "Bars \(bars.lowerBound)–\(bars.upperBound)"
        }
        return "\(timecode(start))–\(timecode(end))"
    }
}

/// One row of the board (ADR 0232 D2): a ruler of bar lines or time marks, with the pins of markers
/// that don't start a section, then the chords lanes over the notes lanes.
struct SongMapRowView: View {
    let row: SongMap.Row
    let map: SongMap
    let loops: [UUID: Loop]
    let actions: SongMapActions
    let highlighted: Set<UUID>
    /// The pieces picked to put together (D11), while picking: only pieces and their repeats answer a tap
    /// then. `nil` otherwise.
    var selected: Set<UUID>?

    static let labelWidth: CGFloat = 50
    /// Numbers along the top, pins along the bottom pointing into the lanes, so a pin on a bar line
    /// never covers the bar's number.
    static let rulerHeight: CGFloat = 26
    private static let pinHeight: CGFloat = 10
    static let laneHeight: CGFloat = 46
    static let spacing: CGFloat = 4

    private var height: CGFloat {
        Self.rulerHeight + CGFloat(row.lanes.count) * (Self.laneHeight + Self.spacing)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            labels
            GeometryReader { geo in
                let width = geo.size.width * row.widthFraction
                VStack(alignment: .leading, spacing: Self.spacing) {
                    ruler(width: width)
                    ForEach(row.lanes) { lane in
                        laneView(lane, width: width)
                    }
                }
            }
        }
        .frame(height: height)
    }

    private var labels: some View {
        VStack(alignment: .leading, spacing: Self.spacing) {
            Text(map.scale == .bars ? "Bar" : "Time")
                .frame(height: Self.rulerHeight, alignment: .topLeading)
            ForEach(row.lanes) { lane in
                Text(lane.index == 0 ? SongMapStyle.name(lane.layer) : "")
                    .frame(height: Self.laneHeight, alignment: .leading)
            }
        }
        .font(.futura(.caption2))
        .foregroundStyle(PocketColor.textSecondary)
        .frame(width: Self.labelWidth, alignment: .leading)
        .accessibilityHidden(true)
    }

    // MARK: - Ruler

    private func ruler(width: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(row.ticks, id: \.time) { tick in
                Text(tick.bar.map(String.init) ?? timecode(tick.time))
                    .font(.pocketMono(.caption2))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize()
                    .offset(x: xPos(tick.time, width) + 2)
            }
            ForEach(row.pins) { pin in
                Button { actions.openMarker(pin.uid) } label: {
                    PinShape()
                        .fill(PocketColor.marker)
                        .frame(width: 11, height: Self.pinHeight)
                        .frame(width: 28, height: Self.rulerHeight, alignment: .bottom)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(selected != nil)
                .offset(x: xPos(pin.time, width) - 14)
                .accessibilityLabel("Marker, \(pin.label)")
                .accessibilityHint("Opens the marker")
            }
        }
        .frame(width: width, height: Self.rulerHeight, alignment: .topLeading)
    }

    // MARK: - Lanes

    private func laneView(_ lane: SongMap.Lane, width: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 7).fill(PocketColor.surfaceSubtle)
            ForEach(row.ticks.dropFirst(), id: \.time) { tick in
                Rectangle()
                    .fill(PocketColor.surfaceBorder)
                    .frame(width: 1, height: Self.laneHeight - 8)
                    .offset(x: xPos(tick.time, width), y: 4)
            }
            ForEach(lane.gaps) { gap in
                gapView(gap, width: width)
            }
            ForEach(lane.bands) { band in
                if let piece = map.pieces[band.uid] {
                    let start = xPos(band.start, width), end = xPos(band.end, width)
                    SongMapBandView(band: band, piece: piece, width: max(end - start, 6),
                                    height: Self.laneHeight - 6, selected: selected?.contains(band.uid),
                                    onView: { tap(band.uid) }, menu: menu(piece))
                        .offset(x: start, y: 3)
                }
            }
            ForEach(lane.placements) { placement in
                if let piece = map.pieces[placement.uid] {
                    let start = xPos(placement.start, width), end = xPos(placement.end, width)
                    SongMapPieceView(piece: piece, placement: placement, loop: loops[placement.uid],
                                     width: max(end - start, 6), height: Self.laneHeight - 6,
                                     highlighted: highlighted.contains(placement.uid),
                                     selected: selected?.contains(placement.uid),
                                     onView: { tap(placement.uid) }, menu: menu(piece))
                        .offset(x: start, y: 3)
                }
            }
        }
        .frame(width: width, height: Self.laneHeight, alignment: .topLeading)
    }

    /// A tap on a piece or its repeats: its tab, or picking it while pieces are being put together (D11).
    private func tap(_ uid: UUID) {
        if selected == nil { actions.view(uid) } else { actions.toggle(uid) }
    }

    /// A piece's hold menu, the same on the piece and on its repeats.
    /// A copy still as the map made it (ADR 0310 D5) also offers a shift by a beat, with bars, and Remove copy,
    /// unless the waveform is playing it.
    private func menu(_ piece: SongMap.Piece) -> SongMapPieceMenu {
        let uid = piece.uid
        let theMaps = loops[uid].map { SongMapCopy.isTheMaps(SongMapWriter.standing(of: $0)) } ?? false
        return SongMapPieceMenu(modes: loops[uid].map(SongMapPieceSheet.modes(for:)) ?? [],
                                repeats: SongMapRepeatOptions(piece: piece, in: map, set: actions.setRepeats),
                                onCopy: piece.canCopy ? { actions.copy(uid) } : nil,
                                onPick: { actions.pick(uid) },
                                onView: { actions.view(uid) }, onOpen: { actions.open(uid, $0) },
                                onShift: theMaps && map.grid != nil ? { actions.shift(uid, $0) } : nil,
                                onRemove: theMaps && actions.heldLoop != uid ? { actions.removeCopy(uid) } : nil)
    }

    /// A stretch of the lane with nothing on it (D9): tapping it offers *Make a piece here*, or a copy of one
    /// already counted (D16). A faint + marks where it starts, so an empty board says what it's for.
    private func gapView(_ gap: SongMap.Gap, width: CGFloat) -> some View {
        let from = max(gap.start, row.start), upTo = min(gap.end, row.end)
        let start = xPos(from, width), span = max(xPos(upTo, width) - start, 0)
        return Button { actions.makePiece(gap) } label: {
            ZStack(alignment: .leading) {
                Color.clear
                if gap.start >= row.start - SongMapLayout.tolerance, span >= 30 {
                    Image(systemName: "plus")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(PocketColor.textSecondary.opacity(0.6))
                        .padding(.leading, 8)
                }
            }
            .frame(width: span, height: Self.laneHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(selected != nil)
        .offset(x: start)
        .accessibilityLabel("No \(gap.layer.name.lowercased()) piece here")
        .accessibilityHint("Offers to make a piece here")
    }

    private func xPos(_ time: TimeInterval, _ width: CGFloat) -> CGFloat {
        CGFloat(row.position(of: time)) * width
    }
}

/// A marker's pin, pointing down at its place, as on the waveform.
private struct PinShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}
