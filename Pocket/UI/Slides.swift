import SwiftUI

extension AnyTransition {
    /// **Slides in from an edge as it fades in, or only fades where iOS's Reduce Motion is on** (ADR 0440 D9): a message along the
    /// bottom, the bar over a list while its rows are being picked, rows that open under a button.
    @MainActor static func slides(from edge: Edge) -> AnyTransition {
        UIAccessibility.isReduceMotionEnabled ? .opacity : .move(edge: edge).combined(with: .opacity)
    }
}
