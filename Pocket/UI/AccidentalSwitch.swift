import SwiftUI

/// **Sharps or flats, where you pick names** (ADR 0433): ♯ and ♭ side by side, the one in use lit. A tap anywhere on it
/// changes to the other, as a switch does, so there's no aiming at half of it.
///
/// It's the choice Settings has (`AppSettings.Key.accidentalPreference`), not one of its own: changed here, it's changed
/// everywhere. A key still spells its own notes (ADR 0123), so it goes only on a screen whose names have no key to
/// follow.
struct AccidentalSwitch: View {
    /// Where it's shown, which says its colour.
    enum Place {
        case toolkit, practice

        var tint: Color { self == .practice ? PocketColor.practice : PocketColor.toolkit }
        var wash: Color { self == .practice ? PocketColor.practiceCircleWash : PocketColor.toolkitCircleWash }
    }

    var place = Place.toolkit

    @AppStorage(AppSettings.Key.accidentalPreference) private var raw = NoteSpelling.default.rawValue

    private var spelling: NoteSpelling { NoteSpelling(rawValue: raw) ?? .default }

    var body: some View {
        Button {
            haptic(.light)
            raw = spelling.other.rawValue
        } label: {
            HStack(spacing: 0) {
                ForEach(NoteSpelling.allCases) { half($0) }
            }
            .padding(3)
            .background(Capsule().fill(PocketColor.surfaceStandard))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plainInSheet)
        // Two signs in a bar or a row of controls: past here they'd push out what's beside them.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .accessibilityLabel("Sharps or flats")
        .accessibilityValue(spelling.spoken)
        .accessibilityAddTraits(.isToggle)
        .accessibilityHint("Changes how notes are named wherever no key decides.")
        // Voice Control answers to the one a tap would change to, never to the one in use, which it would turn off.
        .accessibilityInputLabels(["Sharps or flats", spelling.other.spoken])
        .accessibilityIdentifier(UITestHooks.accidentalSwitch)
    }

    private func half(_ option: NoteSpelling) -> some View {
        let isOn = option == spelling
        return Text(option.glyph)
            .font(.futura(.subheadline, weight: .bold))
            .foregroundStyle(isOn ? place.tint : PocketColor.textSecondary)
            .fixedSize()
            .frame(minWidth: 30, minHeight: 26)
            .background(Capsule().fill(isOn ? place.wash : .clear))
    }
}

/// The switch at the right of a screen's top bar (ADR 0433 D2). iOS 26 puts what's there on a piece of glass, and this is
/// a pill already, so it goes without. That's in iOS 26's SDK only, so `#if compiler` keeps it from CI's Xcode 16
/// (`HomeView+Places` has the same).
struct AccidentalToolbarItem: ToolbarContent {
    var place = AccidentalSwitch.Place.toolkit

    var body: some ToolbarContent {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            ToolbarItem(placement: .topBarTrailing) { AccidentalSwitch(place: place) }
                .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .topBarTrailing) { AccidentalSwitch(place: place) }
        }
        #else
        ToolbarItem(placement: .topBarTrailing) { AccidentalSwitch(place: place) }
        #endif
    }
}

#Preview {
    HStack(spacing: 24) {
        AccidentalSwitch()
        AccidentalSwitch(place: .practice)
    }
    .padding()
    .background(PocketColor.background)
}
