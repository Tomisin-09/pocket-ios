import SwiftUI

/// One row of a hub (ADR 0162 D1): an icon, a title, and — where a single fact dominates the
/// destination — that fact. The Settings hub was the first; the detail sheets' category rows are the
/// same row (ADR 0258).
///
/// **The value is optional on purpose (D3).** A row like *Song player* holds four unranked toggles;
/// electing one of them to display would be arbitrary and would misreport the screen. A blank
/// trailing slot is more honest than a confident summary of a quarter of the truth.
///
/// The value is usually words (`init(icon:title:value:)`). Where the fact is better shown than said —
/// a loop's colour, a drill's mastery dots — it is a view.
///
/// **At the accessibility text sizes the icon is written into the title's line**, as iOS's own Settings does (ADR 0440 D7).
/// In a column of its own it took a third of a small iPhone's row, and what was left broke *Routines* in two.
struct HubRow<Value: View>: View {
    let icon: String
    let title: String
    @ViewBuilder let value: () -> Value
    /// Grey, unless the screen says otherwise: Settings wears the theme (ADR 0316).
    @Environment(\.hubRowIconColor) private var iconColor
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        LabeledContent {
            value()
        } label: {
            if textSize.isAccessibilitySize {
                let symbol = Text(Image(systemName: icon)).foregroundStyle(iconColor)
                Text("\(symbol) \(Text(title).foregroundStyle(PocketColor.textPrimary))")
                    .accessibilityLabel(title)
            } else {
                Label {
                    Text(title).foregroundStyle(PocketColor.textPrimary)
                } icon: {
                    Image(systemName: icon)
                        .foregroundStyle(iconColor)
                }
            }
        }
    }
}

extension HubRow where Value == HubRowText {
    init(icon: String, title: String, value: String? = nil) {
        self.init(icon: icon, title: title) { HubRowText(text: value) }
    }
}

/// A hub row's value in words: secondary, one line, or nothing at all. At the accessibility text sizes it's under the title
/// where the two don't fit (`LabeledContent`), and has the lines it needs.
struct HubRowText: View {
    let text: String?

    var body: some View {
        if let text {
            Text(text)
                .foregroundStyle(PocketColor.textSecondary)
                .lineLimitUntilLarge(1)
        }
    }
}

/// The colour a hub row's icon is drawn in: grey by default, so a row reads as plain chrome. The Settings hub
/// sets the theme's Practice colour, the one place the theme colour is worn for its look rather than for a
/// meaning (ADR 0316).
private struct HubRowIconColorKey: EnvironmentKey {
    static let defaultValue: Color = PocketColor.textSecondary
}

extension EnvironmentValues {
    var hubRowIconColor: Color {
        get { self[HubRowIconColorKey.self] }
        set { self[HubRowIconColorKey.self] = newValue }
    }
}
