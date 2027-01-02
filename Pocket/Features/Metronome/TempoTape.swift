import SwiftUI

/// The **tempo tape** (ADR 0353 D2): a ruler of tempos under the number, dragged sideways. It replaced
/// the slider and its log scale. Every tempo is the same width, so a drag moves the tempo by the same
/// amount anywhere on it; the slider needed a log scale only because it fitted 30 to 300 into one
/// width, and a tape scrolls. Each Italian marking is written on the ruler where it begins, and left out where it
/// would run into the next one's (`nameFits`).
///
/// Drag the tape left for faster, as the numbers on the right come under the line. VoiceOver adjusts
/// it a tempo at a time.
struct TempoTape: View {
    let engine: StandaloneMetronomeEngine

    /// Every tempo's width on the ruler.
    nonisolated static let pointsPerBPM: CGFloat = 8
    /// The least room between a marking's name and the next one's, so the two never read as one word.
    nonisolated static let leastNameGap: CGFloat = 6

    /// The tempo when the finger came down; `nil` between drags.
    @State private var dragStart: Int?

    var body: some View {
        let bpm = engine.bpm
        Canvas { context, size in
            Self.draw(in: &context, size: size, bpm: bpm)
        }
        .frame(height: 66)
        // A ruler, so its height stays: larger than this, the names ran over the ticks and the numbers off the bottom
        // (ADR 0414 D5). The tempo over it grows, and VoiceOver reads both.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .mask {
            LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.18),
                                   .init(color: .black, location: 0.82), .init(color: .clear, location: 1)],
                           startPoint: .leading, endPoint: .trailing)
        }
        .overlay {
            Capsule()
                .fill(PocketColor.metronome)
                .frame(width: 3, height: 32)
                .offset(y: -3)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 2)
                .onChanged { value in
                    let start = dragStart ?? engine.bpm
                    dragStart = start
                    engine.setBPM(Self.bpm(from: start, translation: value.translation.width))
                }
                .onEnded { _ in dragStart = nil }
        )
        .sensoryFeedback(.selection, trigger: bpm) { _, _ in dragStart != nil }
        .accessibilityElement()
        .accessibilityLabel("Tempo")
        .accessibilityValue("\(bpm) BPM, \(engine.tempoMarking.name)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: engine.adjustBPM(by: 1)
            case .decrement: engine.adjustBPM(by: -1)
            @unknown default: break
            }
        }
    }

    /// The tempo a drag of `translation` points from `start` lands on, clamped to the metronome's
    /// range. Left is faster.
    nonisolated static func bpm(from start: Int, translation: CGFloat,
                                range: ClosedRange<Int> = StandaloneMetronomeEngine.bpmRange) -> Int {
        let moved = Int((-translation / pointsPerBPM).rounded())
        return min(range.upperBound, max(range.lowerBound, start + moved))
    }

    /// Whether a marking's name `width` points wide, beginning at `start`, ends clear of the next one's, which begins at
    /// `next`. Only *Larghetto*'s doesn't at the usual text size: *Adagio* begins 6 BPM after it, and they ran together.
    /// Its mark stays, and at those tempos the line under the number still says it.
    nonisolated static func nameFits(width: CGFloat, from start: Double, next: Double?) -> Bool {
        guard let next else { return true }
        return width + leastNameGap <= CGFloat(next - start) * pointsPerBPM
    }

    /// Ticks for every tempo in view, longer at fives and tens, numbers at the tens, and each marking's
    /// name where it begins. `bpm` sits under the line at the centre.
    private static func draw(in context: inout GraphicsContext, size: CGSize, bpm: Int) {
        let centre = size.width / 2
        let reach = Int(centre / pointsPerBPM) + 1
        let range = StandaloneMetronomeEngine.bpmRange
        let ink = PocketColor.textPrimary
        for tempo in max(range.lowerBound, bpm - reach)...min(range.upperBound, bpm + reach) {
            let position = centre + CGFloat(tempo - bpm) * pointsPerBPM
            let height: CGFloat = tempo % 10 == 0 ? 22 : (tempo % 5 == 0 ? 14 : 8)
            let tick = CGRect(x: position - 0.75, y: 34 - height / 2, width: 1.5, height: height)
            context.fill(Path(tick), with: .color(tempo % 5 == 0 ? ink : PocketColor.line(0.35)))
            if tempo % 10 == 0 {
                context.draw(Text("\(tempo)").font(.pocketMono(.caption2)).foregroundStyle(PocketColor.textSecondary),
                             at: CGPoint(x: position, y: 50), anchor: .top)
            }
        }
        let starts = TempoMarking.starts
        for (index, start) in starts.enumerated() where abs(start.from - Double(bpm)) <= Double(reach) {
            let position = centre + CGFloat(start.from - Double(bpm)) * pointsPerBPM
            context.fill(Path(CGRect(x: position, y: 0, width: 1.5, height: 12)), with: .color(PocketColor.metronome))
            let name = context.resolve(Text(start.marking.name).font(.futura(.caption2))
                .foregroundStyle(PocketColor.metronome))
            let next = starts.indices.contains(index + 1) ? starts[index + 1].from : nil
            let width = name.measure(in: CGSize(width: CGFloat.infinity, height: size.height)).width
            guard nameFits(width: width, from: start.from, next: next) else { continue }
            context.draw(name, at: CGPoint(x: position + 4, y: 0), anchor: .topLeading)
        }
    }
}
