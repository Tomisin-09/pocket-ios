import Foundation

/// **A file the app and the widgets share**, in a folder of their own in the App Group (0186 D9).
///
/// **A field added later must be optional.** A widget can meet a file an older Red Moon wrote, and one missing key fails
/// the whole read.
protocol WidgetFile: Codable, Equatable {
    static var fileName: String { get }
    /// The one in `folder`, or `nil` when there isn't one or it can't be read. Each decodes itself by name:
    /// `scripts/check-archive.py` finds what older files have to open by the names it's decoded by, and `Self` isn't one.
    static func read(from folder: URL) -> Self?
}

extension WidgetFile {
    static func data(in folder: URL) -> Data? { try? Data(contentsOf: folder.appending(path: fileName)) }

    /// Replace the one in `folder`, unless it says all this already. `true` when it changed, which is when the widgets need
    /// drawing again.
    ///
    /// Atomic, so a widget never reads half of one. The folder stays out of backups (0186 D9): it's worked out
    /// again each time the app is left, and nobody misses a restored widget.
    func write(to folder: URL) throws -> Bool {
        guard Self.read(from: folder) != self else { return false }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var unsaved = URLResourceValues()
        unsaved.isExcludedFromBackup = true
        var kept = folder
        try kept.setResourceValues(unsaved)
        try JSONEncoder().encode(self).write(to: folder.appending(path: Self.fileName), options: .atomic)
        return true
    }
}
