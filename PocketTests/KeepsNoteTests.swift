import SwiftData
import SwiftUI
import UIKit
import XCTest
@testable import Pocket

/// **A routine's block keeps a note half written as it goes** (ADR 0400 D3), whatever took it away: Done, Skip, back a
/// block, its time running out, the routine being left. What those share is that its screen disappears.
@MainActor
final class KeepsNoteTests: XCTestCase {

    func testABlocksNoteIsKeptAsItGoes() async throws {
        let kept = try await journal(after: "Half a thought\n", inRoutine: true)
        XCTAssertEqual(kept.map(\.text), ["Half a thought"])
        XCTAssertEqual(kept.map(\.kind), [.ear], "it's kept under another kind than Save to Journal gives it")
    }

    func testSpacesAreNotANote() async throws {
        let kept = try await journal(after: " \n ", inRoutine: true)
        XCTAssertEqual(kept.map(\.text), [])
    }

    /// Outside a routine the screen has asked, and *Leave* was the answer.
    func testAScreenOfItsOwnKeepsNothing() async throws {
        let kept = try await journal(after: "Half a thought", inRoutine: false)
        XCTAssertEqual(kept.map(\.text), [])
    }

    private struct Kept { let text: String, kind: EntryKind }

    /// What's in the Journal once a block has gone with `words` in its note. Read out here: the entries themselves go
    /// when the store does, as this returns.
    private func journal(after words: String, inRoutine: Bool) async throws -> [Kept] {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let container = try ModelContainer(for: Schema(PocketStore.models),
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let drill = Exercise(name: "Trills")
        container.mainContext.insert(drill)
        let stage = Stage(note: words)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(
            rootView: Player(stage: stage, drill: drill, inRoutine: inRoutine).modelContainer(container))
        window.isHidden = false
        defer { window.isHidden = true }

        try await settle { stage.cameUp }
        XCTAssertTrue(stage.cameUp, "the block never came up")
        XCTAssertEqual(try container.mainContext.fetchCount(FetchDescriptor<JournalEntry>()), 0, "kept before it went")
        stage.showsBlock = false
        try await settle { stage.went }
        XCTAssertTrue(stage.went, "the block never went")
        return try container.mainContext.fetch(FetchDescriptor<JournalEntry>())
            .map { Kept(text: $0.text, kind: $0.kind) }
    }

    private func settle(_ done: () -> Bool) async throws {
        for _ in 0..<60 where !done() { try await Task.sleep(for: .milliseconds(50)) }
    }

    @MainActor @Observable fileprivate final class Stage {
        var note: String
        var showsBlock = true
        var cameUp = false
        var went = false
        init(note: String) { self.note = note }
    }

    private struct Player: View {
        @Bindable var stage: Stage
        let drill: Exercise
        let inRoutine: Bool
        var body: some View {
            VStack {
                if stage.showsBlock {
                    Text("Block")
                        .keepsNote($stage.note, of: .exercise(drill), as: .ear, when: inRoutine)
                        .onAppear { stage.cameUp = true }
                        .onDisappear { stage.went = true }
                }
            }
        }
    }
}
