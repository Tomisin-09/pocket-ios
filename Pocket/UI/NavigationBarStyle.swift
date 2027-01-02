import SwiftUI
import UIKit

/// One global navigation-bar **title** style: render every `.navigationTitle` in **Futura-Bold**
/// (ADR 0110), applied once at launch via the `UINavigationBar.appearance()` proxy. SwiftUI has no
/// native hook to swap the title face, so a UIKit appearance proxy is the single lever — it catches
/// every screen, and every future one, for free. **Only the title text font changes**: the bar's
/// background is left at the system default material (the app sets no `.toolbarBackground` anywhere,
/// so there is nothing for the proxy to clash with).
///
/// The two screens that hand-roll a `.principal` toolbar item in Futura — Home's wordmark and
/// `MetronomeView`'s header — supply their own centre view, so they're unaffected.
///
/// **Called again when the words change** (ADR 0440 D5): a proxy only reaches a bar made after it, so the
/// bars already up are dressed too.
///
/// **Reversibility:** this whole file plus its call site (`TextFaces.use`) is the entire footprint — delete both
/// to revert. Large titles are gated on a single line (`largeTitleTextAttributes`) so they can be
/// dropped alone if they read wrong at 34pt.
enum NavigationBarStyle {
    /// Install the title appearance on the shared `UINavigationBar` proxy, and on any bar already on screen.
    /// First called early at launch, before there is one.
    @MainActor
    static func apply() {
        let ink = UIColor(named: "Ink") ?? .label
        // Futura-Bold at the title / large-title anchor sizes, `UIFontMetrics`-scaled so Dynamic Type
        // still grows them. Sizes mirror `Font.uiSizes` (.headline 17, .largeTitle 34) in DesignTokens.
        let titleAttributes: [NSAttributedString.Key: Any] =
            [.font: scaledFont(size: 17, textStyle: .headline), .foregroundColor: ink]
        let largeTitleAttributes: [NSAttributedString.Key: Any] =
            [.font: scaledFont(size: 34, textStyle: .largeTitle), .foregroundColor: ink]

        // The material bar shown when content scrolls under it — keep the system default background,
        // change only the title font.
        let standard = UINavigationBarAppearance()
        standard.configureWithDefaultBackground()
        standard.titleTextAttributes = titleAttributes
        standard.largeTitleTextAttributes = largeTitleAttributes

        // The flat, transparent bar at rest (scroll edge) — same title font, no material.
        let scrollEdge = UINavigationBarAppearance()
        scrollEdge.configureWithTransparentBackground()
        scrollEdge.titleTextAttributes = titleAttributes
        scrollEdge.largeTitleTextAttributes = largeTitleAttributes

        for bar in [UINavigationBar.appearance()] + UIApplication.shared.allOnScreen(UINavigationBar.self) {
            bar.standardAppearance = standard
            bar.compactAppearance = standard
            bar.scrollEdgeAppearance = scrollEdge
            bar.compactScrollEdgeAppearance = scrollEdge
        }
    }

    /// The bold font at `size`, scaled for `textStyle` via `UIFontMetrics` so Dynamic Type still grows it.
    @MainActor
    private static func scaledFont(size: CGFloat, textStyle: UIFont.TextStyle) -> UIFont {
        UIFontMetrics(forTextStyle: textStyle).scaledFont(for: TextFace.shared.choice.uiFont(size: size, isBold: true))
    }
}

extension UIApplication {
    /// Every view of a kind in the app's windows now, for a style that a proxy would only give to the next one made.
    func allOnScreen<Kind: UIView>(_ kind: Kind.Type) -> [Kind] {
        func found(in view: UIView) -> [Kind] {
            (view as? Kind).map { [$0] } ?? view.subviews.flatMap(found)
        }
        return connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).flatMap(found)
    }
}

extension View {
    /// A sheet's title, between its two buttons, that gets a little smaller before it's cut short: *Add this progression?*
    /// is wider than the room iOS 26 leaves it.
    func sheetTitle(_ title: String) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title)
                        .font(.futura(.headline))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .dynamicTypeSize(.large)    // the bar's own title doesn't grow past this either
                        .accessibilityAddTraits(.isHeader)
                }
            }
    }
}
