import SwiftUI

/// A quiz on the list (ADR 0378 D3): a small picture of it, its name, and its setting as the value line (0258),
/// lit when it's picked, with a tick before them where more than one can be (ADR 0417 D1). The arrow opens its
/// settings. A puzzle on the plan draws the lock where the arrow was, and reads *Needs the plan* (D9); a tap on it and
/// on its lock both open the wall.
struct QuizRow: View {
    let quiz: Quiz
    let value: String
    let isTicked: Bool
    let isLocked: Bool
    let showsTick: Bool
    let choose: () -> Void
    let options: () -> Void
    /// The list's, or a saved round's (ADR 0380 D2, D3), told apart for UI tests only.
    var place: QuizRowPlace = .list

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 0) {
            Button(action: choose) {
                HStack(spacing: 10) {
                    if showsTick { tick }
                    // At the accessibility sizes the words take the room: the picture stays 52 points while they
                    // grow, and on the SE at AX5 it left them *Name the n…*.
                    if !typeSize.isAccessibilitySize { QuizPicture(quiz: quiz) }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(QuizCopy.name(quiz))
                            .font(.futura(.callout, weight: .bold))
                            .foregroundStyle(PocketColor.textPrimary)
                        Text(value)
                            .font(.futura(.footnote))
                            .foregroundStyle(PocketColor.textSecondary)
                    }
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.leading, 12)
                .padding(.trailing, 4)
                .padding(.vertical, 7)
                .frame(minHeight: 54)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plainInSheet)
            .accessibilityLabel(QuizCopy.name(quiz))
            .accessibilityValue(isLocked ? "Needs the plan" : value)
            .accessibilityAddTraits(isTicked ? [.isButton, .isSelected] : .isButton)
            .accessibilityIdentifier(place == .list ? UITestHooks.quizRow(quiz.rawValue)
                                     : UITestHooks.puzzleChoiceRow(quiz.rawValue))
            Button(action: options) {
                Group {
                    if isLocked {
                        PlanLockBadge()
                    } else {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(PocketColor.textSecondary)
                    }
                }
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plainInSheet)
            .padding(.trailing, 6)
            .accessibilityLabel("Options for \(QuizCopy.name(quiz))")
            .planLockedValue(isLocked)
            .accessibilityIdentifier(place == .list ? UITestHooks.quizOptions(quiz.rawValue)
                                     : UITestHooks.puzzleChoiceOptions(quiz.rawValue))
        }
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(isTicked ? PocketColor.toolkitCardWash : PocketColor.surfaceSubtle))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(isTicked ? PocketColor.toolkit : Color.clear, lineWidth: 2)
        }
    }

    private var tick: some View {
        ZStack {
            Circle().fill(isTicked ? PocketColor.toolkit : Color.clear)
            Circle().strokeBorder(isTicked ? PocketColor.toolkit : PocketColor.ink.opacity(0.43), lineWidth: 2)
            if isTicked {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(PocketColor.background)
            }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }
}

/// A quiz's small picture on its row, 52 by 40: a corner of the neck, a sound, or a progression's chords.
/// Where a row is: the Puzzles list, or where a saved round's puzzles are chosen (*Change puzzles*, *Edit
/// puzzles*). Those are sheets, and a sheet keeps the list beneath it in the tree, so a UI test needs them apart.
enum QuizRowPlace { case list, savedRound }

struct QuizPicture: View {
    let quiz: Quiz

    var body: some View {
        Canvas { context, _ in
            switch quiz.group {
            case .fretboard: Self.drawFretboard(quiz, in: &context)
            case .intervals: Self.drawIntervals(quiz, in: &context)
            case .scales: Self.drawScales(quiz, in: &context)
            case .progressions: Self.drawProgressions(quiz, in: &context)
            }
        }
        .frame(width: 52, height: 40)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(PocketColor.surfaceSubtle))
        .accessibilityHidden(true)
    }

    private static func dot(_ across: CGFloat, _ down: CGFloat, _ radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: across - radius, y: down - radius, width: 2 * radius, height: 2 * radius))
    }

    /// Four strings, three frets and the nut.
    private static func drawNeck(in context: inout GraphicsContext) {
        var strings = Path()
        for down in [8.0, 16, 24, 32] {
            strings.move(to: CGPoint(x: 6, y: down))
            strings.addLine(to: CGPoint(x: 48, y: down))
        }
        context.stroke(strings, with: .color(QuizNeckColor.string), lineWidth: 1)
        var frets = Path()
        for across in [18.0, 30, 42] {
            frets.move(to: CGPoint(x: across, y: 4))
            frets.addLine(to: CGPoint(x: across, y: 36))
        }
        context.stroke(frets, with: .color(QuizNeckColor.wire), lineWidth: 1)
        context.stroke(Path { $0.move(to: CGPoint(x: 6, y: 4)); $0.addLine(to: CGPoint(x: 6, y: 36)) },
                       with: .color(QuizNeckColor.nut), lineWidth: 2)
    }

    private static func drawFretboard(_ quiz: Quiz, in context: inout GraphicsContext) {
        drawNeck(in: &context)
        switch quiz {
        case .nameTheNote:
            context.fill(dot(24, 24, 6.5), with: .color(PocketColor.toolkit))
            context.draw(Text("?").font(.custom("Futura-Bold", fixedSize: 10)).foregroundStyle(PocketColor.background),
                         at: CGPoint(x: 24, y: 24.5))
        case .findTheNote:
            for (across, down) in [(12.0, 8.0), (36, 16), (24, 32)] {
                context.fill(dot(across, down, 5.5), with: .color(PocketColor.background))
                context.stroke(dot(across, down, 4.5), with: .color(PocketColor.toolkit), lineWidth: 2)
            }
        case .twoNotes:
            context.fill(Path(roundedRect: CGRect(x: 7, y: 27, width: 10, height: 10), cornerRadius: 2),
                         with: .color(PocketColor.toolkit))
            context.fill(dot(36, 16, 5), with: .color(PocketColor.ink))
        case .stayInPosition:
            // Two shapes inside one spot: the last chord's, and the one to find.
            context.stroke(Path(roundedRect: CGRect(x: 15.5, y: 2.5, width: 29, height: 27), cornerRadius: 5),
                           with: .color(PocketColor.toolkit), lineWidth: 1.5)
            for (across, down) in [(24.0, 8.0), (36, 16), (36, 24)] {
                context.fill(dot(across, down, 4.5), with: .color(PocketColor.background))
                context.stroke(dot(across, down, 3.8), with: .color(PocketColor.ink.opacity(0.43)), lineWidth: 1.4)
            }
            for (across, down) in [(36.0, 8.0), (24, 16), (24, 24)] {
                context.fill(dot(across, down, 4.5), with: .color(PocketColor.ink))
            }
        default:
            for (across, down) in [(36.0, 32.0), (24, 24), (30, 16)] {
                context.fill(dot(across, down, 4.5), with: .color(PocketColor.ink))
            }
        }
    }

    private static func drawIntervals(_ quiz: Quiz, in context: inout GraphicsContext) {
        let pink = GraphicsContext.Shading.color(PocketColor.toolkit)
        switch quiz {
        case .hearTheGap:
            var stems = Path()
            stems.move(to: CGPoint(x: 21, y: 29))
            stems.addLine(to: CGPoint(x: 21, y: 10))
            stems.move(to: CGPoint(x: 35, y: 23))
            stems.addLine(to: CGPoint(x: 35, y: 5))
            context.stroke(stems, with: pink, style: StrokeStyle(lineWidth: 2, lineCap: .round))
            context.fill(Path(ellipseIn: CGRect(x: 13.5, y: 26.3, width: 8, height: 6.4)), with: pink)
            context.fill(Path(ellipseIn: CGRect(x: 27.5, y: 20.3, width: 8, height: 6.4)), with: pink)
        case .chordTones:
            drawNeck(in: &context)
            for (across, down) in [(12.0, 32.0), (24, 24), (36, 16)] {
                context.fill(dot(across, down, 4), with: .color(PocketColor.ink))
            }
            context.stroke(dot(24, 24, 7.5), with: pink, lineWidth: 2)
        case .whichChord:
            context.fill(Path { path in
                path.move(to: CGPoint(x: 10, y: 11))
                path.addLine(to: CGPoint(x: 10, y: 29))
                path.addLine(to: CGPoint(x: 24, y: 20))
                path.closeSubpath()
            }, with: pink)
            for down in [10.0, 20, 30] {
                context.fill(dot(38, down, 4), with: .color(PocketColor.ink))
            }
        default:
            context.fill(Path { path in
                path.move(to: CGPoint(x: 12, y: 11))
                path.addLine(to: CGPoint(x: 12, y: 29))
                path.addLine(to: CGPoint(x: 26, y: 20))
                path.closeSubpath()
            }, with: pink)
            context.fill(dot(38, 20, 4), with: .color(PocketColor.ink))
            context.stroke(dot(38, 20, 7.5), with: pink, lineWidth: 2)
        }
    }

    /// Which scale? climbs; Make the mode moves a note of a shape up a fret; Finish the scale has a place to fill; Chords in the
    /// scale has three of a shape's notes picked out.
    private static func drawScales(_ quiz: Quiz, in context: inout GraphicsContext) {
        let pink = GraphicsContext.Shading.color(PocketColor.toolkit)
        let ink = GraphicsContext.Shading.color(PocketColor.ink)
        guard quiz != .whichScale else {
            context.fill(Path { path in
                path.move(to: CGPoint(x: 7, y: 11))
                path.addLine(to: CGPoint(x: 7, y: 27))
                path.addLine(to: CGPoint(x: 19, y: 19))
                path.closeSubpath()
            }, with: pink)
            for (across, down) in [(24.0, 30.0), (30, 24), (36, 18), (42, 12)] {
                context.fill(dot(across, down, 3), with: ink)
            }
            return
        }
        drawNeck(in: &context)
        for (across, down) in [(12.0, 32.0), (24, 32), (12, 24), (12, 16), (36, 8)] {
            context.fill(dot(across, down, 3.5), with: ink)
        }
        if quiz == .makeTheMode {
            context.fill(dot(24, 20, 3.5), with: .color(PocketColor.background))
            context.stroke(dot(24, 20, 3), with: ink, lineWidth: 1)
            context.fill(dot(36, 20, 4.5), with: pink)
        } else if quiz == .chordsInTheScale {
            for (across, down) in [(24.0, 8.0), (24, 16), (36, 24)] {
                context.fill(dot(across, down, 5), with: pink)
            }
        } else {
            for (across, down) in [(36.0, 24.0), (24, 16)] {
                context.fill(dot(across, down, 4.5), with: .color(PocketColor.background))
                context.stroke(dot(across, down, 3.5), with: pink, style: StrokeStyle(lineWidth: 1.5, dash: [2, 1.6]))
            }
        }
    }

    private static func drawProgressions(_ quiz: Quiz, in context: inout GraphicsContext) {
        if quiz == .numbersInAKey {
            for (index, chord) in [(1, "I"), (4, "IV"), (5, "V")].enumerated() {
                let across = 3 + CGFloat(index) * 16.5
                context.fill(Path(roundedRect: CGRect(x: across, y: 11, width: 13, height: 18), cornerRadius: 3),
                             with: .color(PocketColor.chord(degree: chord.0)))
                context.draw(Text(chord.1).font(.custom("Futura-Bold", fixedSize: chord.1.count > 1 ? 8 : 10))
                                .foregroundStyle(PocketColor.chordInk),
                             at: CGPoint(x: across + 6.5, y: 20))
            }
            return
        }
        if quiz == .fillTheGaps {
            let gap = GraphicsContext.Shading.color(PocketColor.textSecondary)
            context.fill(Path(roundedRect: CGRect(x: 3, y: 13, width: 10, height: 14), cornerRadius: 2.5),
                         with: .color(PocketColor.chord(degree: 1)))
            context.fill(Path(roundedRect: CGRect(x: 27, y: 13, width: 10, height: 14), cornerRadius: 2.5),
                         with: .color(PocketColor.chord(degree: 5)))
            for across in [15.5, 39.5] {
                context.stroke(Path(roundedRect: CGRect(x: across, y: 13.5, width: 9, height: 13), cornerRadius: 2.5),
                               with: gap, style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
            }
            return
        }
        let rows: [(top: CGFloat, degrees: [Int])] = [(6, [1, 6, 4]), (24, [4, 5, 1])]
        for row in rows {
            for (index, degree) in row.degrees.enumerated() {
                context.fill(Path(roundedRect: CGRect(x: 6 + CGFloat(index) * 14, y: row.top, width: 11, height: 9),
                                  cornerRadius: 2),
                             with: .color(PocketColor.chord(degree: degree)))
            }
        }
        context.stroke(Path(roundedRect: CGRect(x: 2.5, y: 20.5, width: 47, height: 16), cornerRadius: 4),
                       with: .color(PocketColor.toolkit), lineWidth: 1.5)
    }
}
