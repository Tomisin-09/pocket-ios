import SwiftUI

/// The drums (ADR 0361 D9, laid out by ADR 0430): on or off, the groove picked on a card (`BandGrooveCard`), and every groove
/// that plays in the meter as a tile, by family. Picking one turns the drums on. Stopped, it's heard at once, two bars at its
/// own tempo; playing, it comes in at the next downbeat. When the one picked doesn't play in the meter, a line says why (ADR
/// 0389 D2). The click under the drums is set where it always is (0361 D6), and the page's last line says where: on an
/// exercise, its own doors (ADR 0368 D3).
struct BandGroovePage: View {
    let engine: StandaloneMetronomeEngine
    let groove: MetronomeGroove
    let previews: BandPreviewPlayer
    @Environment(\.bandTint) private var tint

    private var settings: GrooveSettings { groove.settings }
    private var meter: TimeSignature { engine.timeSignature }
    private var onExercise: Bool { engine.bandHost == .exercise }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                power
                if let line = groove.standing(in: meter).line(in: meter.name, onExercise: onExercise) {
                    footnote(line)
                }
                // A newer Red Moon's groove has nothing here to show.
                if !groove.groove.hits.isEmpty {
                    BandGrooveCard(engine: engine, groove: groove, picked: groove.groove, previews: previews)
                }
                BandGrooveShelves(shelves: DrumGroove.shelves(beatsPerBar: meter.beats), beatsPerBar: meter.beats,
                                  picked: settings.groove, sounding: previews.subject, pick: pick)
                footnote("Most grooves take the click's swing when it plays eighths or sixteenths. The jazz ones and "
                         + "the shuffle keep their own. For less click under the drums, turn it down on the Mix page, "
                         + (onExercise ? "or pick Downbeat on the Click page." : "or set the beat row to Downbeat."))
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
        }
        .scrollsPastItsButtons()
    }

    /// The switch, with when the drums come in behind an ⓘ beside its name, as the Chords page has it.
    private var power: some View {
        HStack(spacing: 0) {
            Text("Play a groove")
                .font(.futura(.body))
                .accessibilityHidden(true)
            InfoPopoverButton(subject: "Play a groove",
                              info: onExercise
                                  ? "Plays the count-in with the click, then under the drill."
                                  : "Comes in at the next downbeat, and plays the count-in with the click.")
            Spacer(minLength: 8)
            Toggle("Play a groove", isOn: Binding(get: { settings.isOn }, set: { turn(on: $0) }))
                .labelsHidden()
                .tint(tint)
        }
    }

    private func turn(on isOn: Bool) {
        groove.change { $0.isOn = isOn }
        previews.hear(isOn ? .groove(settings.groove, in: engine.feel) : nil, under: engine)
    }

    /// A tile: the groove is picked and heard, or stopped if it's the one sounding.
    private func pick(_ choice: DrumGroove) {
        let sounds = previews.subject == .groove(choice.id)
        groove.change {
            $0.groove = choice.id
            $0.isOn = true
        }
        previews.hear(sounds ? nil : .groove(choice.id, in: engine.feel), under: engine)
        haptic(.light)
    }

    private func footnote(_ words: String) -> some View {
        Text(words)
            .font(.futura(.footnote))
            .foregroundStyle(PocketColor.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// The grooves as tiles, each with its tempo, under their families' names, or under none in a meter with one family (D1).
private struct BandGrooveShelves: View {
    let shelves: [DrumGroove.Shelf]
    let beatsPerBar: Int
    let picked: DrumGroove.Name
    let sounding: BandPreview.Subject?
    let pick: (DrumGroove) -> Void
    @Environment(\.bandTint) private var tint
    @Environment(\.bandCardWash) private var wash
    /// Three across on a phone, and fewer as the text grows.
    @ScaledMetric(relativeTo: .callout) private var narrowest: CGFloat = 100

    private static let spacing: CGFloat = 7

    var body: some View {
        ForEach(shelves) { shelf in
            VStack(alignment: .leading, spacing: 6) {
                if shelves.count > 1 {
                    Text(shelf.family.title.uppercased())
                        .font(.futura(.footnote, weight: .bold))
                        .tracking(1.2)
                        .foregroundStyle(PocketColor.textSecondary)
                        .accessibilityLabel(shelf.family.title)
                        .accessibilityAddTraits(.isHeader)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: narrowest), spacing: Self.spacing)],
                          spacing: Self.spacing) {
                    ForEach(shelf.grooves) { tile($0) }
                }
            }
        }
    }

    private func tile(_ groove: DrumGroove) -> some View {
        let chosen = groove.id == picked
        let tempo = "\(groove.tempo(beatsPerBar: beatsPerBar)) BPM"
        return Button { pick(groove) } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(groove.title)
                    .font(.futura(.callout))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                HStack(spacing: 4) {
                    Text(tempo)
                        .font(.futura(.footnote))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    if chosen, sounding == .groove(groove.id) { Image(systemName: "stop.fill").font(.caption2) }
                }
            }
            .foregroundStyle(chosen ? PocketColor.background : PocketColor.textPrimary)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, minHeight: 56, maxHeight: .infinity, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 12).fill(chosen ? tint : wash))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plainInSheet)
        .accessibilityLabel("\(groove.title), \(tempo)")
        .accessibilityAddTraits(chosen ? [.isSelected] : [])
    }
}
