import SwiftUI

/// Where things sit on the board, for whatever is drawn over it.
enum NeckGeometry {
    /// A dot's cell is 30 points square, 4 apart, on both axes.
    static let cellSize: CGFloat = 30
    static let pitch: CGFloat = 34
    /// The string names' column down the left, and the space between it and the board: what's left of
    /// the width is the board's, which *Watch it on the neck* follows the heard note within (ADR 0254).
    static let namesWidth: CGFloat = 16
    static let namesSpacing: CGFloat = 8
    /// The ✕ column pinned beside the names (ADR 0262 D2), with the space after it: what it takes from the
    /// board's width when it's shown.
    static let pinnedWidth: CGFloat = cellSize + namesSpacing
    /// The largest text on the board. A dot, the names' column and a fret's width don't grow with it, and past this size
    /// every sharp and flat was an ellipsis.
    static let largestText = DynamicTypeSize.xxxLarge

    /// The middle of a spot in the marks' coordinates: fret across, string down, below the headroom.
    static func center(string: Int, fret: Int, headroom: CGFloat) -> CGPoint {
        CGPoint(x: CGFloat(fret) * pitch + cellSize / 2, y: headroom + CGFloat(string) * pitch + cellSize / 2)
    }
}

/// A fret as a scroll target, typed apart from every other integer id on the board.
private struct FretAnchor: Hashable {
    let fret: Int
}

/// The **draw-your-own neck** (ADR 0065), shared since ADR 0227 D3 lifted it out of the scales editor:
/// string letters pinned on the left, then a board of frets 0…`maxFret` that scrolls sideways, so any hand
/// position is reachable without paging a window, with the inlays a real neck marks and a fret-number
/// ruler under it. It draws the grid and nothing else. Each spot is the caller's `cell`, so the exercise
/// editor and Name the notes share one board and keep their own dots.
///
/// When `scrollTarget` changes (and when the board first appears on one), that fret scrolls to the
/// middle, the way selecting a placed note brings it into view.
///
/// `marks` draws over the dots, in the board's own coordinates (`NeckGeometry.center`), for the playing
/// marks Name the notes shows (ADR 0227 D5). `headroom` is the space above the top string they need.
/// `beneath` draws under them, in the same coordinates, for the glow that moves between spots as a note is
/// heard (ADR 0234 D5): a bend gliding to where it lands can't be drawn behind one dot.
///
/// `pinned`, when `showsPinned`, is a spot per string in a column between the names and the board that
/// doesn't scroll, so it's in reach at any fret: the ✕ a string is struck dead with (ADR 0262 D2). The
/// exercise editor's board has none.
///
/// The board is a guitar's neck (ADR 0336 D7, and for *Watch it on the neck* too since ADR 0337 D4): the wood,
/// wires and strings are drawn under the rows (`NeckWood`), with the inlays on the wood, less any beside one of
/// the caller's `dots`. The dot grid it drew before, with an inlay row under it, went when Watch, its last
/// board, moved onto the wood.
struct FretNeckBoard<Cell: View, Marks: View, Beneath: View, Pinned: View>: View {
    /// One name per string, thinnest first, the order the rows are drawn in.
    let stringNames: [String]
    let maxFret: Int
    var scrollTarget: Int?
    var headroom: CGFloat = 0
    var showsPinned = false
    /// The spots the caller draws a dot on, so the wood leaves out an inlay beside one (ADR 0337 D7).
    var dots: Set<NeckSpot> = []
    @ViewBuilder let cell: (_ string: Int, _ fret: Int) -> Cell
    @ViewBuilder let marks: () -> Marks
    @ViewBuilder let beneath: () -> Beneath
    @ViewBuilder let pinned: (_ string: Int) -> Pinned

    var body: some View {
        HStack(alignment: .center, spacing: NeckGeometry.namesSpacing) {
            VStack(spacing: 4) {
                ForEach(stringNames.indices, id: \.self) { row in
                    Text(stringNames[row])
                        .font(.futura(.caption2, weight: .semibold))
                        // A sharp or flat string (*d♯* in Half step down) broke onto two lines in the 16 pt
                        // gutter; it shrinks to fit instead, so the gutter and the board don't move.
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .foregroundStyle(PocketColor.textSecondary)
                        .frame(height: 30)
                }
                Color.clear.frame(width: 1, height: footerHeight)   // aligns labels against the rows under the board
            }
            .padding(.top, headroom)
            .frame(width: NeckGeometry.namesWidth)   // fixed gutter — matches FretboardGrid so the two boards line up
            if showsPinned {
                VStack(spacing: 4) {
                    ForEach(stringNames.indices, id: \.self) { row in pinned(row) }
                    Color.clear.frame(width: 1, height: footerHeight)   // as the names: the rows under the board
                }
                .padding(.top, headroom)
                .frame(width: NeckGeometry.cellSize)
            }
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    VStack(spacing: 4) {
                        VStack(spacing: 4) {
                            ForEach(stringNames.indices, id: \.self) { row in
                                HStack(spacing: 4) {
                                    ForEach(0...maxFret, id: \.self) { fret in
                                        cell(row, fret)
                                    }
                                }
                            }
                        }
                        .padding(.top, headroom)
                        .background(alignment: .topLeading) {
                            beneath().allowsHitTesting(false)
                        }
                        .background {
                            NeckWood(stringCount: stringNames.count, maxFret: maxFret, headroom: headroom, dots: dots)
                        }
                        .overlay(alignment: .topLeading) {
                            marks().allowsHitTesting(false)
                        }
                        fretNumbers
                    }
                }
                .onAppear {
                    if let scrollTarget { proxy.scrollTo(FretAnchor(fret: scrollTarget), anchor: .center) }
                }
                .onChange(of: scrollTarget) { _, fret in
                    guard let fret else { return }
                    withAnimation(.easeInOut(duration: 0.2)) { proxy.scrollTo(FretAnchor(fret: fret), anchor: .center) }
                }
            }
        }
        .dynamicTypeSize(...NeckGeometry.largestText)
    }

    /// What's under the rows, beside the names: the ruler, since the inlays are on the wood.
    private var footerHeight: CGFloat { 16 }

    /// The fret-number ruler under the board — one label per fret across the full neck. Each carries its
    /// fret as a scroll `.id` so the `ScrollViewReader` can bring a fret into view. The id is a
    /// `FretAnchor`, not the bare number: the string rows' `ForEach` ids are small integers too, and
    /// `scrollTo(2)` found the whole G-string row and centred the board instead of fret 2.
    private var fretNumbers: some View {
        HStack(spacing: 4) {
            ForEach(0...maxFret, id: \.self) { fret in
                Text("\(fret)")
                    .font(.futura(.caption2))
                    .foregroundStyle(PocketColor.textSecondary.opacity(0.7))
                    .frame(width: 30)
                    .id(FretAnchor(fret: fret))
            }
        }
        // As tall as the room under the names, whatever the text, or the names slide down beside other strings.
        .frame(height: footerHeight)
    }
}

extension FretNeckBoard where Marks == EmptyView, Beneath == EmptyView, Pinned == EmptyView {
    /// A board with nothing drawn over or under its dots, as the exercise editor uses it.
    init(stringNames: [String], maxFret: Int, scrollTarget: Int?,
         @ViewBuilder cell: @escaping (_ string: Int, _ fret: Int) -> Cell) {
        self.init(stringNames: stringNames, maxFret: maxFret, scrollTarget: scrollTarget, headroom: 0,
                  cell: cell, marks: { EmptyView() }, beneath: { EmptyView() }, pinned: { _ in EmptyView() })
    }
}
