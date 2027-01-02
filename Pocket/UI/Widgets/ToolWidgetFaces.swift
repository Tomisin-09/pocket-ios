import AppIntents
import SwiftUI

/// **The Metronome, on the Home Screen** (ADR 0396 D3): what it last played, and a ▶ that starts the click, or a ■ that
/// stops it, with Red Moon left closed (ADR 0405).
struct MetronomeWidgetFace: View {
    let click: WidgetSnapshot.LastClick
    let look: WidgetLook

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                WidgetBadge(symbol: "metronome", ink: look.color(.metronome), fill: look.color(.metronomeCircleWash))
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
                Toggle("Click", isOn: click.isGoing, intent: SwitchClickIntent(on: !click.isGoing))
                    .toggleStyle(ClickToggleStyle(look: look))
                    // Or VoiceOver names the switch by its picture: "Stop, on".
                    .accessibilityLabel("Click")
            }
            Spacer(minLength: 4)
            tempo
        }
        .foregroundStyle(PocketColor.textPrimary)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .dynamicTypeSize(...WidgetLook.largestText)
    }

    private var tempo: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("\(click.bpm)").font(.futura(size: 42, weight: .bold))
                    .minimumScaleFactor(0.5)        // or 288 is 2… at the largest text, on a small phone
                Text("BPM").font(.futura(.caption, weight: .semibold))
            }
            Text("\(click.marking) · \(click.meter)").font(.futura(.footnote))
                .minimumScaleFactor(0.5)            // and Prestissimo loses its end in bold
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Open the metronome. \(click.bpm) beats per minute, \(click.marking), \(click.meter)")
    }
}

/// ▶, or ■ while it clicks. A toggle and not a button, because iOS draws a toggle's other side as it's pressed, and Red Moon
/// can take a second to wake up.
private struct ClickToggleStyle: ToggleStyle {
    let look: WidgetLook

    func makeBody(configuration: Configuration) -> some View {
        WidgetBadge(symbol: configuration.isOn ? "stop.fill" : "play.fill", ink: PocketColor.background,
                    fill: look.color(.metronomeButton), size: 44)
            .widgetAccentable()
            .padding(-3)        // bigger than the badge across from it, and level with it
    }
}

/// **The tuner, on the Home Screen** (ADR 0396 D3): how it's set, and the strings it listens for.
struct TunerWidgetFace: View {
    let tuner: WidgetSnapshot.TunerSetting
    let look: WidgetLook

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            WidgetBadge(symbol: "tuningfork", ink: look.color(.toolkit), fill: look.color(.toolkitCircleWash))
                .widgetAccentable()
            Spacer(minLength: 4)
            Text("Tuner").font(.futura(.title3, weight: .semibold))
            Text(tuner.line).font(.futura(.footnote))
                .minimumScaleFactor(0.5)            // or *Half step down* loses its end in bold, on a small phone
            if !tuner.strings.isEmpty { strings.padding(.top, 6) }
        }
        .foregroundStyle(PocketColor.textPrimary)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .dynamicTypeSize(...WidgetLook.largestTextWhenFull)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tuner. \(tuner.line)")
    }

    private var strings: some View {
        HStack(spacing: 4) {
            ForEach(Array(tuner.strings.enumerated()), id: \.offset) { _, name in
                Text(name)
                    .font(.futura(size: 12, weight: .semibold))
                    .minimumScaleFactor(0.5)        // or half a step down's sharps are dots, on a small phone
                    .frame(maxWidth: .infinity, minHeight: 19)
                    .background(WidgetWash(outline: RoundedRectangle(cornerRadius: 5),
                                           color: look.color(.toolkitCircleWash)))
            }
        }
    }
}
