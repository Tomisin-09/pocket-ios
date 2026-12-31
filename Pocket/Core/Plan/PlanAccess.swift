import Foundation

/// Red Moon's one plan (ADR 0256): its two products, and the rules that turn what StoreKit says a
/// player owns into what they can open.
///
/// **Foundation only, and it decides everything.** `PlanStore` is the one type that talks to the App
/// Store, and it decides nothing: it reduces each transaction to an `OwnedPurchase` and hands the list
/// here. So every rule the ADR states is a unit test, not a sandbox session (AGENTS.md's pure-logic
/// rule).
enum PlanProduct {
    /// £0.99 a month, an auto-renewable subscription in the group *Red Moon* (D1, ADR 0277). Never
    /// `…plan.monthly`: that id was made in the wrong group, deleted, and can't be reused (0277 D3).
    static let monthly = "click.decooperations.pocket.plan.monthly2"
    /// £4.99 once, a non-consumable. Called **Pay once**, never *Lifetime* or *Own it* (D1, ADR 0277).
    static let payOnce = "click.decooperations.pocket.plan.payonce"
    /// Both, in the order the wall offers them.
    static let all = [monthly, payOnce]
}

/// One verified transaction, reduced to the facts the rules read.
struct OwnedPurchase: Equatable, Sendable {
    let productID: String
    /// Set by a refund. Neither product is family-shareable (ADR 0259), so nothing else revokes one.
    var revokedAt: Date?
    /// The monthly's period end. `nil` for Pay once, which never expires.
    var expiresAt: Date?
}

/// What the player can open. Three states, because two of the rules care which way they paid: the
/// cancel row (D5) and *Your plan*'s summary (D10).
enum PlanAccess: String, Equatable, Sendable {
    case none
    case monthly
    case payOnce

    /// Whether the plan is on. Every gate reads this and nothing else: there is one plan, so there
    /// is nothing finer to ask (D11).
    var isOn: Bool { self != .none }

    /// *Your plan*'s value in Settings (D10).
    var summary: String {
        switch self {
        case .none: "Free"
        case .monthly: "Monthly"
        case .payOnce: "Pay once"
        }
    }

    /// The access a set of owned purchases gives. **Pay once wins**: someone who bought it while the
    /// monthly still renews has Pay once, which is what the cancel row (D5) is for.
    ///
    /// The revocation and expiry checks repeat what `Transaction.currentEntitlements` already
    /// filters. They are here so the rule holds for whatever list it is given, and a stale one can't
    /// keep a refunded plan open.
    static func resolve(_ owned: [OwnedPurchase], now: Date) -> PlanAccess {
        let live = owned.filter { purchase in
            purchase.revokedAt == nil && (purchase.expiresAt.map { $0 > now } ?? true)
        }
        if live.contains(where: { $0.productID == PlanProduct.payOnce }) { return .payOnce }
        if live.contains(where: { $0.productID == PlanProduct.monthly }) { return .monthly }
        return .none
    }

    /// Whether Settings shows *Cancel your monthly plan* (D5 step 3): Pay once is owned **and** the
    /// player's own monthly will renew again.
    static func offersCancelMonthly(access: PlanAccess, ownMonthlyRenews: Bool) -> Bool {
        access == .payOnce && ownMonthlyRenews
    }

    /// Whether the wall greets a returning player (D4): the plan is off, and StoreKit has seen this
    /// Apple Account buy it before.
    static func greetsReturningPlayer(access: PlanAccess, hasBoughtBefore: Bool) -> Bool {
        !access.isOn && hasBoughtBefore
    }
}

/// A screen behind the plan (ADR 0256 D2, as amended by ADR 0263). The case names the wall's title, so
/// a player who tapped *Active listening* reads that at the top, not a generic "Upgrade".
///
/// **Only the gated side is listed**: practising, the moon themes and their icons, every puzzle but one
/// (ADR 0379 D7), and saving a metronome preset (ADR 0415 D1). A feature that plays or keeps is free (0263 D2), so the
/// Journal, the Practice log and the whole Toolkit have no door; and Name the note is free for good (ADR 0378 D9),
/// so it has none either. A free screen has no gate. The themes and their icons aren't practising
/// (ADR 0312 D1, ADR 0314 D3): they change how the app looks, not what it keeps, and Blood Moon, the
/// brand, stays free. Presets keep, and are the one exception to that half of the rule. `PlanAccessTests` pins this
/// list exactly, so adding or removing a door is a deliberate edit there too.
enum PlanDoor: String, CaseIterable, Sendable {
    case practice
    case todaysSession
    case loopTrainer
    case earTraining
    case watchOnNeck
    case improvise
    case drill
    case newDrill
    case routine
    /// A moon theme other than Blood Moon (ADR 0312 D1). The Theme screen itself is open to everyone:
    /// its cards are what the plan would bring, so they are shown, and the wall waits behind a tap.
    case theme
    /// One moon's App Icon, other than Blood Moon's, kept whatever the theme (ADR 0314 D3). Like the
    /// Theme screen, the App Icon screen is open to everyone and the wall waits behind a tap.
    case appIcon
    /// One of the puzzles on the plan (ADR 0378 D9, ADR 0379 D7). The Puzzles list is open to everyone, with
    /// Name the note free inside, and the wall waits behind a tap on any other, titled with it.
    case quizzes
    /// Saving a metronome preset or writing over one, sending one, or keeping one somebody sent (ADR 0415 D1, D3, D5). The
    /// Metronome is free, and Presets is open to everyone: what's in it loads, is renamed and is deleted without the plan. The
    /// wall waits behind the tap.
    case presets

    /// The wall's navigation title: the name the player tapped, as the app spells it there.
    var title: String {
        switch self {
        case .practice: "Practice"
        case .todaysSession: "Today's session"
        case .loopTrainer: "Practice now"
        case .earTraining: "Active listening"
        case .watchOnNeck: "Watch it on the neck"
        case .improvise: "Improvise"
        case .drill: "Exercise"
        case .newDrill: "New exercise"
        case .routine: "Routine"
        case .theme: "Theme"
        case .appIcon: "App Icon"
        case .quizzes: "Puzzles"
        case .presets: "Presets"
        }
    }
}

/// How a price is written (ADR 0256 D1). StoreKit's `displayPrice` would write a whole amount as
/// "£1.00", so a whole amount drops its pence. Any other price keeps them (£0.99, €1.09), because
/// rounding a price in copy would state a price nobody charges. The prices were meant to be round;
/// App Store Connect had no round point, so the UK's are £0.99 and £4.99 (ADR 0277, 0280).
enum PlanPrice {
    static func isWhole(_ value: Decimal) -> Bool {
        var source = value
        var rounded = Decimal()
        NSDecimalRound(&rounded, &source, 0, .plain)
        return rounded == value
    }
}

/// The monthly's free period (ADR 0256 D1), as App Store Connect sets it: a week today. The app
/// never states a length of its own (0144 D5's rule, kept). `PlanStore` maps the product's
/// introductory offer onto this at the boundary, so the phrasing is a unit test, not a sandbox
/// session.
struct PlanTrial: Equatable, Sendable {
    enum Unit: Equatable, Sendable {
        case day, week, month, year
    }

    let unit: Unit
    let value: Int

    /// `nil` for a period that isn't positive, so a malformed offer claims no trial at all. Whole
    /// weeks of days read as weeks, because StoreKit can report a week as seven days.
    init?(unit: Unit, value: Int) {
        guard value > 0 else { return nil }
        if unit == .day, value.isMultiple(of: 7) {
            self.unit = .week
            self.value = value / 7
        } else {
            self.unit = unit
            self.value = value
        }
    }

    /// After *for*: "a week", "2 weeks", "a month".
    var length: String { value == 1 ? "a \(noun)" : "\(value) \(noun)s" }

    /// After *the free*: "week", "2 weeks", "month".
    var span: String { value == 1 ? noun : "\(value) \(noun)s" }

    private var noun: String {
        switch unit {
        case .day: "day"
        case .week: "week"
        case .month: "month"
        case .year: "year"
        }
    }
}

/// Home's countdown during the free week (ADR 0256 D1, 0144 D6's in-app half brought back): the line
/// that makes a free week hard to turn into a payment by accident.
enum PlanCountdown {
    /// The line, or `nil` when there is nothing to count down: not in the free week (`freeSpan` is
    /// `nil`), already cancelled, or already over. Once cancelled it says nothing, because nagging
    /// someone who has already cancelled is the opposite of honest (0144 D6).
    ///
    /// Counted in calendar days, not 24-hour blocks, so the last day reads *today* and a week that ends
    /// at 1am reads *tomorrow* the evening before, which is when it ends.
    static func line(freeSpan: String?, endsAt: Date?, renews: Bool, now: Date, calendar: Calendar) -> String? {
        guard let freeSpan, renews, let endsAt, endsAt > now else { return nil }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now),
                                           to: calendar.startOfDay(for: endsAt)).day ?? 0
        switch days {
        case ...0: return "Your free \(freeSpan) ends today"
        case 1: return "Your free \(freeSpan) ends tomorrow"
        default: return "Your free \(freeSpan) ends in \(days) days"
        }
    }
}

/// The wall's words (ADR 0256 D3, D4, D8; the sentence as ADR 0263 D4 rewrote it). Prices come in as
/// the products' `displayPrice`, never as literals, so the copy can't disagree with the price sheet in
/// any storefront.
enum PlanWallCopy {
    /// The wall's headline. A returning player reads that nothing has gone (D4), whatever they
    /// tapped. Otherwise it names what they tapped: practising, a theme (ADR 0312 D1), an icon
    /// (ADR 0314 D3), a puzzle or a preset (ADR 0415 D1).
    static func headline(returning: Bool, door: PlanDoor = .practice) -> String {
        if returning { return "Everything you made is still here." }
        switch door {
        case .theme: return "The moon themes are part of the plan."
        case .appIcon: return "The moon icons are part of the plan."
        case .quizzes: return "The puzzles are part of the plan."
        case .presets: return "Metronome presets are part of the plan."
        default: return "Practising is part of the plan."
        }
    }

    static func explanation(returning: Bool, door: PlanDoor = .practice) -> String {
        if returning, door == .presets {
            return "Your presets are just as you left them, and they still load. Saving, updating or sending one "
                + "comes with the plan, along with your drills and routines."
        }
        if returning {
            return "Your drills and routines are just as you left them. They open again with the plan."
        }
        if door == .theme {
            return "Blood Moon is Red Moon's own colour, and it's free for good. The other seven moons come "
                + "with the plan, along with drills, routines, Today's session and the loop trainer."
        }
        if door == .appIcon {
            return "Blood Moon's icon is Red Moon's own, and it's free for good. The other seven come with the "
                + "plan, along with their themes, drills, routines, Today's session and the loop trainer."
        }
        if door == .quizzes {
            return "Name the note is free for good. The other fourteen puzzles come with the plan, along with "
                + "drills, routines, Today's session and the loop trainer."
        }
        if door == .presets {
            return "The Metronome is free for good, with its grooves, chords and drone, and it opens as you last "
                + "played it. Saving a preset or sending one comes with the plan, along with drills, routines, "
                + "Today's session and the loop trainer."
        }
        // The free line (ADR 0263 D4, with the quizzes as ADR 0378 D9 has them and the presets as ADR 0415 does).
        // Settings ▸ Your plan and Help & FAQs say the same.
        return "Your songs, loops, Journal, Metronome and Toolkit are free for good, and so is Name the note. The "
            + "plan is for practising: drills, routines, Today's session, the loop trainer and the other fourteen "
            + "puzzles. It brings the moon themes and metronome presets too."
    }

    /// The free line again, as *Your plan* in Settings says it to a player without the plan (D10).
    static let withoutThePlan =
        "Your songs and loops, the Metronome, your Journal, the Toolkit and Name the note are free for "
            + "good. The plan is for practising: drills, routines, Today's session, the loop trainer and "
            + "the other fourteen puzzles. It brings the moon themes and metronome presets too."

    /// The promise's first line (D8), in the player's own currency.
    static func promise(monthly: String, payOnce: String) -> String {
        "\(monthly) a month, or \(payOnce) once."
    }

    /// The promise's second line, verbatim (D8, as ADR 0274 D1 rewrote it: a price lock, not a freeze).
    /// ADR 0320: it says *your price*, not *the founding price*, so it stays true after the founding
    /// window, when the line above shows the prices that follow it.
    static let promiseLine =
        "That's your price for as long as you keep the plan. "
            + "Nothing you can do today will ever move behind a higher one."

    /// The monthly button's two lines (D1): the free week first, while the player can still have it.
    static func monthlyOption(monthly: String, trial: PlanTrial?) -> (title: String, detail: String) {
        guard let trial else { return ("\(monthly) a month", "Renews monthly. Cancel any time.") }
        return ("Try it free for \(trial.length)", "Then \(monthly) a month. Cancel any time.")
    }

    /// Guideline 3.1.2's disclosure, beside the buttons. With a free week on offer it also says what
    /// the week becomes, and how to leave before it costs anything.
    static func renewalDisclosure(monthly: String, trial: PlanTrial? = nil) -> String {
        let monthlyTerms = if let trial {
            "The monthly plan is free for \(trial.length), then renews automatically at \(monthly) a "
                + "month until you cancel it. Cancel in your Apple Account's Subscriptions at least 24 "
                + "hours before the free \(trial.span) ends and you pay nothing, or at least 24 hours "
                + "before any later renewal."
        } else {
            "The monthly plan renews automatically at \(monthly) a month until you cancel it. Cancel any "
                + "time in your Apple Account's Subscriptions, at least 24 hours before it renews."
        }
        return monthlyTerms + " Pay once is a single payment and never renews."
    }

    /// *Your plan*'s status line on the monthly (D10).
    ///
    /// - `endsOn`: the current period's last day, as the player reads it. `nil` when it hasn't been
    ///   read, so nothing can be said about its end.
    /// - `freeSpan`: the free period's span ("week") while the player is in it, otherwise `nil`.
    /// - `monthly`: the price, `nil` until the product loads.
    static func monthlyStatus(endsOn day: String?, freeSpan: String?, renews: Bool, monthly: String?) -> String {
        guard let day else { return "You're on the monthly plan, and everything in Red Moon is open." }
        switch (freeSpan, renews) {
        case (let span?, true):
            let then = monthly.map { "Then it's \($0) a month" } ?? "Then it renews monthly"
            return "Your free \(span) ends on \(day). \(then) until you cancel, and everything in Red Moon "
                + "is open."
        case (let span?, false):
            return "Your free \(span) ends on \(day). You've cancelled, so you won't be charged, and "
                + "everything you made stays."
        case (nil, true):
            return "Your plan renews on \(day), and everything in Red Moon is open."
        case (nil, false):
            return "Your plan ends on \(day) and won't renew. Everything you made stays."
        }
    }

    /// The warning before Pay once while the monthly renews (D5 step 1).
    static let renewingWarningTitle = "Your monthly plan will keep renewing"
    static let renewingWarning =
        "Paying once doesn't cancel it, and Red Moon can't cancel it for you. After you pay, your "
            + "subscriptions open so you can turn the monthly off."
}
