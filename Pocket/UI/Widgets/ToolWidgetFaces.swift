import SwiftUI

/// **The Metronome, on the Home Screen** (ADR 0396 D3): what it last played, and a ▶ that says a tap starts it.
struct MetronomeWidgetFace: View {
    let click: WidgetSnapshot.LastClick
    let look: WidgetLook

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                WidgetBadge(symbol: "metronome", ink: look.color(.metronome), fill: look.color(.metronomeCircleWash))
                Spacer(minLength: 0)
                WidgetBadge(symbol: "play.fill", ink: PocketColor.background, fill: look.color(.metronomeButton))
                    .widgetAccentable()
            }
            Spacer(minLength: 4)
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("\(click.bpm)").font(.futura(size: 42, weight: .bold))
                Text("BPM").font(.futura(.caption, weight: .semibold))
            }
            Text("\(click.marking) · \(click.meter)").font(.futura(.footnote))
        }
        .foregroundStyle(PocketColor.textPrimary)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .dynamicTypeSize(...WidgetLook.largestText)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Start the metronome. \(click.bpm) beats per minute, \(click.marking), \(click.meter)")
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
                    .frame(maxWidth: .infinity, minHeight: 19)
                    .background(WidgetWash(outline: RoundedRectangle(cornerRadius: 5),
                                           color: look.color(.toolkitCircleWash)))
            }
        }
    }
}
