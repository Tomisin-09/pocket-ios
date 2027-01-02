import SwiftUI
import UIKit

/// **The recap picture** (ADR 0351 D2): one of two 3:4 pictures of a finished month, drawn the same on
/// the recap screen and in the image *Share this picture* sends, so what the player sees is what goes.
///
/// - **Tempos** (what the screen opens on): the drills that reached a new tempo, *from → to*, at most
///   three and then *and N more*; then *Played most*. A month with no new tempos leaves that part out,
///   never saying there were none.
/// - **Month**: the month's grid, shaded against its own typical day (ADR 0268).
///
/// Both carry the Red Moon lockup, the moon beside the wordmark in the player's moon theme (as the top of
/// Settings sets them, ADR 0316), their artist name when they set one, the month and what they play,
/// and close on the month's time with its takes and notes.
///
/// **A fixed picture, not a screen.** Its sizes are points, not text styles, and it is always drawn
/// dark: a picture someone else opens should look the same whoever made it and however large their
/// text is. The facts on it are still text, so VoiceOver reads the on-screen copy.
struct RecapPicture: View {

    enum Kind: String, CaseIterable, Identifiable {
        case tempos, month

        var id: String { rawValue }

        var label: String {
            switch self {
            case .tempos: "Tempos"
            case .month: "Month"
            }
        }

        /// The picture the recap opens on (D2): Tempos, unless the month reached no new tempo, when that
        /// picture would be mostly empty and Month opens instead (Tomisin, 2026-12-09). Tempos stays on
        /// the switch either way, with the songs played most.
        static func opening(for summary: MonthRecap.Summary) -> Kind {
            summary.tempos.isEmpty ? .month : .tempos
        }
    }

    /// 3:4, at 3× a 1080 × 1440 image.
    static let size = CGSize(width: 360, height: 480)

    let kind: Kind
    let summary: MonthRecap.Summary
    /// The month as the grid draws it, for the Month picture.
    let grid: PracticeProgress.Month
    /// "November", with the year when it isn't this one.
    let monthName: String
    let artistName: String?
    /// *on guitar*, from `MonthRecap.instrumentLine`.
    let instrument: String?
    var calendar: Calendar = .current

    @Environment(\.moonTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            title
            switch kind {
            case .tempos: tempos
            case .month: monthGrid
            }
            Spacer(minLength: 0)
            footer
        }
        .padding(.horizontal, 24)
        .padding(.top, 24)
        .padding(.bottom, 18)
        .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
        .background(PocketColor.background)
        .environment(\.colorScheme, .dark)
        .environment(\.dynamicTypeSize, .large)
    }

    // MARK: - Parts

    /// The theme's own cut of the mark and the wordmark (`derive-brand-svgs.py --themes`), in the
    /// proportions `SettingsBrandHeader` gives them: the moon stands taller than the letters.
    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                Image(theme.markImage)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 28)
                Image(theme.wordmarkImage)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 20)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Red Moon")
            Spacer(minLength: 8)
            if let artistName, !artistName.isEmpty {
                Text(artistName)
                    .font(.futura(size: 13))
                    .foregroundStyle(PocketColor.textSecondary)
                    .lineLimit(1)
            }
        }
    }

    private var title: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(monthName)
                .font(.futura(size: 44, weight: .bold))
                .foregroundStyle(PocketColor.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if let instrument {
                Text(instrument)
                    .font(.futura(size: 15))
                    .foregroundStyle(PocketColor.practice)
            }
        }
    }

    @ViewBuilder
    private var tempos: some View {
        if !summary.tempos.isEmpty {
            VStack(alignment: .leading, spacing: 9) {
                caption("Tempos reached")
                ForEach(summary.tempos) { line in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(line.name)
                            .font(.futura(size: 15))
                            .foregroundStyle(PocketColor.textPrimary)
                            .lineLimit(1)
                        Spacer(minLength: 8)
                        HStack(spacing: 0) {
                            Text("\(line.from) → ")
                                .foregroundStyle(PocketColor.textSecondary)
                            Text("\(line.to)")
                                .foregroundStyle(PocketColor.practice)
                        }
                        .font(.system(size: 14, design: .monospaced))
                        .fixedSize()
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(line.name), \(line.from) to \(line.to) BPM")
                }
                if summary.moreTempos > 0 {
                    Text("and \(summary.moreTempos) more")
                        .font(.futura(size: 13))
                        .foregroundStyle(PocketColor.textSecondary)
                }
            }
        }
        if !summary.playedMost.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                caption("Played most")
                Text(summary.playedMost.joined(separator: " · "))
                    .font(.futura(size: 15))
                    .foregroundStyle(PocketColor.textPrimary)
                    .lineLimit(2)
            }
        }
    }

    private var monthGrid: some View {
        MonthHeatmap(month: grid, calendar: calendar, today: summary.month.end)
            .frame(width: 252)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Rectangle()
                .fill(PocketColor.surfaceStandard)
                .frame(height: 1)
            HStack(alignment: .firstTextBaseline) {
                // swiftlint:disable:next fixed_size_words - a picture to share
                Text(PracticeLog.HoursFigure(seconds: summary.seconds).text)
                    .font(.system(size: 18, design: .monospaced))
                    .foregroundStyle(PocketColor.textPrimary)
                Spacer(minLength: 8)
                if let made = summary.made {
                    Text(made)
                        .font(.futura(size: 13))
                        .foregroundStyle(PocketColor.textSecondary)
                }
            }
            Text("Made in Red Moon, a practice studio")
                .font(.futura(size: 11))
                .foregroundStyle(PocketColor.textSecondary)
        }
    }

    private func caption(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.futura(size: 11, weight: .semibold))
            .tracking(1)
            .foregroundStyle(PocketColor.textSecondary)
            .accessibilityAddTraits(.isHeader)
    }
}

extension RecapPicture {
    /// The picture as an image to share (ADR 0351 D2), 1080 × 1440: the first time the app draws a view
    /// into an image (`ImageRenderer`). The picture pins its own colour scheme and text size; the theme
    /// is handed in, since a renderer has no environment.
    @MainActor
    func rendered(theme: MoonTheme) -> UIImage? {
        let renderer = ImageRenderer(content: environment(\.moonTheme, theme))
        renderer.scale = 3
        return renderer.uiImage
    }
}
