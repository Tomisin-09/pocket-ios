import SwiftUI

extension View {
    /// A sheet's title, between its two buttons, which goes on two lines where they leave too little room for one. So does a page's
    /// that is named for what's on it: *Strumming — Down-Up Eighths* was *Strumming — Down-Up E…*.
    func sheetTitle(_ title: String) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { SheetTitle(title: title) }
            }
    }
}

/// On one line, or on two a little smaller (ADR 0440 D7). iOS cuts it instead: *Send this routine* was *Send this rout…* on an iPhone SE, and
/// *Send this…* in large text, where iOS 26's buttons grow and a bar's title doesn't.
struct SheetTitle: View {
    let title: String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            Text(title).font(.futura(.headline)).lineLimit(1)
            Text(title).font(.futura(.subheadline, weight: .semibold)).lineLimit(2).minimumScaleFactor(0.7)
                .multilineTextAlignment(.center)
        }
        // iOS gives a bar's title the height it would like, and both of these would like one line's: the second was shrunk, then cut, with room under it.
        .frame(minHeight: 40)
        .dynamicTypeSize(.large)    // the bar's own title doesn't grow past this either
        .accessibilityAddTraits(.isHeader)
    }
}
