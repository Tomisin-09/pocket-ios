import SwiftUI

/// The iPad's two columns (ADR 0382 D4), from `SongPlayerLayout.columnsFromWidth` of the player's own width:
/// the header across the top, the cockpit on the left, and the loops on the right with the song's tab under them
/// (`PracticeSideColumn`, ADR 0386), at `SongPlayerLayout.listWidth`. The waveform is what widens; the list stays
/// about a phone's width.
///
/// **The transport sits straight under the overview, and markers and snags go under it** (Tomisin, on the
/// iPad, 2026-12-22). The waveform keeps its proportions, so with the transport pinned to the bottom an
/// 11-inch iPad on its side had about 150 pt empty between the two. Markers and snags take what the cockpit
/// leaves, at least `SongPlayerLayout.listsMinimumHeight`, which the waveform gives way to. In a window too
/// short for that they stay under the loops, as on the phone (`SongPlayerLayout.listsUnderTransport`).
struct PracticeColumns: View {
    @Bindable var model: WaveformPracticeModel
    let playerSize: CGSize
    let waveform: WaveformHeight
    @Environment(\.dynamicTypeSize) private var textSize

    private var rows: CockpitRoom {
        CockpitRoom(width: SongPlayerLayout.cockpitWidth(playerWidth: playerSize.width), height: playerSize.height,
                    text: textSize)
    }
    private var listsUnder: Bool { SongPlayerLayout.listsUnderTransport(playerHeight: playerSize.height) }
    private var listsSideBySide: Bool { SongPlayerLayout.listsSideBySide(playerWidth: playerSize.width) }

    var body: some View {
        VStack(spacing: 0) {
            SongPlayerHeader(model: model)
                .dynamicTypeSize(...rows.largestText)
                .padding(.horizontal, SongPlayerLayout.cockpitPadding)
                .padding(.top, 4)
                .padding(.bottom, 12)
            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    PracticeCockpit(model: model, waveform: waveform, rows: rows) { EmptyView() }
                        .padding(.horizontal, SongPlayerLayout.cockpitPadding)
                        .padding(.bottom, listsUnder ? 0 : 12)   // under it, the lists' own top inset
                        // Sized after the lists' minimum and before the rest of their height: short of room,
                        // the waveform is what gives way.
                        .layoutPriority(1)
                    if listsUnder {
                        PracticeMarkersAndSnags(model: model, sideBySide: listsSideBySide)
                            .frame(minHeight: SongPlayerLayout.listsMinimumHeight)
                    } else {
                        Spacer(minLength: 0)
                    }
                }
                Rectangle()
                    .fill(PocketColor.surfaceSubtle)
                    .frame(width: 1)
                PracticeSideColumn(model: model, loopsOnly: listsUnder,
                                   width: SongPlayerLayout.listWidth(playerWidth: playerSize.width))
            }
        }
    }
}

/// Markers and snags under an iPad's transport (ADR 0382 D4): side by side where each gets
/// `SongPlayerLayout.listsPanelMinimumWidth`, markers over snags where they don't. Each is open while it holds
/// something, since here an open panel pushes nothing down, the reason snags fold in the list (ADR 0202 D2).
/// Empty, it says *None*: its how-to would fill the little height there is. A first marker opens it.
struct PracticeMarkersAndSnags: View {
    @Bindable var model: WaveformPracticeModel
    let sideBySide: Bool

    private var markersOpen: Binding<Bool> {
        Binding(get: { model.markersOpenUnderTransport ?? !model.markers.isEmpty },
                set: { model.markersOpenUnderTransport = $0 })
    }

    private var snagsOpen: Binding<Bool> {
        Binding(get: { model.snagsOpenUnderTransport ?? !model.snagsByTime.isEmpty },
                set: { model.snagsOpenUnderTransport = $0 })
    }

    var body: some View {
        VStack(spacing: 0) {
            // Pinned outside the scroll view, as the list pins it (ADR 0125).
            if model.markerSelection.isActive {
                MarkerSelectionBar(model: model)
                    .padding(.horizontal, SongPlayerLayout.cockpitPadding)
                    .padding(.top, 16)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            ScrollView {
                let panels = sideBySide ? AnyLayout(HStackLayout(alignment: .top, spacing: 16))
                                        : AnyLayout(VStackLayout(spacing: 16))
                panels {
                    PracticeMarkersPanel(model: model, expanded: markersOpen)
                    PracticeSnagsPanel(model: model, expanded: snagsOpen)
                }
                .padding(.horizontal, SongPlayerLayout.cockpitPadding)
                .padding(.top, 16)
                .padding(.bottom, 12)
            }
            // A row's hold tip (ADR 0244) shows only while the row is inside what this shows.
            .gestureHintViewport()
        }
        .dimsWhileEndsMove(model)
    }
}
