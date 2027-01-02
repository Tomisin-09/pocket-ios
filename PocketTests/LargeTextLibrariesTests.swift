import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// **The libraries, a routine, and *Add to routine* in large text** (ADR 0440 D7), on an iPhone SE. At 312% a favourite was
/// *Mornin / g Routin / e*, and at 235% one of the five things there are to add was *Improvis / e*.
@available(iOS 18.0, *)
@MainActor
final class LargeTextLibrariesTests: XCTestCase {

    override func setUp() async throws { try skipBeforeTextsSayHowTheyCameOut() }

    /// A favourite, whose star had a column of its own between the name and the edge.
    func testAFavouriteRoutinesNameIsWholeInTheLibrary() throws {
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: .init(isStoredInMemoryOnly: true))
        let routine = Routine(name: "Morning Routine")
        routine.isFavorite = true
        container.mainContext.insert(routine)
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "LargeTextLibrariesTests"))
        let reminder = PracticeReminder(defaults: defaults, centre: nil)
        for text in DynamicTypeSize.allCases {
            let page = NavigationStack { RoutineLibraryView() }.modelContainer(container).environment(reminder)
            let screen = try DrawnScreen(page, size: CGSize(width: 375, height: 2_000), text: text)
            defer { screen.close() }
            // In large text the star and the arrow are written after it, each a space and one letter more.
            let name = "Morning Routine" + (text.isAccessibilitySize ? "    " : "")
            XCTAssertEqual(screen.read().broken(saying: [name]), [], "at \(text)")
        }
    }

    func testARoutinesLengthIsWhole() throws {
        for text in DynamicTypeSize.allCases {
            let screen = try DrawnScreen(List { EstimatedLengthRow(minutes: 12) },
                                         size: CGSize(width: 375, height: 667), text: text)
            defer { screen.close() }
            XCTAssertEqual(screen.read().broken(saying: ["Estimated length", "~12 min"]), [], "at \(text)")
        }
    }

    /// In a list, which insets it by 40 and adds an arrow.
    func testWhatThereIsToAddToARoutineIsWhole() throws {
        let kinds = [("Exercises", "By template"), ("Loops", "By song"), ("Songs", "Play along"),
                     ("Active listening", "Hum & sing a loop"), ("Improvise", "Jam over a backing track"),
                     ("All exercises", nil), ("Strumming", nil)]
        for (title, line) in kinds {
            let row = PickCountRow(icon: "metronome", title: title, line: line, count: 128).padding(.trailing, 28)
            try assertWholeInLargeText(row, says: [title, "128"] + [line].compactMap { $0 }, title, margin: 40)
        }
    }

    /// The ways to start a goal, each with its arrow after its name: a space and a letter more.
    func testWhatAGoalCanStartFromIsWhole() throws {
        for template in GoalTemplateLibrary.all {
            let row = StartingPointRow(icon: template.iconName, title: template.title, line: template.blurb)
            try assertWholeInLargeText(row, says: [template.title + "  ", template.blurb], template.title)
        }
    }

    /// What kind of exercise it is, beside the word *Template* or under it. At 235% it was *Strum / ming*.
    func testAnExercisesKindIsWhole() throws {
        for kind in ExerciseTemplate.allCases {
            for margin in [36, 63.5] {      // a form's row on an iPhone SE, and on one with its display zoomed
                try assertWholeInLargeText(ExerciseKindRow(template: kind), says: ["Template", kind.displayName],
                                           "\(kind)", margin: margin)
            }
        }
    }

    /// At 312% these were *Strumm / ing* and *Student / s*, in the middle one of three columns.
    func testANameBesideASymbolIsWhole() throws {
        for kind in ExerciseTemplate.allCases {
            let says = [kind.displayName + "  ", kind.blurb]
            try assertWholeInLargeText(ExerciseTemplateRow(template: kind), says: says, "\(kind)")
        }
        for name in ["Students", "Technique", "Warm-ups"] {
            let row = FolderRow(name: name, itemCount: 128, countLabel: "128 exercises") {}
            try assertWholeInLargeText(row, says: [name + "  ", "128 exercises"], name)
        }
    }

    /// *Afterno / on*, beside its minutes.
    func testAPartOfTheDayIsWhole() throws {
        for part in PracticeRhythm.PartOfDay.allCases {
            let row = WhenYouPlayRow(title: part.name, detail: part.hours, figure: "1,300 min", fraction: 1)
            try assertWholeInLargeText(row, says: [part.name, part.hours, "1,300 min"], part.name)
        }
    }

    /// A song's name is the file's, and some are long. It was cut after two lines.
    func testTheSongsBeingAddedAreWhole() throws {
        let names = ["The Long Way Home, live at the Jazz Cafe", "Slow Bend"]
        var batch = SongImportBatch(names: names)
        batch.added(0)
        for text in DynamicTypeSize.allCases where text.isAccessibilitySize {
            let screen = try DrawnScreen(SongImportSheet(batch: batch) { _ in },
                                         size: CGSize(width: 375, height: 1_200), text: text)
            defer { screen.close() }
            let read = screen.read(), says = [names[0] + "  ", names[1]]
            XCTAssertEqual(read.lettersOfWhatIsCut, [], "at \(text)")
            XCTAssertEqual(read.broken(saying: says, hyphens: text > .accessibility3), [], "at \(text)")
        }
    }

    /// What the field asks, and the button under it, which said *Save to Jo…*.
    func testANotesQuestionAndItsButtonAreWhole() throws {
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: .init(isStoredInMemoryOnly: true))
        let exercise = Exercise(name: "Spider"), asks = "What did you get through? What stayed hard?"
        container.mainContext.insert(exercise)
        let note = JournalNoteComposer(owner: .exercise(exercise), kind: .note, header: "Note what happened",
                                       placeholder: asks, style: .card, draft: .constant(""))
        let says = ["Note what happened", asks, "Save to Journal"]
        try assertWholeInLargeText(note.modelContainer(container), says: says, "a note")
    }

    /// A heading that stays at the top of a plain list has the songs go by under it, and no background to hide them. In large
    /// text it's as tall as a song, and goes by with them.
    func testTheLibrarysHeadingsGoWithTheirSongsInLargeText() throws {
        for text in DynamicTypeSize.allCases {
            let list = List {
                CollapsibleLibrarySection(title: "The Night Trains", count: 3, isExpanded: .constant(true),
                                          isInPlainList: true) { Text("Slow Bend") }
            }
            .listStyle(.plain)
            let screen = try DrawnScreen(list, size: CGSize(width: 375, height: 667), text: text)
            defer { screen.close() }
            // In large text how many there are is written after the name.
            let heading = "The Night Trains" + (text.isAccessibilitySize ? "  " : "")
            XCTAssertEqual(screen.read().broken(saying: [heading, "Slow Bend"]), [], "\(text)")
            let staying = screen.all(UICollectionView.self)
                .flatMap { $0.visibleSupplementaryViews(ofKind: UICollectionView.elementKindSectionHeader) }
                .filter { $0.bounds.height > 1 }
            XCTAssertEqual(staying.count, text.isAccessibilitySize ? 0 : 1, "\(text)")
        }
    }
}
