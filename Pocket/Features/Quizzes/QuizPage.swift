import SwiftUI

/// A question's page: what's asked at the top, and the answers at the foot, however tall the text grows. Where an
/// answer and its neck are too tall for the page, as on the smallest iPhone, the neck's strings close up until *Next*
/// is on it, and only past that does it scroll. A neck that's waiting for a tap closes up only as far as a finger can
/// still pick a string, and past that, with large text, its page scrolls too.
///
/// On a short window, which is a phone turned by *Full screen* (ADR 0404 D7), the question takes one row beside
/// the round's bar, and what's asked and its answers sit side by side, each scrolling on its own. A neck that's
/// waiting for a tap has the whole width instead, and what would be under it goes in the row.
struct QuizPage<Content: View, Footer: View>: View {
    let header: QuizQuestionHeader
    /// Whether a tap on the neck is the answer it's waiting for.
    var waitsOnTheNeck = false
    /// The round, where the question can have a Quick look (ADR 0439).
    var looks: QuizRoundModel?
    @ViewBuilder let content: () -> Content
    @ViewBuilder let footer: () -> Footer

    @Environment(\.quizIsShort) private var isShort

    var body: some View {
        GeometryReader { geometry in
            if isShort {
                sideways(width: geometry.size.width)
            } else {
                ViewThatFits(in: .vertical) {
                    upright
                    upright.environment(\.quizTallestRow, 40)
                    if waitsOnTheNeck {
                        upright.environment(\.quizTallestRow, 36)
                    } else {
                        upright.environment(\.quizTallestRow, 34)
                        upright.environment(\.quizTallestRow, 28)
                    }
                    ScrollViewReader { page in
                        ScrollView { upright.frame(minHeight: geometry.size.height) }
                            .environment(\.quizBringsNeckIntoView) {
                                page.scrollTo(Self.neck, anchor: .bottom)
                            }
                    }
                    .environment(\.quizTallestRow, waitsOnTheNeck ? nil : 28)
                    .environment(\.quizPageScrolls, true)
                }
            }
        }
    }

    /// In the readable column on an iPad, or five frets are stretched right across it (ADR 0413 D9).
    private var upright: some View {
        VStack(spacing: 0) {
            // Or the stack offers it a share of the height, and with large text its last line is cut with room to spare.
            header.fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 0) {
                content()
                lookButton
            }
            .id(Self.neck)
            Spacer(minLength: 20)
            answers
        }
        .readableWidth()
    }

    private static var neck: String { "neck" }

    @ViewBuilder private var lookButton: some View {
        if let looks { QuizLookButton(model: looks) }
    }

    private var answers: some View {
        footer().modifier(QuizWaitsForALook(waits: looks?.waitsForALook == true))
    }

    private func sideways(width: CGFloat) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                header.frame(maxWidth: .infinity, alignment: .leading)
                if waitsOnTheNeck { footer() }
            }
            .frame(minHeight: QuizRoundBar.shortHeight)
            .padding(.leading, QuizRoundBar.shortLeading)
            .padding(.trailing, QuizRoundBar.shortTrailing)
            if waitsOnTheNeck {
                // The neck fits, and the bubble over its top string stands above it.
                column(content).scrollClipDisabled()
            } else {
                HStack(spacing: 0) {
                    column(content)
                    // The neck has the whole height, so *Show it* is over the answers.
                    column({ VStack(spacing: 12) { lookButton; answers } }, hasTheNeck: false)
                        .frame(width: width * 0.45)
                }
            }
        }
    }

    /// One side of a short page, centred while it fits and scrolling once it doesn't. What's asked has the neck, as
    /// tall as the page leaves it.
    private func column<Column: View>(_ column: @escaping () -> Column, hasTheNeck: Bool = true) -> some View {
        GeometryReader { geometry in
            let room = geometry.size.height - QuizPagePadding.shortTop * 2
            ScrollView {
                VStack(spacing: 0) { column() }
                    .environment(\.quizNeckRoom, hasTheNeck ? room : nil)
                    .frame(minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}

/// What a question says above itself: its group in the Toolkit's colour, *From an earlier round* on a
/// question that's back (ADR 0378 D5), the question, a line under it where it has one, and the chord it's about,
/// big. A short window's row has no group, and the chord beside the question.
struct QuizQuestionHeader: View {
    let quiz: Quiz
    let isBack: Bool
    let title: String
    var sub: String?
    /// The name a question shows big above its neck: a triad's or a chord's.
    var chord: String?

    @Environment(\.quizIsShort) private var isShort

    var body: some View {
        if isShort {
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                VStack(alignment: .leading, spacing: 0) {
                    question
                    // Beside the question it left it too little width, and two lines take from the neck.
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        line
                        if isBack { fromAnEarlierRound }
                    }
                }
                if let chord { name(chord, .title2) }
            }
        } else {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 2) {
                    if isBack {
                        // Under it with large text, or the two share the line and *Fretboard* is broken in half.
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 8) { group; fromAnEarlierRound }
                            VStack(alignment: .leading, spacing: 4) { group; fromAnEarlierRound }
                        }
                    } else {
                        group
                    }
                    question
                    line
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 14)
                if let chord {
                    name(chord, .largeTitle)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 18)
                }
            }
        }
    }

    private var group: some View {
        Text(QuizCopy.name(quiz.group))
            .font(.futura(.footnote, weight: .bold))
            .foregroundStyle(PocketColor.toolkit)
    }

    private var question: some View {
        Text(title)
            .font(.futura(.title2, weight: .bold))
            .foregroundStyle(PocketColor.textPrimary)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(UITestHooks.quizTitle)
    }

    @ViewBuilder private var line: some View {
        if let sub {
            Text(sub)
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textSecondary)
        }
    }

    private func name(_ chord: String, _ style: Font.TextStyle) -> some View {
        Text(chord)
            .font(.futura(style, weight: .bold))
            .foregroundStyle(PocketColor.textPrimary)
    }

    private var fromAnEarlierRound: some View {
        Text(QuizCopy.fromAnEarlierRound)
            .font(.futura(.caption))
            .foregroundStyle(PocketColor.toolkit)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            // A capsule while it's on one line. With large text it's on two or three, and a capsule would be an egg.
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(PocketColor.toolkitCircleWash))
            .accessibilityIdentifier(UITestHooks.quizFromAnEarlierRound)
    }
}

/// How far a question's neck or play button stands from what's around it: as given upright, and close on a short
/// window, which has no height to spare.
struct QuizPagePadding: ViewModifier {
    let top: CGFloat
    let bottom: CGFloat

    static let shortTop: CGFloat = 4

    @Environment(\.quizIsShort) private var isShort

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 16)
            .padding(.top, isShort ? Self.shortTop : top)
            .padding(.bottom, isShort ? Self.shortTop : bottom)
    }
}

extension View {
    func quizPagePadding(top: CGFloat, bottom: CGFloat = 0) -> some View {
        modifier(QuizPagePadding(top: top, bottom: bottom))
    }
}

private struct QuizIsShortKey: EnvironmentKey {
    static let defaultValue = false
}

private struct QuizNeckRoomKey: EnvironmentKey {
    static let defaultValue: CGFloat? = nil
}

private struct QuizTallestRowKey: EnvironmentKey {
    static let defaultValue: CGFloat? = nil
}

private struct QuizPageScrollsKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// Whether a round is on a short window (`WindowLayout.short`): a phone on its side.
    var quizIsShort: Bool {
        get { self[QuizIsShortKey.self] }
        set { self[QuizIsShortKey.self] = newValue }
    }

    /// The height a short window leaves a question's neck; `nil` anywhere else, where a neck is as tall as it asks.
    var quizNeckRoom: CGFloat? {
        get { self[QuizNeckRoomKey.self] }
        set { self[QuizNeckRoomKey.self] = newValue }
    }

    /// The most a string may take where the page needs the height; `nil` where it doesn't.
    var quizTallestRow: CGFloat? {
        get { self[QuizTallestRowKey.self] }
        set { self[QuizTallestRowKey.self] = newValue }
    }

    /// Whether the page is taller than the screen, as with large text, so a finger moving on it scrolls it.
    var quizPageScrolls: Bool {
        get { self[QuizPageScrollsKey.self] }
        set { self[QuizPageScrollsKey.self] = newValue }
    }
}
