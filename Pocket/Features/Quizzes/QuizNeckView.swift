import SwiftUI

/// A puzzle's neck (ADR 0378 D4, D6): the strings across, the highest on top as everywhere in the app, a
/// run of frets with the nut where the open strings show, and the fingerboard's markers. Notes are dots:
/// the root a square, green the answer, pink the root or the focus, grey a pick or where a move started, an
/// ink ring the same note elsewhere. Strings not in play are crossed out.
///
/// It's a picture with a fixed size, like the app's other necks, so its words don't scale with the text
/// size; VoiceOver reads each note, and each fret that can be tapped.
struct QuizNeckView: View {
    /// A note on the neck, and what VoiceOver says for it.
    struct Dot: Equatable {
        var style: QuizDotStyle
        var square = false
        var text = ""
        /// A ring around it: the note asked about, or the answer's.
        var ring: QuizDotStyle?
        /// Struck through: the fret tapped, when it wasn't the answer.
        var struck = false
        var spoken: String
    }

    /// The neck's sizes: a round's, or the small shape on an answer (`mini`).
    struct Metrics {
        var rowHeight: CGFloat
        var dotSize: CGFloat
        var labelWidth: CGFloat = 18
        var openWidth: CGFloat = 30
        var nutWidth: CGFloat = 3
        var wireWidth: CGFloat = 1.5
        var markSize: CGFloat = 8
        var labelSize: CGFloat = 12
        var dotTextSize: CGFloat?
        /// One width for every string; `nil` grades them, the lowest the thickest.
        var stringWidth: CGFloat?
        var showsNumbers = true

        /// Name the note's and Find the note's: every fret to the 12th.
        static let round = Metrics(rowHeight: 34, dotSize: 24, labelWidth: 16, openWidth: 24)
        /// The options' small neck, its places as dots (ADR 0379 D1).
        static let preview = Metrics(rowHeight: 14, dotSize: 9, labelWidth: 14, openWidth: 16, nutWidth: 2.5,
                                     wireWidth: 1, markSize: 5, labelSize: 9, dotTextSize: 7, stringWidth: 1)

        static let mini = Metrics(rowHeight: 20, dotSize: 19, labelWidth: 14, openWidth: 20, nutWidth: 2.5,
                                  wireWidth: 1, markSize: 6, labelSize: 10, dotTextSize: 9, stringWidth: 1.5,
                                  showsNumbers: false)
    }

    let neck: QuizNeck
    let frets: ClosedRange<Int>
    var metrics: Metrics
    var dots: [NeckSpot: Dot] = [:]
    var muted: Set<Int> = []
    /// The string a tap answers on, lit.
    var hot: Int?
    /// Places lit faintly: where Name the note and Find the note ask (ADR 0379 D1).
    var tinted: Set<NeckSpot> = []
    /// Numbers under the markers' frets only, rather than under every fret.
    var numbersAtMarkers = false
    /// A tap on a fret, where the neck takes one.
    var onTap: ((NeckSpot) -> Void)?

    static let markerFrets: Set<Int> = [3, 5, 7, 9]

    /// The way to an answer on the neck (ADR 0379 D2): each landmark outlined, named by its sharp as the dots
    /// are learned.
    static func landmarks(_ spots: [NeckSpot], on neck: QuizNeck) -> [NeckSpot: Dot] {
        var dots: [NeckSpot: Dot] = [:]
        for spot in spots {
            let name = NoteSpelling.sharps.name(pitchClass: (neck.midi(spot) ?? 0) % 12)
            dots[spot] = Dot(style: .landmark, text: name, spoken: "\(name), on the way")
        }
        return dots
    }

    private var strings: [Int] { Array(neck.strings) }
    private var opensAtNut: Bool { frets.lowerBound == 0 }

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 0) {
                labels
                ForEach(Array(frets), id: \.self) { fret in
                    column(fret).frame(width: width(of: fret))
                        .frame(maxWidth: width(of: fret) == nil ? .infinity : nil)
                }
            }
            .frame(height: metrics.rowHeight * CGFloat(strings.count))
            if metrics.showsNumbers { numbers }
        }
        .accessibilityElement(children: .contain)
    }

    private func width(of fret: Int) -> CGFloat? {
        fret == 0 && opensAtNut ? metrics.openWidth : nil
    }

    // MARK: - The strings' names

    private var labels: some View {
        VStack(spacing: 0) {
            ForEach(strings, id: \.self) { string in
                label(string)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(string == hot ? PocketColor.toolkit.opacity(0.10) : Color.clear)
            }
        }
        .frame(width: metrics.labelWidth)
        .overlay(alignment: .trailing) {
            if !opensAtNut { Rectangle().fill(QuizNeckColor.wire).frame(width: metrics.wireWidth) }
        }
        .accessibilityHidden(true)
    }

    private func label(_ string: Int) -> some View {
        let isMuted = muted.contains(string)
        let isHot = string == hot
        return Text(isMuted ? "×" : QuizCopy.letter(string, on: neck))
            .font(.custom(isHot ? "Futura-Bold" : "Futura-Medium",
                          fixedSize: isMuted ? metrics.labelSize + 5 : metrics.labelSize))
            .foregroundStyle(isMuted ? QuizNeckColor.mutedLabel : (isHot ? PocketColor.toolkit
                                                                          : PocketColor.textSecondary))
    }

    // MARK: - A fret

    private func column(_ fret: Int) -> some View {
        VStack(spacing: 0) {
            ForEach(strings, id: \.self) { string in
                cell(NeckSpot(string: string, fret: fret))
            }
        }
        .background { markers(fret) }
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(fret == 0 ? QuizNeckColor.nut : QuizNeckColor.wire)
                .frame(width: fret == 0 ? metrics.nutWidth : metrics.wireWidth)
        }
    }

    @ViewBuilder private func cell(_ spot: NeckSpot) -> some View {
        let isMuted = muted.contains(spot.string)
        if let onTap, !isMuted {
            Button { onTap(spot) } label: { cellPicture(spot) }
                .buttonStyle(.plain)
                .accessibilityLabel(spoken(spot))
                .accessibilitySortPriority(order(spot))
        } else if let dot = dots[spot] {
            cellPicture(spot)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken(spot, dot))
                .accessibilityAddTraits(.isImage)
                .accessibilitySortPriority(order(spot))
        } else {
            cellPicture(spot).accessibilityHidden(true)
        }
    }

    private func cellPicture(_ spot: NeckSpot) -> some View {
        ZStack {
            Rectangle().fill(tint(spot))
            Rectangle()
                .fill(muted.contains(spot.string) ? QuizNeckColor.mutedString : QuizNeckColor.string)
                .frame(height: stringWidth(spot.string))
            if let dot = dots[spot] {
                QuizNeckDot(dot: dot, size: metrics.dotSize, textSize: metrics.dotTextSize)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: metrics.rowHeight)
        .contentShape(Rectangle())
    }

    private func tint(_ spot: NeckSpot) -> Color {
        if spot.string == hot { return PocketColor.toolkit.opacity(0.10) }
        if tinted.contains(spot) { return PocketColor.toolkit.opacity(0.07) }
        return .clear
    }

    private func stringWidth(_ string: Int) -> CGFloat {
        if let width = metrics.stringWidth { return width }
        let graded: [CGFloat] = [1, 1.3, 1.6, 2, 2.4, 2.8]
        // A bass's strings are the guitar's four lowest.
        let index = string + (graded.count - strings.count)
        return graded.indices.contains(index) ? graded[index] : 2
    }

    /// Read string by string, high to low, along each from the nut.
    private func order(_ spot: NeckSpot) -> Double { Double(10_000 - spot.string * 100 - spot.fret) }

    private func spoken(_ spot: NeckSpot, _ dot: Dot? = nil) -> String {
        let place = "\(QuizCopy.string(spot.string, on: neck)) string, \(spot.fret == 0 ? "open" : "fret \(spot.fret)")"
        guard let dot = dot ?? dots[spot] else { return place }
        return "\(place): \(dot.spoken)"
    }

    // MARK: - Markers and numbers

    /// One marker at 3, 5, 7 and 9 between the middle strings, two at 12, each a string pair further out,
    /// as a fingerboard has them. A marker steps aside where a note would cover part of it (D4).
    private func markers(_ fret: Int) -> some View {
        let middle = strings.count / 2
        let places = fret == 12 ? [middle - 1, middle + 1] : (Self.markerFrets.contains(fret) ? [middle] : [])
        return GeometryReader { geometry in
            ForEach(places.filter { !isCovered(fret: fret, between: $0) }, id: \.self) { boundary in
                Circle()
                    .fill(QuizNeckColor.marker)
                    .frame(width: metrics.markSize, height: metrics.markSize)
                    .position(x: geometry.size.width / 2, y: CGFloat(boundary) * metrics.rowHeight)
            }
        }
    }

    /// Whether a note on either string beside the marker would reach it.
    private func isCovered(fret: Int, between boundary: Int) -> Bool {
        [boundary - 1, boundary].contains { row in
            guard strings.indices.contains(row), let dot = dots[NeckSpot(string: strings[row], fret: fret)] else {
                return false
            }
            return QuizNeckDot.reach(of: dot, size: metrics.dotSize) + metrics.markSize / 2 > metrics.rowHeight / 2
        }
    }

    private var numbers: some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: metrics.labelWidth)
            ForEach(Array(frets), id: \.self) { fret in
                Text(number(fret))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(PocketColor.textSecondary)
                    .frame(width: width(of: fret))
                    .frame(maxWidth: width(of: fret) == nil ? .infinity : nil)
            }
        }
        .frame(height: 18)
        .accessibilityHidden(true)
    }

    private func number(_ fret: Int) -> String {
        guard fret > 0 else { return "" }
        return !numbersAtMarkers || Self.markerFrets.contains(fret) || fret == 12 ? "\(fret)" : ""
    }
}

/// What a dot on a quiz's neck is (ADR 0378 D4): colour is its status.
enum QuizDotStyle: Equatable {
    /// Pink: the root, or the note asked about.
    case focus
    /// Green: the answer.
    case answer
    /// White: a note of the shape.
    case note
    /// Pink outline: a note the way to the answer starts from, or passes (ADR 0379 D2).
    case landmark
    /// Grey: a pick that was wrong, or where a move started.
    case pick
    /// Ink outline: the same note somewhere else on the neck (ADR 0379 D4).
    case another
}

/// The neck's lines and markers, from the ink so they hold in both appearances.
enum QuizNeckColor {
    static let string = PocketColor.ink.opacity(0.43)
    static let mutedString = PocketColor.ink.opacity(0.18)
    static let wire = PocketColor.ink.opacity(0.23)
    static let nut = PocketColor.ink.opacity(0.54)
    static let marker = PocketColor.ink.opacity(0.36)
    static let mutedLabel = PocketColor.ink.opacity(0.5)
}
