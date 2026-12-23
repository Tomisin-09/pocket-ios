import SwiftUI

/// What a run screen measures to lay itself out on an iPad (ADR 0382 D4), through `RunScreenLayout` and `RunPanes`:
/// its own size, the height it shows between its navigation bar (or the routine's strip) and its transport, and
/// the heights of what the step chart and the tempo share that with. On a phone it comes to the phone's 96 pt
/// chart and one column.
struct RunScreenMeasure: Equatable {
    /// The whole screen, transport and side pane and all.
    var screen = RunScreenSize()
    var shown: CGFloat = 0
    /// In two panes, the height of what stands over the tempo: the shape card, and the band's chord card.
    var above: CGFloat = 0
    /// The whole column with the step chart in it, and in two panes the chart by itself.
    private var column = Laid()
    private var chart = Laid()

    /// Something laid out with the step chart in it: its height, and the bars the chart had.
    private struct Laid: Equatable {
        var height: CGFloat = 0
        var bars: CGFloat = 0
    }

    /// The two panes, on a screen that has them. In a routine the player has decided, from its own size: the list
    /// of its blocks stands beside this screen, which is only as wide as what's left (`RoutineRunContext.panes`).
    func panes(in routine: RoutineRunContext?, at typeSize: DynamicTypeSize,
               hasShape: Bool, hasChordCard: Bool = false) -> RunPanes? {
        guard var panes = routine == nil ? screen.panes(at: typeSize) : routine?.panes else { return nil }
        if shown > 0 { panes.shown = shown }
        panes.above = hasShape ? above : 0
        panes.hasChordCard = hasChordCard
        return panes
    }

    /// The bars' height, the phone's until the chart has been laid out. `panes` is what `panes(in:)` says, which
    /// in a routine this screen can't tell from its own size.
    func bars(in panes: RunPanes?) -> CGFloat {
        if let panes {
            return RunScreenLayout.panes.stairsHeight(screen: panes.size,
                                                      room: Self.room(shown: panes.lowerHeight, chart))
        }
        let own = RunScreenLayout(screen: screen.size, bottomInset: screen.bottomInset)
        return (own == .phone ? .phone : RunScreenLayout.wide)
            .stairsHeight(screen: screen.size, room: Self.room(shown: shown, column))
    }

    private static func room(shown: CGFloat, _ laid: Laid) -> CGFloat {
        laid.height > 0 ? RunScreenLayout.stairsRoom(shown: shown, content: laid.height, bars: laid.bars) : 0
    }

    /// The column measured `height` tall, with the chart in it at the bars it has now: those it was laid out with.
    mutating func laidOut(column height: CGFloat) {
        column = Laid(height: height, bars: bars(in: nil))
    }

    /// In two panes, the chart measured `height` tall with its words.
    mutating func laidOut(chart height: CGFloat, in panes: RunPanes) {
        chart = Laid(height: height, bars: bars(in: panes))
    }
}

/// A run screen's size, and what it leaves out at the bottom: the home indicator, or the keyboard while it's up.
struct RunScreenSize: Equatable {
    var size: CGSize = .zero
    var bottomInset: CGFloat = 0

    /// The two panes on a screen this size, or `nil` for one column. The accessibility text sizes keep one column
    /// on any iPad: the right pane is about 400 pt wide, which holds a word or two a line at the largest, and in
    /// the routine's list the blocks' names came out as an ellipsis.
    func panes(at typeSize: DynamicTypeSize) -> RunPanes? {
        typeSize.isAccessibilitySize ? nil : RunPanes(screen: size, bottomInset: bottomInset)
    }
}

extension View {
    /// Reads the size of a run screen, or the routine player's, for `RunScreenLayout`. Read, not laid out.
    func onRunScreenSize(_ action: @escaping (RunScreenSize) -> Void) -> some View {
        onGeometryChange(for: RunScreenSize.self) { proxy in
            RunScreenSize(size: proxy.size, bottomInset: proxy.safeAreaInsets.bottom)
        } action: { action($0) }
    }

    /// A run screen's content, in one column or in the left pane of two: the sizes its shape and tempo are drawn
    /// at, its padding, and its height for the step chart. The sizes are set here, inside the scroll view, so the
    /// screen's sheets keep a phone's.
    func runScreenContent(in panes: RunPanes?, measure: Binding<RunScreenMeasure>, hasChart: Bool) -> some View {
        environment(\.runShapeSize, panes?.shape ?? RunShapeSize())
            .environment(\.runReadoutSize, panes?.readout ?? RunReadoutSize())
            .padding([.horizontal, .top], RunPanes.margin)
            .padding(.bottom, panes == nil ? RunPanes.margin : RunPanes.contentBottom)
            // With the chart in it, the room the chart has; without, it says nothing about the chart.
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                if hasChart, panes == nil { measure.wrappedValue.laidOut(column: height) }
            }
    }

    /// The step chart where it stands under the drill: in one column at its own height, in two panes in the middle
    /// of the room under the shape's card.
    func runScreenChart(in panes: RunPanes?, measure: Binding<RunScreenMeasure>) -> some View {
        onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
            if let panes { measure.wrappedValue.laidOut(chart: height, in: panes) }
        }
        .frame(minHeight: panes?.lowerHeight)
    }

    /// The right pane beside a run screen, and the screen's own size. Goes on outside the transport, which then
    /// stands under the left pane alone, and with nothing in `side` it is the screen as it was.
    ///
    /// In two panes the keyboard moves nothing: the only field is in a sheet, which makes its own room.
    func runScreenSide<Side: View>(in panes: RunPanes?, measure: Binding<RunScreenMeasure>,
                                   @ViewBuilder side: () -> Side) -> some View {
        safeAreaInset(edge: .trailing, spacing: 0, content: side)
            .onRunScreenSize { measure.wrappedValue.screen = $0 }
            .ignoresSafeArea(.keyboard, edges: panes == nil ? [] : .bottom)
    }
}
