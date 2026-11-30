#if DEBUG
import Foundation
import Observation

/// The audition screen's state (ADR 0327): the recordings copied in, what was measured in each, and the
/// player that sounds them.
@MainActor
@Observable
final class SampleAuditionModel {

    /// One file, as read.
    struct Entry: Identifiable, Sendable {
        let id: String
        let name: SampleName
        let source: SampleSourceFormat?
        let analysis: SampleAnalysis?
        let error: String?

        var checks: [SampleAnalysis.Check] {
            analysis?.checks(expectsPitch: name.expectedFrequency != nil) ?? []
        }
    }

    private(set) var groups: [SampleGroup] = []
    private(set) var entries: [String: Entry] = [:]
    private(set) var loading = false
    var problem: String?
    let player = SampleAuditionPlayer()

    func reload() async {
        loading = true
        defer { loading = false }
        let urls = SampleAuditionStore.files()
        let read = await Task.detached(priority: .userInitiated) { urls.map(Self.read) }.value
        var samples: [String: [Float]] = [:]
        var entries: [String: Entry] = [:]
        for (entry, decoded) in read {
            entries[entry.id] = entry
            if let decoded { samples[entry.id] = decoded }
        }
        let groups = SampleGroup.groups(fileNames: entries.keys.filter { samples[$0] != nil })
        self.entries = entries
        self.groups = groups
        player.load(samples: samples, kits: Dictionary(uniqueKeysWithValues: groups.map { ($0.id, $0.kit) }))
    }

    func add(_ urls: [URL]) async {
        let failures = SampleAuditionStore.add(urls)
        problem = failures.isEmpty ? nil : "Couldn't copy " + failures.joined(separator: ", ") + "."
        await reload()
    }

    func removeAll() async {
        player.stop()
        SampleAuditionStore.removeAll()
        await reload()
    }

    /// Files that couldn't be decoded, which have no group to be listed in.
    var unreadable: [Entry] {
        entries.values.filter { $0.error != nil }.sorted { $0.id < $1.id }
    }

    private nonisolated static func read(_ url: URL) -> (Entry, [Float]?) {
        let name = SampleName(fileName: url.lastPathComponent)
        do {
            let loaded = try SampleFileLoader.load(url)
            let analysis = SampleAnalysis.measure(loaded.samples, sampleRate: SampleFileLoader.sampleRate,
                                                  expectedFrequency: name.expectedFrequency)
            return (Entry(id: url.lastPathComponent, name: name, source: loaded.source, analysis: analysis,
                          error: nil), loaded.samples)
        } catch {
            return (Entry(id: url.lastPathComponent, name: name, source: nil, analysis: nil,
                          error: error.localizedDescription), nil)
        }
    }
}

/// Where the audition keeps its copies: a folder in Caches, so the files survive a relaunch on the day
/// and the system may clear them later. Picked files are copied in, never read in place: a
/// security-scoped file read lazily can fail on a device only (the trap the song import hit).
enum SampleAuditionStore {

    static func directory(_ fileManager: FileManager = .default) throws -> URL {
        let caches = try fileManager.url(for: .cachesDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        let folder = caches.appending(path: "SampleAudition", directoryHint: .isDirectory)
        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    static func files(_ fileManager: FileManager = .default) -> [URL] {
        guard let folder = try? directory(fileManager),
              let urls = try? fileManager.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) else {
            return []
        }
        return urls.filter { !$0.hasDirectoryPath }.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    /// Copy each picked file in, replacing one of the same name. Returns the names that failed.
    static func add(_ urls: [URL], _ fileManager: FileManager = .default) -> [String] {
        guard let folder = try? directory(fileManager) else { return urls.map(\.lastPathComponent) }
        var failed: [String] = []
        for url in urls {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            let target = folder.appending(path: url.lastPathComponent)
            do {
                if fileManager.fileExists(atPath: target.path) { try fileManager.removeItem(at: target) }
                try fileManager.copyItem(at: url, to: target)
            } catch {
                failed.append(url.lastPathComponent)
            }
        }
        return failed
    }

    static func removeAll(_ fileManager: FileManager = .default) {
        for url in files(fileManager) { try? fileManager.removeItem(at: url) }
    }
}
#endif
