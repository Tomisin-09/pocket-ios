import SwiftUI
import XCTest
@testable import Pocket

/// The sheets that take a page on an iPad, and the screens they push (ADR 0382 D4). A page is as wide as 936 pt, so
/// their rows stand in the column every other list does.
extension ReadablePageTests {

    func testAddingToARoutineAndANewExercise() async throws {
        context.insert(Song.sample())
        for (index, template) in [ExerciseTemplate.basic, .strumming, .picking, .scales].enumerated() {
            context.insert(Exercise(name: "Drill \(index + 1)", template: template))
        }
        let shape = Exercise(name: "Scale run", template: .scales)
        context.insert(shape)
        let rows = (1...9).map {
            PickRow(id: "\($0)", title: "Drill \($0)", context: nil, progress: "80 BPM", pick: {})
        }
        let groups = (1...8).map { PickGroup(id: "\($0)", title: "Picking \($0)", icon: "repeat", rows: rows) }
        try await fillsTheColumn(AddRoutineUnitSheet(), "Adding to a routine")
        try await fillsTheColumn(GroupPickList(title: "Exercises", groups: groups, allRows: rows), "Its groups")
        try await fillsTheColumn(UnitPickList(title: "Picking", rows: rows), "A group's drills")
        try await fillsTheColumn(NewExerciseSheet { _ in }, "New exercise")
        try await fillsTheColumn(NewExerciseSheet(fixedTemplate: .scales) { _ in }, "New scales")
        try await fillsTheColumn(NewExerciseSheet(fixedTemplate: .quiz) { _ in }, "New puzzles")
        try await fillsTheColumn(ExerciseShapeSheet(exercise: shape), "Edit shape")
    }

    /// A song's details, and what they push. Some of those have a row or two, so they're looked for from the top.
    func testASongsDetails() async throws {
        let song = Song.sample(), top = 96..<300
        context.insert(song)
        try await fillsTheColumn(SongDetailsSheet(song: song), "Song details")
        try await fillsTheColumn(SongExercisesScreen(song: song), "A song's exercises", rows: top)
        try await fillsTheColumn(SongProgressScreen(song: song), "A song's progress", rows: top)
        try await fillsTheColumn(SongCollectionsScreen(song: song), "A song's collections", rows: top)
        try await fillsTheColumn(ReferencesScreen(owner: song, accent: PocketColor.library), "A song's references",
                                 rows: top)
        try await fillsTheColumn(SongAudioScreen(song: song) { _ in throw CancellationError() }, "A song's file",
                                 rows: top)
    }

    func testTheProgressionPickerAndItsBar() async throws {
        let picker = ProgressionPickerSheet(existingCount: 0, onInsert: { _, _ in }, onSaveChord: { _ in })
        try await fillsTheColumn(picker, "Use a progression")
        try await fillsTheColumn(picker, "Add chords, under it", rows: 736..<764)
    }

    /// Over the song player with the phone on its side, they keep the phone's width.
    func testTheSheetsKeepATurnedPhonesWidth() async throws {
        let song = Song.sample(), shape = Exercise(name: "Scale run", template: .scales)
        context.insert(song)
        context.insert(shape)
        let picker = ProgressionPickerSheet(existingCount: 0, onInsert: { _, _ in }, onSaveChord: { _ in })
        try await fillsATurnedPhone(SongDetailsSheet(song: song), "Song details")
        try await fillsATurnedPhone(SongProgressScreen(song: song), "A song's progress")
        try await fillsATurnedPhone(NewExerciseSheet(fixedTemplate: .scales) { _ in }, "New scales")
        // Above the bar, whose ground is as wide as the window. It starts at 299 on a phone and 313 on an iPad.
        try await fillsATurnedPhone(picker, "Use a progression", rows: 130..<290)
        // The button's own rows: above and below it the list shows through the bar.
        try await fillsATurnedPhone(picker, "Add chords, under it", rows: 318..<350, inside: 64..<810)
    }
}
