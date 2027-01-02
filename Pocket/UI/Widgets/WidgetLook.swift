import SwiftUI
import WidgetKit

/// **How the widgets are drawn** (ADR 0396 D3), in views the app and the widgets share, so a test can draw one and look
/// at it.
///
/// Colours come out of the catalog by the theme's own names. `PocketColor`'s themed tokens ask a trait for the theme
/// (`MoonThemeTrait`), and a widget is drawn by the system, where the app's traits don't reach. Light and dark are the
/// phone's, not the app's own Appearance setting: a widget sits among everyone else's.
struct WidgetLook {
    let theme: MoonTheme

    func color(_ role: ThemeRole) -> Color { Color(theme.colorSet(role)) }

    /// A widget's words can't push it taller, so past this size they'd only be cut.
    static let largestText = DynamicTypeSize.xxxLarge
    /// The same, for the faces with something in every part of the smallest phone's widget.
    static let largestTextWhenFull = DynamicTypeSize.xLarge
    /// And for a second line under something larger, on those: it stays as it is, so what's over it can grow.
    static let standardText = DynamicTypeSize.large
}

/// A filled shape behind a symbol or a letter.
///
/// **Faint on a tinted or clear Home Screen.** There the system drops every colour and keeps how see-through each thing
/// is, so a solid symbol on a solid disc is one flat disc.
struct WidgetWash<Outline: Shape>: View {
    let outline: Outline
    let color: Color
    @Environment(\.widgetRenderingMode) private var rendering

    var body: some View { outline.fill(color.opacity(rendering == .fullColor ? 1 : 0.2)) }
}

/// The round badge at a tool's top left, and the larger one that's a button.
struct WidgetBadge: View {
    let symbol: String
    let ink: Color
    let fill: Color
    var size: CGFloat = 38

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(ink)
            .frame(width: size, height: size)
            .background(WidgetWash(outline: Circle(), color: fill))
    }
}

/// A widget with nothing to say yet: the crescent, and what will be here. With a lock when it needs the plan.
struct WidgetNothingYet: View {
    let words: String
    let look: WidgetLook
    var ink = ThemeRole.practice
    var isLocked = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Crescent()
                    .fill(look.color(ink))
                    .frame(width: 34, height: 34)
                Spacer(minLength: 0)
                if isLocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(look.color(ink))
                }
            }
            .widgetAccentable()
            Spacer(minLength: 4)
            Text(words)
                .font(.futura(.subheadline))
                .foregroundStyle(PocketColor.textPrimary)
                .minimumScaleFactor(0.7)
                // In bold they take a line more, and there isn't room for larger ones too (ADR 0440 D5).
                .dynamicTypeSize(...(TextFace.shared.choice.isBold ? WidgetLook.standardText : .accessibility5))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isLocked ? "\(words). \(ReminderWidgetFace.needsPlan)" : words)
    }
}

/// Red Moon's crescent.
struct Crescent: Shape {
    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let moon = CGRect(x: rect.minX, y: rect.minY, width: side, height: side)
        let shadow = CGRect(x: moon.minX - side * 0.34, y: moon.minY - side * 0.02, width: side, height: side)
        return Path(ellipseIn: moon).subtracting(Path(ellipseIn: shadow))
    }
}

/// The waveform: bars standing on a line, their reflection under it, and the loops where they lie.
struct WidgetWaveform: View {
    let bars: [UInt8]
    let loops: [WidgetSnapshot.LoopMark]
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                WaveBars(bars: bars, isReflection: false).fill(color)
                WaveBars(bars: bars, isReflection: true).fill(color.opacity(0.4))
            }
            .widgetAccentable()
            GeometryReader { space in
                ForEach(Array(loops.enumerated()), id: \.offset) { _, loop in
                    Capsule()
                        .fill(Self.color(of: loop))
                        .frame(width: max(4, space.size.width * (loop.end - loop.start) - 1), height: 4)
                        .offset(x: space.size.width * loop.start)
                }
            }
            .frame(height: 4)
        }
    }

    private static func color(of loop: WidgetSnapshot.LoopMark) -> Color {
        if let own = loop.hex.flatMap(HexColor.color(from:)) { return own }
        let palette = PocketColor.loopPalette
        return palette.indices.contains(loop.slot) ? palette[loop.slot] : PocketColor.active
    }
}

private struct WaveBars: Shape {
    let bars: [UInt8]
    let isReflection: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard !bars.isEmpty else { return path }
        let step = rect.width / CGFloat(bars.count)
        let line = rect.minY + rect.height * 0.7
        let room = isReflection ? rect.maxY - line : line - rect.minY
        for (index, bar) in bars.enumerated() {
            let height = room * max(0.08, CGFloat(bar) / 255)   // silence still shows where the song runs
            path.addRect(CGRect(x: rect.minX + CGFloat(index) * step, y: isReflection ? line : line - height,
                                width: step * 0.6, height: height))
        }
        return path
    }
}
