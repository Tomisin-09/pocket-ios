import SwiftData
import XCTest
@testable import Pocket

/// Adding songs says when they couldn't be saved (ADR 0318 D9). No file is read: the model takes how a file is read, and
/// these hand it a song.
@MainActor
final class SongImportSavingTests: XCTestCase {

    private struct Unreadable: Error {}

    /// Reads any file as a song named after it, but for one called *Broken*.
    private func importer() -> SongImportModel {
        SongImportModel { url in
            let title = SongImporter.title(for: url)
            guard title != "Broken" else { throw Unreadable() }
            return SongImporter.Prepared(title: title, duration: 60, amplitudes: [0.5], bookmark: nil,
                                         sourceID: title, audioFileName: nil)
        }
    }

    private func files(_ names: String...) -> [URL] { names.map { URL(filePath: "/tmp/\($0).m4a") } }

    private func store() throws -> ModelContainer {
        try ModelContainer(for: Schema(PocketStore.models),
                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    func testEachSongIsSavedAsItLands() async throws {
        let store = try store()
        let model = importer()
        let outcome = await model.run(urls: files("Binta", "Broken", "Slow Bend"), into: ModelContext(store))
        XCTAssertEqual(outcome, SongImportSummary(imported: 2, failedNames: ["Broken"]))
        XCTAssertFalse(model.saveFailed)
        let titles = try ModelContext(store).fetch(FetchDescriptor<Song>()).map(\.title)
        XCTAssertEqual(titles.sorted(), ["Binta", "Slow Bend"])
    }

    func testOneSavedSongOpens() async throws {
        let model = importer()
        let outcome = await model.run(urls: files("Binta"), into: ModelContext(try store()))
        XCTAssertEqual(model.takeSongToOpen(after: outcome)?.title, "Binta")
    }

    /// A song that isn't saved doesn't open, which would say that it had been. While there's still no room, *Try
    /// again* still says so. Once there is, it saves the song, once, and opens it.
    func testASongThatCouldNotBeSavedOpensOnceItIs() async throws {
        let store = try FullPhone.store()
        let model = importer()
        FullPhone.fill()
        let outcome = await model.run(urls: files("Binta"), into: ModelContext(store))
        let saidSo = model.saveFailed
        let opened = model.takeSongToOpen(after: outcome)
        model.saveFailed = false        // the alert closing, before Try again runs
        let openedOnRetry = model.saveAgain()
        FullPhone.makeRoom()
        XCTAssertTrue(saidSo)
        XCTAssertNil(opened)
        XCTAssertNil(openedOnRetry)
        XCTAssertTrue(model.saveFailed, "and Try again says so too")

        XCTAssertEqual(model.saveAgain()?.title, "Binta")
        XCTAssertFalse(model.saveFailed)
        XCTAssertEqual(try ModelContext(store).fetch(FetchDescriptor<Song>()).map(\.title), ["Binta"])
    }

    func testTheNextImportStartsClean() async throws {
        let model = importer()
        let full = ModelContext(try ReadOnlyStore.container(for: PocketStore.models))
        _ = await model.run(urls: files("Binta"), into: full)
        XCTAssertTrue(model.saveFailed)
        _ = await model.run(urls: files("Slow Bend"), into: ModelContext(try store()))
        XCTAssertFalse(model.saveFailed)
    }
}
