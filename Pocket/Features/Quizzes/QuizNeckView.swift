import SwiftUI

/// A puzzle's neck (ADR 0378 D4, D6): the strings across, the highest on top as everywhere in the app, a
/// run of frets with the nut where the open strings show, and the fingerboard's markers. Notes are dots:
/// the root a square, green the answer, pink the root or the focus, grey a pick or where a move started, an
/// ink ring the same note elsewhere. Strings not in play are crossed out.
///
/// Where a tap is the answer, the neck is `answering` (ADR 0404 D2): pressing lights the fret under a bubble
/// that names it, sliding corrects it, and lifting answers. On a page that scrolls a slide is the scroll's, so there
/// it's a plain tap. `light` shows where the answer can be.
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
        /// A chord's own, for its root in a key (ADR 0418), over the style's.
        var colour: Color?
        var spoken: String
    }

    /// A tap that answers.
    struct Answering {
        /// The place a finger on a fret means: on one string, that fret of the string asked, wherever on the
        /// neck the finger is. `nil` where there's nothing to choose.
        let aim: (NeckSpot) -> NeckSpot?
        let choose: (NeckSpot) -> Void
    }

    let neck: QuizNeck
    let frets: ClosedRange<Int>
    let metrics: Metrics
    var dots: [NeckSpot: Dot] = [:]
    /// Lines from a note to the same one an octave up, in Find the note's guide (ADR 0418).
    var octaves: [GuideNote.Octave] = []
    var muted: Set<Int> = []
    /// Where the answer can be. Nothing is lit where that's everything shown.
    var light: QuizNeckLight?
    /// A tap on a fret, where the neck takes one and it answers nothing.
    var onTap: ((NeckSpot) -> Void)?
    var answering: Answering?

    /// A finger on the neck: the fret it means, and the one it's on, which can be another string's.
    private struct Press: Equatable {
        let means: NeckSpot
        let isOn: NeckSpot
    }

    @GestureState private var press: Press?
    @Environment(\.quizNeckRoom) private var room
    @Environment(\.quizTallestRow) private var tallestRow
    @Environment(\.quizPageScrolls) private var pageScrolls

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

    var strings: [Int] { Array(neck.strings) }
    var opensAtNut: Bool { frets.lowerBound == 0 }

    /// The strings' height: the metrics', less where the page needs the room, or on a short window what fits it.
    var rowHeight: CGFloat {
        guard let room else { return min(metrics.rowHeight, tallestRow ?? metrics.rowHeight) }
        let strings = room - (metrics.showsNumbers ? Self.numbersGap + Self.numbersHeight : 0)
        return min(Metrics.tallestRow, max(metrics.dotSize, (strings / CGFloat(self.strings.count)).rounded(.down)))
    }

    /// A dot's size: the metrics', and never more than its string has.
    var dotSize: CGFloat { min(metrics.dotSize, rowHeight - 1) }

    private static let numbersGap: CGFloat = 4
    private static let numbersHeight: CGFloat = 18

    var body: some View {
        VStack(spacing: Self.numbersGap) {
            GeometryReader { geometry in
                strings(on: QuizNeckGrid(strings: strings.count, frets: frets, labelWidth: metrics.labelWidth,
                                         openWidth: metrics.openWidth, size: geometry.size))
            }
            .frame(height: rowHeight * CGFloat(strings.count))
            if metrics.showsNumbers { numbers }
        }
        .accessibilityElement(children: .contain)
    }

    private func strings(on grid: QuizNeckGrid) -> some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in draw(grid, pressed: press?.means, in: &context) }
                .accessibilityHidden(true)
            names
            ForEach(strings, id: \.self) { string in
                ForEach(Array(frets), id: \.self) { fret in
                    let spot = NeckSpot(string: string, fret: fret)
                    let frame = grid.frame(of: spot)
                    cell(spot)
                        .frame(width: frame.width, height: frame.height)
                        .position(x: frame.midX, y: frame.midY)
                        // Over the ring of a note beside it, which on a narrow neck would cover its name.
                        .zIndex(dots[spot].map { $0.ring == nil } == true ? 1 : 0)
                }
            }
        }
        .contentShape(Rectangle().inset(by: answering == nil ? 0 : -QuizNeckGrid.slack))
        .gesture(pageScrolls ? nil : answering.map { pressing($0, on: grid) })
        .gesture(pageScrolls ? answering.map { tapping($0, on: grid) } : nil)
        .overlay(alignment: .topLeading) {
            if let press { bubble(press, on: grid) }
        }
    }

    // MARK: - Pressing (ADR 0404 D2)

    /// The fret lights as it's pressed, follows a slide, and answers as the finger lifts, which `QuizNeckGrid.lift`
    /// settles. The drag starts at no distance, so the page never scrolls from here.
    private func pressing(_ answering: Answering, on grid: QuizNeckGrid) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($press) { touch, press, _ in
                press = grid.spot(at: touch.location).flatMap { spot in
                    answering.aim(spot).map { Press(means: $0, isOn: spot) }
                }
            }
            .onEnded { touch in
                lift(answering, grid.lift(from: touch.startLocation, at: touch.location, aim: answering.aim))
            }
    }

    private func tapping(_ answering: Answering, on grid: QuizNeckGrid) -> some Gesture {
        SpatialTapGesture().onEnded { touch in
            lift(answering, grid.lift(from: touch.location, at: touch.location, aim: answering.aim))
        }
    }

    private func lift(_ answering: Answering, _ finger: QuizNeckGrid.Lift) {
        switch finger {
        case .answers(let spot): answering.choose(spot)
        case .plays(let spot): onTap?(spot)
        case .nothing: break
        }
    }

    /// Which fret the finger means, clear above it, and above the finger where that's on a higher string.
    private func bubble(_ press: Press, on grid: QuizNeckGrid) -> some View {
        let frame = grid.frame(of: press.means)
        let top = min(frame.minY, grid.frame(of: press.isOn).minY)
        let height: CGFloat = 37, edge: CGFloat = 44
        return Text(QuizCopy.pressed(press.means.fret))
            .font(.custom("Futura-Bold", fixedSize: 19))
            .foregroundStyle(PocketColor.background)
            .padding(.horizontal, 14)
            .frame(height: height)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(PocketColor.toolkit))
            .fixedSize()
            .position(x: min(max(frame.midX, edge), grid.size.width - edge), y: top - 24 - height / 2)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    // MARK: - The strings' names

    private var names: some View {
        VStack(spacing: 0) {
            ForEach(strings, id: \.self) { string in
                name(of: string).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(width: metrics.labelWidth)
        .accessibilityHidden(true)
    }

    /// A string's name: in a pill where the light is on some of the strings and this is one, and faded where it
    /// isn't.
    private func name(of string: Int) -> some View {
        let isMuted = muted.contains(string)
        let lit = litStrings
        let isLit = lit?.contains(string) == true
        let size = metrics.labelSize + (isMuted ? 5 : (isLit ? 1 : 0))
        return Text(isMuted ? "×" : QuizCopy.letter(string, on: neck))
            .font(.custom(isLit ? "Futura-Bold" : "Futura-Medium", fixedSize: size))
            .foregroundStyle(isLit ? PocketColor.background
                             : (isMuted ? QuizNeckColor.mutedLabel : PocketColor.textSecondary))
            .background {
                if isLit {
                    RoundedRectangle(cornerRadius: 7, style: .continuous).fill(PocketColor.toolkit)
                        .frame(width: 18, height: 24)
                }
            }
            .opacity(lit == nil || isLit ? 1 : 0.5)
    }

    // MARK: - A fret

    @ViewBuilder private func cell(_ spot: NeckSpot) -> some View {
        if let press = pressing(spot) {
            note(spot)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken(spot))
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { press(spot) }
                .accessibilitySortPriority(order(spot))
        } else if answering == nil, let onTap, !muted.contains(spot.string) {
            Button { onTap(spot) } label: { note(spot) }
                .buttonStyle(.plainInSheet)
                .accessibilityLabel(spoken(spot))
                .accessibilitySortPriority(order(spot))
        } else if dots[spot] != nil {
            note(spot)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken(spot))
                .accessibilityAddTraits(.isImage)
                .accessibilitySortPriority(order(spot))
        } else {
            note(spot).accessibilityHidden(true)
        }
    }

    /// What VoiceOver's double tap does on a neck whose tap answers: the answer, or the note where that's only there to be
    /// heard, as the root is.
    private func pressing(_ spot: NeckSpot) -> ((NeckSpot) -> Void)? {
        guard let answering else { return nil }
        if answering.aim(spot) == spot { return answering.choose }
        return dots[spot] == nil ? nil : onTap
    }

    private func note(_ spot: NeckSpot) -> some View {
        ZStack {
            Color.clear
            if let dot = dots[spot] { QuizNeckDot(dot: dot, size: dotSize, textSize: metrics.dotTextSize) }
        }
        .contentShape(Rectangle())
    }

    /// Read string by string, high to low, along each from the nut.
    private func order(_ spot: NeckSpot) -> Double { Double(10_000 - spot.string * 100 - spot.fret) }

    private func spoken(_ spot: NeckSpot) -> String {
        let place = "\(QuizCopy.string(spot.string, on: neck)) string, \(spot.fret == 0 ? "open" : "fret \(spot.fret)")"
        return dots[spot].map { "\(place): \($0.spoken)" } ?? place
    }

    // MARK: - Numbers

    /// Under every fret, or, where there are too many to read, under the markers'.
    private var numbers: some View {
        HStack(spacing: 0) {
            Color.clear.frame(width: metrics.labelWidth)
            ForEach(Array(frets), id: \.self) { fret in
                let width = fret == 0 ? metrics.openWidth : nil
                // swiftlint:disable:next fixed_size_words - part of the neck's picture
                Text(number(fret))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(PocketColor.textSecondary)
                    .frame(width: width)
                    .frame(maxWidth: width == nil ? .infinity : nil)
            }
        }
        .frame(height: Self.numbersHeight)
        // They stand in the slack a finger just off the strings is given.
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func number(_ fret: Int) -> String {
        guard fret > 0 else { return "" }
        return frets.count <= 11 || Self.markerFrets.contains(fret) || fret == 12 ? "\(fret)" : ""
    }
}

extension QuizNeckView {
    /// The neck's sizes: a question's, or the small shape on an answer (`mini`).
    struct Metrics {
        var rowHeight: CGFloat
        var dotSize: CGFloat
        var labelWidth: CGFloat = 20
        var openWidth: CGFloat = 30
        var nutWidth: CGFloat = 3
        var wireWidth: CGFloat = 1.5
        var markSize: CGFloat = 8
        var labelSize: CGFloat = 12
        var dotTextSize: CGFloat?
        /// One width for every string; `nil` grades them, the lowest the thickest.
        var stringWidth: CGFloat?
        var showsNumbers = true

        /// A string a finger can't miss: what a neck that's answered on has (ADR 0404 D2), and the most any has.
        static let tallestRow: CGFloat = 48

        /// Find the note's and Name the note's: the frets set, the dots smaller where there are many.
        static func fitted(_ frets: ClosedRange<Int>, rowHeight: CGFloat = tallestRow) -> Metrics {
            Metrics(rowHeight: rowHeight, dotSize: frets.count > 10 ? 24 : 30,
                    openWidth: frets.upperBound > 9 ? 28 : 44)
        }

        /// The options' small neck, its places as dots (ADR 0379 D1).
        static let preview = Metrics(rowHeight: 14, dotSize: 9, labelWidth: 14, openWidth: 16, nutWidth: 2.5,
                                     wireWidth: 1, markSize: 5, labelSize: 9, dotTextSize: 7, stringWidth: 1)

        static let mini = Metrics(rowHeight: 20, dotSize: 19, labelWidth: 14, openWidth: 20, nutWidth: 2.5,
                                  wireWidth: 1, markSize: 6, labelSize: 10, dotTextSize: 9, stringWidth: 1.5,
                                  showsNumbers: false)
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
    /// Grey outline: where a note was before it moved (ADR 0404 D6).
    case left
}

/// The neck's lines and markers, from the ink so they hold in both appearances.
enum QuizNeckColor {
    static let string = PocketColor.line(0.43, increased: 0.65)
    static let mutedString = PocketColor.line(0.18, increased: 0.5)
    static let wire = PocketColor.line(0.23, increased: 0.5)
    static let nut = PocketColor.line(0.54, increased: 0.8)
    static let marker = PocketColor.line(0.36)
    static let mutedLabel = PocketColor.textSecondary
}
