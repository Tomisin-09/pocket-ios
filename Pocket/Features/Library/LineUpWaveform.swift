import SwiftUI

/// A stretch of the player's recording with the sent loops over it (ADR 0395 D7), drawn as the song player draws its
/// own: bars on a line, a softer mirror under them, and each loop a band in its colour.
///
/// The song player's canvas needs the song's loops as models, and gestures. This one shows places that aren't loops yet
/// and is only ever looked at, so VoiceOver reads the list under it instead.
struct LineUpWaveform: View {

    struct Band: Equatable {
        var name: String
        var start: TimeInterval
        /// `nil` for a marker, which is a line.
        var end: TimeInterval?
        var color: Color
    }

    let samples: [Double]
    let duration: TimeInterval
    let window: ClosedRange<TimeInterval>
    let bands: [Band]

    @ScaledMetric(relativeTo: .footnote) private var nameHeight: CGFloat = 22

    var body: some View {
        VStack(spacing: 8) {
            Canvas { context, size in
                let area = CGRect(x: 0, y: nameHeight, width: size.width, height: size.height - nameHeight)
                for band in bands { drawFill(band, in: context, area) }
                drawBars(in: context, area)
                for (index, band) in bands.enumerated() {
                    drawEdges(band, room: room(after: index, area), in: context, area)
                }
            }
            .frame(height: 112 + nameHeight)
            TimeRuler(start: window.lowerBound, end: window.upperBound)
        }
        .padding(14)
        .background(panelBackground)
        // A picture of what the list says in words, whose times can't grow past the width there is.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityHidden(true)
    }

    private func across(_ seconds: TimeInterval, _ area: CGRect) -> CGFloat {
        CGFloat((seconds - window.lowerBound) / max(window.upperBound - window.lowerBound, 0.001)) * area.width
    }

    /// The band inside the picture, or `nil` when it's off it.
    private func span(of band: Band, _ area: CGRect) -> CGRect? {
        let from = max(0, across(band.start, area)), upTo = min(area.width, across(band.end ?? band.start, area))
        guard upTo >= from, from <= area.width else { return nil }
        return CGRect(x: from, y: area.minY, width: upTo - from, height: area.height)
    }

    private func drawFill(_ band: Band, in context: GraphicsContext, _ area: CGRect) {
        guard band.end != nil, let rect = span(of: band, area) else { return }
        context.fill(Path(rect), with: .color(band.color.opacity(0.2)))
    }

    /// Its two sides and its base, and its name over it.
    private func drawEdges(_ band: Band, room: CGFloat, in context: GraphicsContext, _ area: CGRect) {
        guard let rect = span(of: band, area) else { return }
        let sides = band.end == nil ? [rect.minX] : [rect.minX, max(rect.minX, rect.maxX - 2)]
        for side in sides {
            context.fill(Path(CGRect(x: side, y: rect.minY, width: 2, height: rect.height)), with: .color(band.color))
        }
        if band.end != nil {
            let base = CGRect(x: rect.minX, y: rect.maxY - 4, width: rect.width, height: 4)
            context.fill(Path(base), with: .color(band.color))
        }
        let name = Text(band.name).font(.futura(.footnote)).foregroundStyle(band.color)
        context.draw(name, in: CGRect(x: rect.minX, y: 0, width: room, height: nameHeight))
    }

    /// How far a name can run: to the next band, or the edge.
    private func room(after index: Int, _ area: CGRect) -> CGFloat {
        let from = max(0, across(bands[index].start, area))
        let next = bands.map { across($0.start, area) }.filter { $0 > from + 1 }.min() ?? area.width
        return max(0, min(next, area.width) - from - 4)
    }

    private func drawBars(in context: GraphicsContext, _ area: CGRect) {
        guard samples.count > 1, duration > 0 else { return }
        let first = Int((window.lowerBound / duration * Double(samples.count)).rounded(.down))
        let last = Int((window.upperBound / duration * Double(samples.count)).rounded(.up))
        let shown = max(0, first)..<min(samples.count, max(first + 1, last))
        guard !shown.isEmpty else { return }
        let secondsEach = duration / Double(samples.count)
        let pitch = CGFloat(secondsEach / (window.upperBound - window.lowerBound)) * area.width
        let group = WaveformBars.groupSize(sourcePitch: Double(pitch), targetPitch: 5)
        let bars = WaveformBars.bucketedMean(Array(samples[shown]), group: group)
        let width = max(1.5, min(pitch * CGFloat(group) - 1.5, 10))
        let axis = area.minY + area.height * 0.66
        for (index, amplitude) in bars.enumerated() {
            let left = across(Double(shown.lowerBound + index * group) * secondsEach, area)
            let height = max(1.5, CGFloat(WaveformAmplitude.display(amplitude)) * (axis - area.minY - 6))
            let bar = CGRect(x: left, y: axis - height, width: width, height: height)
            context.fill(Path(roundedRect: bar, cornerRadius: min(2, width / 2)), with: .color(PocketColor.waveformBar))
            let mirror = CGRect(x: left, y: axis, width: width, height: min(height * 0.42, area.maxY - axis - 5))
            context.fill(Path(roundedRect: mirror, cornerRadius: min(2, width / 2)),
                         with: .color(PocketColor.waveformBar.opacity(0.35)))
        }
    }
}
