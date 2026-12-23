import SwiftUI

/// The right-hand column on an iPad (ADR 0386): the loops, and the song's tab under them. The tab is built once
/// here, for the panel and for how the two share the column.
struct PracticeSideColumn: View {
    let model: WaveformPracticeModel
    /// Markers and snags are under the transport, so the list is the loops alone (ADR 0382 D4).
    let loopsOnly: Bool
    let width: CGFloat
    /// The tab's lines hold fewer characters the larger the text, so a new size breaks them again.
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Either side of a panel in this column, as `PracticeReference` insets its own.
    private static let inset: CGFloat = 16

    var body: some View {
        let lines = width - 2 * (Self.inset + CollapsiblePanel<EmptyView>.padding) - SongTabLine.insets
        let metrics = SongTabRowView.Metrics(min(typeSize, SongTabPanel.largestText))
        let tab = SongTabLayout.fitting(model.songTab, width: metrics.characters(in: lines))
        SongTabColumn(tabFills: !tab.isEmpty && model.tabOpen) {
            PracticeReference(model: model, loopsOnly: loopsOnly)
            SongTabPanel(model: model, tab: tab)
                .padding(.horizontal, Self.inset)
                .padding(.top, 4)       // the list ends in 12 pt of its own
                .padding(.bottom, 12)
                .opacity(model.isRangeEditing ? 0.25 : 1)
                .disabled(model.isRangeEditing)
                .animation(.easeOut(duration: 0.2), value: model.isRangeEditing)
        }
        .frame(width: width)
    }
}

/// Shares a column between the loops and the tab under them, by `SongPlayerLayout.sideColumn`. A `Layout`, so the
/// list is asked how tall it is rather than measured on screen: nothing is drawn once at the wrong height first.
struct SongTabColumn: Layout {
    /// The tab is open on its lines, so it takes the rest of the column.
    let tabFills: Bool

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let asNeeded = ProposedViewSize(width: bounds.width, height: nil)
        let split = SongPlayerLayout.sideColumn(
            height: bounds.height,
            loops: subviews[0].sizeThatFits(asNeeded).height,
            tab: tabFills ? nil : subviews[1].sizeThatFits(asNeeded).height)
        subviews[0].place(at: bounds.origin, proposal: ProposedViewSize(width: bounds.width, height: split.loops))
        subviews[1].place(at: CGPoint(x: bounds.minX, y: bounds.minY + split.loops),
                          proposal: ProposedViewSize(width: bounds.width, height: split.tab))
    }
}

/// The song's tab beside the player (ADR 0386): what the map's Tab view draws (ADR 0232 D10), following the
/// playhead. Read-only: a tap on a line sends the song there, and writing stays in the map.
///
/// With no notes worked out it's one folded row, *Tab · None*, as Snags says it. Opened, it says where the
/// notes come from and offers **Active listening** on the loop being played. Nothing is ever filled in for the
/// player (ADR 0225, ADR 0235).
struct SongTabPanel: View {
    @Bindable var model: WaveformPracticeModel
    let tab: SongTab

    /// The tab's text stops growing here. A line holds about seven notes at this size, and at the largest it
    /// would hold three: too few to play from.
    static let largestText = DynamicTypeSize.accessibility1

    var body: some View {
        if tab.isEmpty {
            CollapsiblePanel(title: "Tab", summary: "None", expanded: $model.tabHelpOpen) { whereNotesComeFrom }
        } else {
            CollapsiblePanel(title: "Tab", summary: summary, expanded: $model.tabOpen) {
                SongTabLines(model: model, tab: tab)
                    .dynamicTypeSize(...Self.largestText)
            }
        }
    }

    private var summary: String { "From \(tab.loopCount) loop\(tab.loopCount == 1 ? "" : "s")" }

    private var whereNotesComeFrom: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Notes you work out in Active listening show here as tab.")
                .font(.futura(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let loop = model.activeLoop {
                Button { model.listen(to: loop) } label: {
                    Label(LoopRunMode.ear.label, systemImage: "ear")
                        .font(.futura(.subheadline, weight: .medium))
                        .foregroundStyle(PocketColor.journal)
                        .frame(minHeight: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Active listening on \(loop.name)")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// What the tab's lines share while they follow the playhead: the line being played, which each line reads for
/// itself, and the lines all on show. Neither is read by the list's own body, so a new line playing redraws two
/// lines and not the whole tab.
@MainActor
@Observable
final class SongTabReader {
    var now: SongTabFollow.Now?
    @ObservationIgnored var showing: Set<SongTab.Place> = []

    func shows(_ place: SongTab.Place, _ whole: Bool) {
        if whole { showing.insert(place) } else { showing.remove(place) }
    }
}

/// The tab's sections and lines, scrolled to follow the playhead.
private struct SongTabLines: View {
    let model: WaveformPracticeModel
    let tab: SongTab
    @State private var reader = SongTabReader()

    var body: some View {
        let follow = SongTabFollow(tab)
        ScrollViewReader { proxy in
            ScrollView {
                // Not lazy, as on the map: a line has to exist to be scrolled to.
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(tab.sections) { section in
                        VStack(alignment: .leading, spacing: 4) {
                            SongTabSectionName(section: section, reader: reader,
                                               onJump: { model.jump(to: $0, in: follow) })
                            if section.showsRows {
                                ForEach(section.rows) { row in
                                    SongTabLine(row: row, scale: tab.scale, reader: reader,
                                                onJump: { model.jump(to: .row(row.start), in: follow) })
                                        .id(SongTab.Place.row(row.start))
                                }
                            }
                        }
                    }
                }
            }
            .background { SongTabPlayhead(model: model, follow: follow, reader: reader, proxy: proxy) }
        }
        .accessibilityIdentifier("player.tab")
    }
}

/// Owns the tab's reading of the playhead, which moves once a display frame, as `PlayheadWatcher` does for the
/// screen. Draws nothing: it says which line is playing when that changes, and moves the tab when it has to.
private struct SongTabPlayhead: View {
    let model: WaveformPracticeModel
    let follow: SongTabFollow
    let reader: SongTabReader
    let proxy: ScrollViewProxy
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let now = follow.now(at: model.engine.currentTime, loop: model.loopedStretch)
        Color.clear
            .frame(width: 0, height: 0)
            .allowsHitTesting(false)
            .onChange(of: now, initial: true) { _, now in
                reader.now = now
                keepInSight(now)
            }
            // Scrolled away from while it was stopped: back to the line that's about to play.
            .onChange(of: model.engine.isPlaying) { _, isPlaying in
                if isPlaying { keepInSight(now) }
            }
    }

    private func keepInSight(_ now: SongTabFollow.Now?) {
        guard let now else { return }
        // Next turn of the run loop: on the way in, the lines have to be laid out to say which are on show.
        DispatchQueue.main.async {
            guard SongTabFollow.moves(for: now, showing: reader.showing) else { return }
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.3)) {
                proxy.scrollTo(now.top, anchor: .top)
            }
        }
    }
}

/// One line of the tab, marked while it plays: green down its leading edge, as the loop that's playing has in
/// the list above, and a faint wash.
private struct SongTabLine: View {
    let row: SongTab.Row
    let scale: SongMap.Scale
    let reader: SongTabReader
    let onJump: () -> Void

    /// Room for the mark at the leading edge, and past the last bar line.
    private static let leading: CGFloat = 8
    private static let trailing: CGFloat = 4
    static let insets = leading + trailing

    private var place: SongTab.Place { .row(row.start) }
    private var isPlaying: Bool { reader.now?.playing == place }

    var body: some View {
        SongTabRowView(row: row, scale: scale, isOnCard: true)
            .padding(.leading, Self.leading)
            .padding(.trailing, Self.trailing)
            .padding(.vertical, 4)
            .overlay(alignment: .leading) { if isPlaying { SongTabPlayingMark() } }
            .contentShape(Rectangle())
            .onTapGesture(perform: onJump)
            .onWhollyShown { reader.shows(place, $0) }
            .accessibilityAddTraits(.isButton)
            .accessibilityValue(isPlaying ? "Playing" : "")
            .accessibilityHint("Goes to this spot")
    }
}

/// The mark on the line being played. Drawn over the line, not under it: the line's words break its strings with
/// the card's own colour, which would cut holes in a wash behind them.
private struct SongTabPlayingMark: View {
    var body: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 6, style: .continuous).fill(PocketColor.active.opacity(0.10))
            RoundedRectangle(cornerRadius: 1.5).fill(PocketColor.active).frame(width: 3)
        }
        .allowsHitTesting(false)
    }
}

/// A section's name over its lines, and the bars or times it covers. A tap goes to its start. The map's own
/// heading opens the marker, which is writing, and that stays in the map.
private struct SongTabSectionName: View {
    let section: SongTab.Section
    let reader: SongTabReader
    let onJump: (SongTab.Place) -> Void

    /// Its first line, or itself when it has none to show.
    private var place: SongTab.Place { section.showsRows ? .row(section.start) : .heading(section.start) }
    private var isPlaying: Bool { !section.showsRows && reader.now?.playing == place }

    var body: some View {
        if let name = section.heading.name {
            Button { onJump(place) } label: {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(name)
                        .font(.futura(.subheadline, weight: .semibold))
                        .foregroundStyle(PocketColor.textPrimary)
                    if let sameAs = section.sameAs {
                        Label("as \(sameAs.label.isEmpty ? "Section" : sameAs.label)", systemImage: "repeat")
                            .font(.futura(.footnote))
                            .foregroundStyle(PocketColor.textSecondary)
                    }
                    Spacer(minLength: 8)
                    Text(SongMapSectionHeading.range(bars: section.bars, start: section.start, end: section.end))
                        .font(.pocketMono(.caption2))
                        .foregroundStyle(PocketColor.textSecondary)
                }
                .lineLimit(1)
                .padding(.leading, 8)
                .padding(.trailing, 4)
                .padding(.vertical, 4)
                .overlay(alignment: .leading) { if isPlaying { SongTabPlayingMark() } }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onWhollyShown { reader.shows(.heading(section.start), $0) }
            .accessibilityValue(isPlaying ? "Playing" : "")
            .accessibilityHint("Goes to this spot")
            .id(SongTab.Place.heading(section.start))
        }
    }
}

private extension View {
    /// Says when all of this view is inside its scroll view's window, and when it no longer is.
    func onWhollyShown(_ change: @escaping (Bool) -> Void) -> some View {
        onGeometryChange(for: Bool.self) { proxy in
            guard let window = proxy.bounds(of: .scrollView(axis: .vertical)) else { return false }
            return window.minY <= 1 && window.maxY >= proxy.size.height - 1
        } action: { change($0) }
    }
}
