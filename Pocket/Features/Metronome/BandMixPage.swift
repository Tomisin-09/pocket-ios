import SwiftUI

/// The band sheet's **Mix** (ADR 0353 D5): a fader and a power button for each part. Levels set the
/// parts against each other; the phone's volume sets the whole band.
///
/// On an exercise (ADR 0368 D5, 0369 D7) the click goes off only while another part plays: with nothing
/// else playing, its power button is dimmed and a line under the first says why. Turned off, it still counts
/// you in, and the line says that (`clickLine`).
///
/// At the accessibility text sizes the page scrolls, with the faders at their shortest: the lines are read
/// whole there, rather than cut short to leave the faders their room.
struct BandMixPage: View {
    let engine: StandaloneMetronomeEngine
    let drone: MetronomeDrone
    /// `nil` leaves the chords' fader out.
    let chords: MetronomeChords?
    let groove: MetronomeGroove
    @Environment(\.dynamicTypeSize) private var typeSize

    private var tint: Color { engine.bandHost.tint }

    var body: some View {
        if typeSize.isAccessibilitySize {
            ScrollView { page }.scrollsPastItsButtons()
        } else {
            page
        }
    }

    /// The faders hang from just under the lines (ADR 0358 D8), as long as `MixFader.longest`: stretched
    /// to fill the full-height sheet they read too long, and at 150 pt, centred, lost in it.
    private var page: some View {
        VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Set each part against the others. The volume buttons set the whole band.")
                if !engine.clickLines.isEmpty { clickLine }
            }
            .font(.futura(.footnote))
            .foregroundStyle(PocketColor.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(alignment: .top, spacing: 8) {
                MixFader(name: "Click", level: engine.clickLevel, isOn: !engine.clickMuted, tint: tint,
                         canToggle: engine.clickMuted || engine.clickCanGoOff,
                         set: engine.setClickLevel, toggle: { engine.setClickMuted(!engine.clickMuted) })
                MixFader(name: "Drone", level: drone.settings.level, isOn: drone.settings.isOn, tint: tint,
                         set: { level in drone.change { $0.level = level } },
                         toggle: { drone.change { $0.isOn.toggle() } })
                if let chords {
                    MixFader(name: "Chords", level: chords.settings.level, isOn: chords.settings.isOn, tint: tint,
                             set: { level in chords.change { $0.level = level } },
                             toggle: { chords.change { $0.isOn.toggle() } })
                }
                MixFader(name: "Groove", level: groove.settings.level, isOn: groove.settings.isOn, tint: tint,
                         set: { level in groove.change { $0.level = level } },
                         toggle: { groove.change { $0.isOn.toggle() } })
                if let notes = engine.notes, notes.line != nil {
                    MixFader(name: "Notes", level: notes.settings.level, isOn: notes.settings.isOn, tint: tint,
                             set: { level in notes.change { $0.level = level } },
                             toggle: { notes.change { $0.isOn.toggle() } })
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 24)
    }
}

private extension BandMixPage {
    /// The line about the click, in a place that's kept while there's nothing to say. A line that came as a power button was
    /// tapped moved the button down, and the next tap there could land on the fader above it.
    var clickLine: some View {
        ZStack(alignment: .topLeading) {
            ForEach(engine.clickLines, id: \.self) { Text($0).hidden().accessibilityHidden(true) }
            if let line = engine.clickLine { Text(line) }
        }
    }
}

/// One part's level, as a vertical fader, with its power button and name under it. The fader is
/// `longest` where the page has the room, as on a 6.3-inch phone, and gives way to `shortest` where it
/// hasn't (a small phone, large text).
private struct MixFader: View {
    let name: String
    let level: Float
    let isOn: Bool
    let tint: Color
    /// Whether the power button can be tapped: an exercise's click can't go off alone (ADR 0368 D5).
    var canToggle = true
    let set: (Float) -> Void
    let toggle: () -> Void

    private static let longest: CGFloat = 310
    private static let shortest: CGFloat = 150
    private let thumb: CGFloat = 28
    private var percent: Int { Int((level * 100).rounded()) }

    var body: some View {
        VStack(spacing: 6) {
            // Shrinks rather than breaking in two, as the name under the fader does: with a fifth fader the columns are
            // narrower than *100%* at the largest text sizes.
            Text("\(percent)%")
                .font(.pocketMono(.footnote))
                .foregroundStyle(PocketColor.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
            GeometryReader { space in fader(height: space.size.height) }
                .frame(width: 44)
                .frame(minHeight: Self.shortest, maxHeight: Self.longest)
            Button(action: toggle) {
                Image(systemName: "power")
                    .font(.futura(.caption, weight: .bold))
                    .foregroundStyle(isOn ? PocketColor.background : PocketColor.textSecondary)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its circle doesn't grow
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(isOn ? tint : .clear))
                    .overlay(Circle().strokeBorder(isOn ? .clear : PocketColor.line(0.5),
                                                   lineWidth: 1.5))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plainInSheet)
            .disabled(!canToggle)
            .opacity(canToggle ? 1 : 0.4)
            .symbolButton(name, "power")
            .accessibilityValue(isOn ? "On" : "Off")
            .accessibilityAddTraits(.isToggle)
            // Shrinks rather than being cut short, as the band row's names do (ADR 0363 D9): at the largest
            // text sizes a column is narrower than *Groove*.
            Text(name)
                .font(.futura(.subheadline))
                .foregroundStyle(isOn ? PocketColor.textPrimary : PocketColor.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
        }
        .frame(maxWidth: .infinity)
    }

    private func fader(height: CGFloat) -> some View {
        let travel = height - thumb
        return ZStack(alignment: .bottom) {
            Capsule().fill(PocketColor.textPrimary.opacity(0.12)).frame(width: 6)
            Capsule()
                .fill(isOn ? tint : PocketColor.textSecondary)
                .frame(width: 6, height: max(6, height * CGFloat(level)))
            Circle()
                .fill(Color.white)
                .overlay(Circle().strokeBorder(PocketColor.line(0.15), lineWidth: 1.5))
                .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                .frame(width: thumb, height: thumb)
                .offset(y: -travel * CGFloat(level))
        }
        .frame(width: 44, height: height)
        .opacity(isOn ? 1 : 0.4)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onChanged { value in
            set(Float(min(1, max(0, (travel + thumb / 2 - value.location.y) / travel))))
        })
        .accessibilityElement()
        .accessibilityLabel("\(name) level")
        .accessibilityValue("\(percent) percent")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: set(min(1, level + 0.05))
            case .decrement: set(max(0, level - 0.05))
            @unknown default: break
            }
        }
    }
}

extension StandaloneMetronomeEngine {
    private static let clickCountsInLine = "The click still counts you in."
    private static let clickNeedsAnotherLine = "The click turns off while another part plays."
    private static let drumsRestLine = "The drums are resting, so the click stays on."

    /// The Mix page's line about the click: that it still counts you in while it's turned off (ADR 0423 D3), or why it can't
    /// be. `nil` with nothing to say.
    var clickLine: String? {
        guard clickMuted else { return clickStaysOnLine }
        return clickHasACountIn ? Self.clickCountsInLine : nil
    }

    /// Every line it may come to say here, so that the page can keep a place for the longest of them.
    var clickLines: [String] {
        (clickHasACountIn ? [Self.clickCountsInLine] : [])
            + (bandHost == .exercise ? [Self.clickNeedsAnotherLine, Self.drumsRestLine] : [])
    }

    /// The metronome counts in to a ramp and nothing else.
    private var clickHasACountIn: Bool {
        AppSettings.countInEnabled && (bandHost == .exercise || automatorEnabled)
    }

    /// Why the click's button on the Mix page does nothing, or `nil` where it works. Drums that are switched on but
    /// rest in this meter don't count as playing (ADR 0389 D3), and their own button is lit, so the line says so.
    var clickStaysOnLine: String? {
        if clickCanGoOff { return nil }
        return groove?.settings.isOn == true ? Self.drumsRestLine : Self.clickNeedsAnotherLine
    }
}
