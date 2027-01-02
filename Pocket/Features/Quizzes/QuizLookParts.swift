import SwiftUI

/// *Show it*, and after a look *Look again*, in the same place (ADR 0439 D1). It keeps its room while the notes are up, so
/// nothing moves, and it's one button throughout, so Switch Control and a keyboard don't lose it.
struct QuizLookButton: View {
    let model: QuizRoundModel

    @Environment(\.quizBringsNeckIntoView) private var bringNeckIntoView

    var body: some View {
        if let looking = model.looking, !model.isAnswered {
            let isFirst = looking.looks == 0
            Button {
                bringNeckIntoView?()
                model.showIt()
            } label: {
                Text(isFirst ? QuizCopy.showIt : QuizCopy.lookAgain)
                    .font(.futura(.headline))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(isFirst ? PocketColor.background : PocketColor.textPrimary)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(isFirst ? PocketColor.toolkitCTA : PocketColor.surfaceStandard))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .opacity(looking.canLook ? 1 : 0)
            .allowsHitTesting(looking.canLook)
            .accessibilityIdentifier(UITestHooks.quizLook)
            .padding(.horizontal, 16)
            .padding(.top, 12)
        }
    }
}

/// A question's neck as a look leaves it: its notes, every place filled, or bare. A bare neck crosses no string out and plays
/// nothing, since either would say where the notes were.
struct QuizLookedAtNeck: View {
    let model: QuizRoundModel
    var neck: QuizNeckView

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let shows = model.neckShows
        shown(shows)
            .animation(shows == .nothing && !reduceMotion ? .easeOut(duration: 0.15) : nil, value: shows)
    }

    private func shown(_ shows: QuizRoundModel.NeckShows) -> QuizNeckView {
        var neck = neck
        if model.looking != nil, !model.isAnswered { neck.onTap = nil }
        switch shows {
        case .notes: break
        case .covered:
            neck.muted = []
            neck.dots = Dictionary(uniqueKeysWithValues: neck.strings.flatMap { string in
                neck.frets.map { (NeckSpot(string: string, fret: $0), .init(style: .pick, spoken: "")) }
            })
        case .nothing:
            neck.muted = []
            neck.dots = [:]
        }
        return neck
    }
}

/// The answers while they wait for a look: faint, but still to be read, and nothing to tap.
struct QuizWaitsForALook: ViewModifier {
    let waits: Bool

    /// Words at this keep 4.5 to 1 on a chip, in light and dark.
    static let faint = 0.7

    func body(content: Content) -> some View {
        content
            .opacity(waits ? Self.faint : 1)
            .animation(.easeOut(duration: 0.35), value: waits)
            .allowsHitTesting(!waits)
            .accessibilityHidden(waits)
    }
}

private struct QuizBringsNeckIntoViewKey: EnvironmentKey {
    static let defaultValue: (@MainActor () -> Void)? = nil
}

extension EnvironmentValues {
    /// Scrolls a page that's taller than the screen to its neck, so a look isn't spent on half of it. `nil` where it all fits.
    var quizBringsNeckIntoView: (@MainActor () -> Void)? {
        get { self[QuizBringsNeckIntoViewKey.self] }
        set { self[QuizBringsNeckIntoViewKey.self] = newValue }
    }
}
