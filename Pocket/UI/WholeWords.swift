import SwiftUI

/// **Words that say how much room they need** (ADR 0440 D7). SwiftUI breaks a word that's wider than its room, *Metron / ome*
/// on a Home tile at 235%, and a row can't see it happen. This is a `Text` that, asked how wide it would like to be, says
/// its longest word rather than its one long line. So a row made with `EvenRow` gives way, in a `ViewThatFits`, at the size
/// where one of its words would break, and not before. Given a width, it's the `Text` it always was.
///
/// The words are measured as they're drawn, in hidden copies, so the font, its size and Bold Text are all counted.
struct WholeWords: View {
    private let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        LongestWordLayout {
            Text(text)
            ForEach(Self.words(in: text), id: \.self) { word in
                Text(word).fixedSize().hidden().accessibilityHidden(true)
            }
        }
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
        return text.sizeThatFits(ProposedViewSize(width: proposal.width ?? longest, height: proposal.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        for (index, view) in subviews.enumerated() {
            view.place(at: bounds.origin, proposal: index == 0 ? ProposedViewSize(bounds.size) : .unspecified)
        }
    }
}

extension View {
    /// At most `usual` lines, and at the accessibility text sizes as many as the words take (ADR 0440 D7). For what's kept to a
    /// line or two so that a list is quick to read: in large text that's a word or two, and the rest was *…*.
    func lineLimitUntilLarge(_ usual: Int) -> some View { modifier(LineLimitUntilLarge(usual: usual)) }
}

private struct LineLimitUntilLarge: ViewModifier {
    let usual: Int
    @Environment(\.dynamicTypeSize) private var textSize

    func body(content: Content) -> some View { content.lineLimit(textSize.isAccessibilitySize ? nil : usual) }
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
