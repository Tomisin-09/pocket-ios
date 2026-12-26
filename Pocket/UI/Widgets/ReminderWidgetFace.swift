import SwiftUI

/// **The next reminder, on the Home Screen** (ADR 0406): when it's for, its routine and how long that takes. The medium one
/// has room for its blocks, and a **Start** that plays it. Without the plan the routine is still named, under a lock.
struct ReminderWidgetFace: View {
    let reminders: WidgetSnapshot.Reminders?
    let look: WidgetLook
    let now: Date
    let isWide: Bool
    /// A test's way to a twelve-hour clock, the longest thing the time can be.
    var locale = Locale.current

    /// The wall's own words (`PlanWallCopy`).
    static let needsPlan = "Practising is part of the plan"
    /// How many blocks the medium widget has room for beside its button. With more, the last place says how many are left.
    static let room = 6

    static func hidden(of count: Int) -> Int { count > room ? count - room + 1 : 0 }

    var body: some View {
        Group {
            if let reminders, let next = reminders.showing(at: now) {
                card(next, in: reminders)
            } else {
                WidgetNothingYet(words: "Your next reminder shows up here", look: look,
                                 isLocked: reminders?.isLocked == true)
            }
        }
        .foregroundStyle(PocketColor.textPrimary)
        .dynamicTypeSize(...WidgetLook.largestTextWhenFull)
    }

    private func card(_ next: WidgetSnapshot.Reminders.Showing, in reminders: WidgetSnapshot.Reminders) -> some View {
        let routine = next.routine, isLocked = reminders.isLocked
        return VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Text(WidgetDay.words(forReminder: next.date, on: now, isShort: !isWide, locale: locale))
                        .font(.futura(.caption2, weight: .semibold))
                        // On the smallest phone, without all three, TOMORROW 10:30 AM loses its AM.
                        .tracking(isWide ? 1.2 : 0)
                        .minimumScaleFactor(0.5)
                        .dynamicTypeSize(...WidgetLook.standardText)
                        .textCase(.uppercase)
                    Spacer(minLength: 0)
                    Image(systemName: isLocked ? "lock.fill" : reminders.isSilent ? "bell.slash" : "bell")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundStyle(look.color(.practice))
                Text(routine.name)
                    .font(.futura(.title3, weight: .semibold))
                    .lineLimit(isWide ? 1 : 2)
                    .minimumScaleFactor(0.5)        // or a long one loses its end a size up
                    .padding(.top, 4)
                if !isWide { Spacer(minLength: 4) }
                Text(isLocked ? Self.needsPlan : isWide ? routine.size : routine.shortSize)
                    .font(.futura(.footnote))
                    .lineLimit(isWide ? 1 : 2)
                    .dynamicTypeSize(...WidgetLook.standardText)
            }
            .layoutPriority(1)      // the words before the space under them, or a long name shrinks beside an empty gap
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Self.spoken(next, in: reminders, on: now))
            if isWide {
                Spacer(minLength: 4)
                HStack(spacing: 0) {
                    BlockBadges(symbols: routine.symbols, look: look)
                    Spacer(minLength: 8)
                    if !isLocked { start(next) }
                }
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Its own tap, where the rest of the widget opens the routine's page.
    @ViewBuilder private func start(_ next: WidgetSnapshot.Reminders.Showing) -> some View {
        if let play = next.play.url {
            Link(destination: play) {
                Label("Start", systemImage: "play.fill")
                    .font(.futura(.subheadline, weight: .bold))
                    .fixedSize()
                    .foregroundStyle(PocketColor.background)
                    .padding(.horizontal, 16)
                    .frame(height: 44)
                    .background(WidgetWash(outline: Capsule(), color: look.color(.practiceButton)))
            }
            .widgetAccentable()
            .accessibilityLabel("Start \(next.routine.name)")
        }
    }

    static func spoken(_ next: WidgetSnapshot.Reminders.Showing, in reminders: WidgetSnapshot.Reminders,
                       on now: Date) -> String {
        let silent = reminders.isSilent && !reminders.isLocked ? "Notifications are off" : ""
        return ["Next reminder", WidgetDay.words(forReminder: next.date, on: now), next.routine.name,
                reminders.isLocked ? needsPlan : next.routine.size, silent]
            .filter { !$0.isEmpty }.joined(separator: ". ")
    }
}

/// A routine's blocks, each by its symbol.
private struct BlockBadges: View {
    let symbols: [String]
    let look: WidgetLook

    var body: some View {
        let hidden = ReminderWidgetFace.hidden(of: symbols.count)
        HStack(spacing: 4) {
            ForEach(Array(symbols.dropLast(hidden).enumerated()), id: \.offset) { _, symbol in
                badge(Image(systemName: symbol).font(.system(size: 11, weight: .semibold)))
            }
            if hidden > 0 { badge(Text("+\(hidden)").font(.futura(size: 11, weight: .semibold))) }
        }
        .accessibilityHidden(true)
    }

    private func badge(_ inside: some View) -> some View {
        inside
            .foregroundStyle(look.color(.practice))
            .frame(width: 24, height: 24)
            .background(WidgetWash(outline: Circle(), color: look.color(.practiceCircleWash)))
    }
}
