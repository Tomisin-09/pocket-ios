import SwiftUI

// The hub's own action controls — the add-song toolbar button and the "Start today's session" CTA —
// split out of `HomeView.swift` so it stays under the 400-line ceiling (and the type within
// SwiftLint's `type_body_length`). The presentational cards live in `HomeCards.swift`.

extension HomeView {
    /// Solid green disc with a bold dark plus (`AddSongDisc`). Its enclosing `ToolbarItem` drops the iOS 26 shared glass
    /// background so the disc reads as a flat fill.
    var addSongButton: some View {
        Button { root.importingSong = true } label: { AddSongDisc() }
            .accessibilityLabel("Add a song")
    }

    /// The **primary** home action (planner, ADR 0046/0015): the filled CTA that pushes the question
    /// screen. The same view Practice draws (`TodaySessionButton`, ADR 0354 D7), with the plan's lock.
    var startTodaySessionCard: some View {
        TodaySessionButton(showsLock: plan.showsPlanLocks)
    }
}
