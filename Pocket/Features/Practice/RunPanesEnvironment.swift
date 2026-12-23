import SwiftUI

// The sizes a run screen draws at (`RunPanes`), handed down to the shape and the tempo rather than through every
// view between them. A phone's by default, so nothing outside a run in two panes changes.

private struct RunShapeSizeKey: EnvironmentKey {
    static let defaultValue = RunShapeSize()
}

private struct RunReadoutSizeKey: EnvironmentKey {
    static let defaultValue = RunReadoutSize()
}

extension EnvironmentValues {
    /// How large the drill's shape is drawn: its fretboard, strumming lane or chord diagrams.
    var runShapeSize: RunShapeSize {
        get { self[RunShapeSizeKey.self] }
        set { self[RunShapeSizeKey.self] = newValue }
    }

    /// How large the tempo and the words under it are drawn.
    var runReadoutSize: RunReadoutSize {
        get { self[RunReadoutSizeKey.self] }
        set { self[RunReadoutSizeKey.self] = newValue }
    }
}
