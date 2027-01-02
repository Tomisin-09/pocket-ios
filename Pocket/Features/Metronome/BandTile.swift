import SwiftUI

/// One part of the band on the stopped metronome (ADR 0353 D3): its name, what it's set to, and a
/// power button. The tile opens the part's settings; the power button turns it on or off where it is.
///
/// The tile says its value, so a glance answers "what will play?" without opening anything
/// (ADR 0258's rows that say their value). At the accessibility text sizes it has the lines it needs, and the tiles stand one to
/// a row where two would cut a name (`EvenGrid`, ADR 0440 D7).
struct BandTile: View {
    let name: String
    let symbol: String
    let value: String
    let isOn: Bool
    let open: () -> Void
    let toggle: () -> Void

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: symbol)
                        .font(.futura(.footnote, weight: .bold))
                        .foregroundStyle(PocketColor.metronome)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its circle doesn't grow
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(isOn ? PocketColor.background
                                                       : PocketColor.textPrimary.opacity(0.07)))
                    Text(name)
                        .font(.futura(.body))
                        .foregroundStyle(PocketColor.textPrimary)
                        .lineLimit(1)
                }
                // Two lines, not one: "+5 every 4 bars, to 110" is the whole of what the ramp will
                // do, and cut at the comma it lost the limit.
                WholeWords(isOn ? value : "Off")
                    .font(.futura(.footnote))
                    .foregroundStyle(isOn ? PocketColor.textPrimary : PocketColor.textSecondary)
                    .lineLimitUntilLarge(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.leading, 12)
            .padding(.trailing, 40)                // the power button's corner
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 72, maxHeight: .infinity, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 16).fill(isOn ? PocketColor.metronomeCardWash : .clear))
            .overlay(RoundedRectangle(cornerRadius: 16)
                .strokeBorder(isOn ? PocketColor.metronomeCardWash : PocketColor.line(0.15),
                              lineWidth: 1.5))
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plainInSheet)
        .accessibilityLabel("\(name) settings")
        .accessibilityValue(isOn ? value : "Off")
        .overlay(alignment: .topTrailing) { power }
    }

    private var power: some View {
        Button {
            toggle()
            haptic(.light)
        } label: {
            Image(systemName: "power")
                .font(.futura(.caption, weight: .bold))
                .foregroundStyle(isOn ? PocketColor.background : PocketColor.textSecondary)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // its circle doesn't grow
                .frame(width: 26, height: 26)
                .background(Circle().fill(isOn ? PocketColor.metronome : .clear))
                .overlay(Circle().strokeBorder(isOn ? .clear : PocketColor.line(0.5), lineWidth: 1.5))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plainInSheet)
        .padding(2)
        .symbolButton(name, "power")
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isToggle)
    }
}
