import SwiftUI

/// What a run's staircase draws (`RoutineStairs`), as a value: a routine's block hands it to the list beside it
/// while the run is paused (`RoutineBlockAside`).
struct RunChart: Equatable {
    var plateaus: [CommandRamp.Plateau]
    var command: Int
    var unit: TempoUnit = .bpm
    /// The plateau the run has reached, or `nil` while it's stopped.
    var currentIndex: Int?
    var lengthLine: String?

    var stairs: RoutineStairs {
        RoutineStairs(plateaus: plateaus, command: command, tint: PocketColor.practice, unit: unit,
                      currentIndex: currentIndex, lengthLine: lengthLine)
    }

    /// *Step 3 of 5*, or `nil` for a run of one step or one that hasn't started.
    var stepLine: String? {
        guard currentIndex != nil else { return nil }
        return RunStepMarks(steps: plateaus.count, current: currentIndex)?.spoken
    }
}

/// The paused run's staircase in the right pane (ADR 0382 D4): where it got to, and what is left. In one column it
/// stands under the tempo (ADR 0371 D1). Here the tempo has the room under the board to itself, and nothing on the
/// left moves when Pause is pressed.
struct RunChartCard: View {
    let chart: RunChart
    let barHeight: CGFloat

    var body: some View {
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text("This run")
                    .font(.futura(.title3, weight: .bold))
                    .foregroundStyle(PocketColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                if let stepLine = chart.stepLine {
                    Text(stepLine)
                        .font(.futura(.subheadline))
                        .foregroundStyle(PocketColor.textSecondary)
                }
            }
            chart.stairs.barHeight(barHeight, largeWords: true)
        }
        .padding(RunPanes.sideCardPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .runSideCard()
    }
}
