import SwiftUI

/// **Words that say how much room they need** (ADR 0440 D7). SwiftUI breaks a word that's wider than its room, *Metron / ome*
/// on a Home tile at 235%, and a row can't see it happen. This is a `Text` that, asked how wide it would like to be, says
/// its longest word rather than its one long line. So a row made with `EvenRow` gives way, in a `ViewThatFits`, at the size
/// where one of its words would break, and not before. Given a width, it's the `Text` it always was.
///
/// The words are measured as they're drawn, in hidden copies, so the font, its size and Bold Text are all counted.
///
/// At the accessibility text sizes a word can be wider than a whole line of a small iPhone, and there's nothing left to give
/// way. Then, and only then, it's broken where iOS would break it, with a hyphen (`WordBreaks`).
struct WholeWords: View {
    private let text: String
    private let symbol: Text?
    private let spoken: String
    @Environment(\.dynamicTypeSize) private var textSize

    /// `symbol` is written after the last word, and `spoken` is what VoiceOver says for all of it: the words, unless it's told.
    init(_ text: String, then symbol: Text? = nil, spoken: String? = nil) {
        self.text = text
        self.symbol = symbol
        self.spoken = spoken ?? text
    }

    var body: some View {
        if textSize.isAccessibilitySize {
            ViewThatFits(in: .horizontal) {
                // The symbol keeps to the last word's line, where the two fit on one: an arrow alone on a line says nothing.
                if symbol != nil { measured(holdingTheSymbol: true) }
                measured()
                line(WordBreaks.written(into: text))
            }
        } else {
            measured()
        }
    }

    private func measured(holdingTheSymbol holds: Bool = false) -> some View {
        LongestWordLayout {
            line(text, holdingTheSymbol: holds)
            ForEach(Self.words(in: text), id: \.self) { word in
                Text(word).fixedSize().hidden().accessibilityHidden(true)
            }
            if holds, let last = text.split(whereSeparator: \.isWhitespace).last {
                line(String(last), holdingTheSymbol: true).fixedSize().hidden().accessibilityHidden(true)
            }
        }
    }

    private func line(_ words: String, holdingTheSymbol holds: Bool = false) -> Text {
        guard let symbol else { return words == spoken ? Text(words) : Text(words).accessibilityLabel(spoken) }
        return Text("\(words)\(holds ? "\u{A0}" : " ")\(symbol)").accessibilityLabel(spoken)
    }

    /// Each word once. A line can also break after a hyphen, which only ever asks for less than this says.
    static func words(in text: String) -> [String] {
        var seen: Set<String> = []
        return text.split(whereSeparator: \.isWhitespace).map(String.init).filter { seen.insert($0).inserted }
    }
}

/// Its first view, which would like to be as wide as the widest of the others.
private struct LongestWordLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        guard let text = subviews.first else { return .zero }
        let longest = subviews.dropFirst().map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        // All its lines, whatever height it's offered: a column offers the first of two texts half of its own, and a text
        // given less than it needs cuts itself to what fits.
        return text.sizeThatFits(ProposedViewSize(width: proposal.width ?? longest, height: nil))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        for (index, view) in subviews.enumerated() {
            view.place(at: bounds.origin,
                       proposal: index == 0 ? ProposedViewSize(width: bounds.width, height: nil) : .unspecified)
        }
    }
}

extension View {
    /// At most `usual` lines, and at the accessibility text sizes as many as the words take (ADR 0440 D7), however little height
    /// a stack offers them. For what's kept to a line or two so that a list is quick to read: in large text that's a word or
    /// two, and the rest was *…*. `large` keeps what can be a page long, a note, to that many there.
    func lineLimitUntilLarge(_ usual: Int, then large: Int? = nil) -> some View {
        modifier(LineLimitUntilLarge(usual: usual, large: large))
    }
}

private struct LineLimitUntilLarge: ViewModifier {
    let usual: Int
    let large: Int?
    @Environment(\.dynamicTypeSize) private var textSize

    func body(content: Content) -> some View {
        content.lineLimit(textSize.isAccessibilitySize ? large : usual)
            .fixedSize(horizontal: false, vertical: textSize.isAccessibilitySize)
    }
}

/// Side by side in equal widths, each as tall as the tallest. Asked how wide it would like to be, it says what its widest
/// needs for every one of them.
struct EvenRow: Layout {
    var spacing: CGFloat = 10

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let width = proposal.width ?? {
            let widest = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
            return widest * CGFloat(subviews.count) + gaps(subviews)
        }()
        let each = ProposedViewSize(width: share(of: width, subviews), height: nil)
        return CGSize(width: width, height: subviews.map { $0.sizeThatFits(each).height }.max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        let each = share(of: bounds.width, subviews)
        for (index, view) in subviews.enumerated() {
            view.place(at: CGPoint(x: bounds.minX + CGFloat(index) * (each + spacing), y: bounds.minY),
                       proposal: ProposedViewSize(width: each, height: bounds.height))
        }
    }

    private func gaps(_ subviews: Subviews) -> CGFloat { spacing * CGFloat(max(0, subviews.count - 1)) }

    private func share(of width: CGFloat, _ subviews: Subviews) -> CGFloat {
        max(0, width - gaps(subviews)) / CGFloat(max(1, subviews.count))
    }
}
