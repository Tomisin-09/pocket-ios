import SwiftUI

/// The screen a Toolkit row opens (ADR 0235 D6): one switch, which the Home tile beside Toolkit shared
/// until it became Quizzes (ADR 0378 D7). Each sets the Toolkit's colour itself.
struct ToolkitDestination: View {
    let section: ToolkitSection

    var body: some View {
        switch section {
        case .myChords: MyChordsView()
        case .myProgressions: MyProgressionsView()
        case .myTabs: MyTabsView()
        case .references: ReferencesLibraryView()
        case .tuner: TunerView().showsTuner()
        case .glossary: GlossaryView()
        case .help: FAQView()
        }
    }
}
