import SwiftData
import SwiftUI

/// **‹Month›, in full** (ADR 0351 D1, D2): a finished month as a picture the player can keep or send.
///
/// Reached from the card that leads the Practice log in the first week of the next month, and from
/// the month's row under *More about* any time after (Tomisin, 2026-12-09), so a recap missed in its
/// first week is never gone. Nothing leaves the phone unless the player shares the picture, and
/// nothing on it compares the month with another (ADR 0186, as 0351 amends it).
///
/// *Send my summary* is not here and isn't coming (D9): it belonged to ADR 0349, which was withdrawn.
struct MonthRecapView: View {
    let records: [SessionRecord]
    let names: PracticeBreakdown.Names
    let month: DateInterval
    /// "November", with the year when it isn't this one.
    let monthName: String
    let moments: MonthRecap.Moments
    var calendar: Calendar = .current

    @Query private var profiles: [Profile]
    @Environment(\.moonTheme) private var theme

    /// The picture the player chose on the switch, or `nil` until they choose one, which shows the one
    /// the month opens on (`RecapPicture.Kind.opening(for:)`, D2).
    @State private var chosen: RecapPicture.Kind?
    /// The picture showing, rendered for the share sheet. Redrawn when the other one is chosen.
    @State private var shared: UIImage?

    private var summary: MonthRecap.Summary? {
        MonthRecap.summary(records, month: month, names: names, moments: moments)
    }

    /// The picture showing: the one chosen, or the one the month opens on.
    private var kind: RecapPicture.Kind {
        chosen ?? summary.map(RecapPicture.Kind.opening(for:)) ?? .tempos
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("Picture", selection: Binding(get: { kind }, set: { chosen = $0 })) {
                    ForEach(RecapPicture.Kind.allCases) { kind in
                        Text(kind.label).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier(UITestHooks.monthRecapPicture)

                if let summary {
                    fitted(picture(summary))
                    shareButton
                } else {
                    Text("Nothing logged that month.")
                        .font(.futura(.subheadline))
                        .foregroundStyle(PocketColor.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .readableWidth()
        }
        .navigationTitle("\(monthName), in full")
        .navigationBarTitleDisplayMode(.inline)
        .background(PocketColor.background.ignoresSafeArea())
        .task(id: kind) { renderShared() }
    }

    // MARK: - The picture

    private func picture(_ summary: MonthRecap.Summary) -> RecapPicture {
        let profile = profiles.first
        return RecapPicture(kind: kind,
                            summary: summary,
                            grid: PracticeProgress.month(records: records, now: month.start, calendar: calendar),
                            monthName: monthName,
                            artistName: profile?.artistName,
                            instrument: MonthRecap.instrumentLine(profile?.playsOrNeck),
                            calendar: calendar)
    }

    /// The picture at its own size where the screen is wide enough, scaled down where it isn't, so it
    /// is laid out once and the image matches it exactly.
    private func fitted(_ picture: RecapPicture) -> some View {
        let size = RecapPicture.size
        return GeometryReader { proxy in
            picture
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(PocketColor.surfaceStandard))
                .scaleEffect(min(1, proxy.size.width / size.width), anchor: .topLeading)
        }
        .aspectRatio(size.width / size.height, contentMode: .fit)
        .frame(maxWidth: size.width)
        .frame(maxWidth: .infinity)
    }

    /// Hands the share sheet the **image**, not a file (`SharePresenter.present(image:title:)`): an
    /// image is what WhatsApp and the rest of the photo-taking apps take, and what *Save Image* saves.
    /// A PNG file reached WhatsApp as a blank screen and offered no Save Image (Tomisin, 2026-12-09).
    private var shareButton: some View {
        Button {
            if let shared { SharePresenter.present(image: shared, title: shareTitle) }
        } label: {
            shareLabel
        }
        .buttonStyle(.plain)
        .disabled(shared == nil)
        .opacity(shared == nil ? 0.4 : 1)
        .accessibilityIdentifier(UITestHooks.monthRecapShare)
    }

    /// The share sheet's title over the picture: *November 2026, in full*.
    private var shareTitle: String {
        "\(month.start.formatted(.dateTime.month(.wide).year())), in full"
    }

    private var shareLabel: some View {
        Label("Share this picture", systemImage: "square.and.arrow.up")
            .font(.futura(.headline))
            .foregroundStyle(PocketColor.background)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(RoundedRectangle(cornerRadius: 14).fill(PocketColor.practice))
            .contentShape(RoundedRectangle(cornerRadius: 14))
    }

    private func renderShared() {
        guard let summary else { return }
        shared = picture(summary).rendered(theme: theme)
    }
}

/// **The card** (ADR 0351 D1): *November, in full* over what the month holds, leading the Practice log
/// for the first week of the next month. Not a notification, and it goes quietly: nothing counts down
/// to it or marks it missed, and the month's row under *More about* opens the same recap after.
struct MonthRecapCard: View {
    let monthName: String
    let holds: String

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("\(monthName), in full")
                    .font(.futura(.headline))
                    .foregroundStyle(PocketColor.textPrimary)
                Text(holds)
                    .font(.futura(.subheadline))
                    .foregroundStyle(PocketColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.futura(.footnote, weight: .semibold))
                .foregroundStyle(PocketColor.practice)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(PocketColor.practiceCardWash))
        .contentShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}
