import Foundation

/// Whether XCUITest is driving this process (ADR 0146 pass 2).
///
/// The `CommandLine.arguments.contains("-uiTesting")` idiom had grown to five hand-written copies
/// (`Analytics`, the paywall's entitlement store, `OrientationGate`, `HomeView+ProfileMoment`,
/// `RowDeletionCoordinator`);
/// pass 1's ADR flagged the duplication for collapsing here, where the launch seam is being touched
/// anyway. One accessor also means one place to read to answer "what does the app do differently
/// under test?", which is a question worth being able to answer quickly.
///
/// `static let` rather than a computed property: launch arguments cannot change after launch, so
/// this is a constant, and evaluating it once is both cheaper and — being immutable and `Sendable` —
/// safe to read from any isolation under Swift 6.
enum UITestRuntime {
    static let isActive = CommandLine.arguments.contains(UITestHooks.launchArgument)

    /// The hour Home's greeting should be computed from, when the shoot has named one.
    ///
    /// `nil` in every normal launch, and the caller falls back to the real clock — so this is a
    /// seam for the manual's screenshots (see `UITestHooks.shotHourArgument`), not a setting.
    static let shotHour: Int? = parseShotHour(in: CommandLine.arguments)

    /// Whether the **Red Moon Oracle**'s tile should appear on Home (ADR 0211).
    ///
    /// `false` in every normal launch, including the shoot's. The Oracle is shelved with its door
    /// closed rather than its code deleted, and this is the seam `OracleUITests` opens so the smoke
    /// coverage survives the shelving — see `UITestHooks.oracleDoorArgument` for why it is a second
    /// argument and not `-uiTesting` on its own.
    static let oracleDoorIsOpen = parseOracleDoor(in: CommandLine.arguments)

    /// Whether the first-song walkthrough may run (ADR 0149). **Always `true` outside UI testing** —
    /// the ledger in `AppSettings+Walkthrough` decides there. Under `-uiTesting` it takes
    /// `-walkthrough` as well; see `UITestHooks.walkthroughArgument`.
    static let walkthroughIsOpen = parseWalkthrough(in: CommandLine.arguments)

    /// Split out to be tested, like `parseOracleDoor` — but the inverse shape: this seam closes a
    /// door under test rather than opening one.
    static func parseWalkthrough(in arguments: [String]) -> Bool {
        !arguments.contains(UITestHooks.launchArgument)
            || arguments.contains(UITestHooks.walkthroughArgument)
    }

    /// Whether the song player's hold tips may show (ADR 0244). **Always `true` outside UI testing**;
    /// under `-uiTesting` it takes `-gestureHints` as well. The walkthrough's shape, for its reason.
    static let gestureHintsAreOpen = parseGestureHints(in: CommandLine.arguments)

    static func parseGestureHints(in arguments: [String]) -> Bool {
        !arguments.contains(UITestHooks.launchArgument)
            || arguments.contains(UITestHooks.gestureHintsArgument)
    }

    /// Whether the send screens may offer a link (ADR 0392 D8), in a Debug build. The walkthrough's shape again.
    static let practiceLinksAreOn = parsePracticeLinks(in: CommandLine.arguments)

    static func parsePracticeLinks(in arguments: [String]) -> Bool {
        !arguments.contains(UITestHooks.launchArgument)
            || arguments.contains(UITestHooks.practiceLinksArgument)
    }

    /// Whether a round lets go of taps as its screen changes (`QuizTapPause`). The walkthrough's shape again: a test
    /// taps as soon as something shows.
    static let quizTapsPause = parseQuizTapPause(in: CommandLine.arguments)

    static func parseQuizTapPause(in arguments: [String]) -> Bool {
        !arguments.contains(UITestHooks.launchArgument)
            || arguments.contains(UITestHooks.quizTapPauseArgument)
    }

    /// The address to open at launch (`UITestHooks.openPracticeLinkArgument`), or `nil`.
    static func parsePracticeLink(in arguments: [String]) -> URL? {
        guard let flag = arguments.firstIndex(of: UITestHooks.openPracticeLinkArgument),
              arguments.indices.contains(flag + 1) else { return nil }
        return URL(string: arguments[flag + 1])
    }

    /// The plan a `-uiTesting` launch runs on (ADR 0256 D9): **Pay once**, unless `-plan` names
    /// another. `nil` outside UI testing, where StoreKit decides. `PlanStore` reads it in Debug
    /// builds only, so no launch argument can open the plan on a build a player holds.
    static let planOverride = parsePlan(in: CommandLine.arguments)

    /// Whether the App Store has yet to say (`-plan unanswered`). There's no plan until it has.
    static let planIsUnanswered = parsePlanIsUnanswered(in: CommandLine.arguments)

    static func parsePlanIsUnanswered(in arguments: [String]) -> Bool {
        guard parsePlan(in: arguments) != nil, let flag = arguments.firstIndex(of: UITestHooks.planArgument),
              arguments.indices.contains(flag + 1) else { return false }
        return arguments[flag + 1] == UITestHooks.planUnanswered
    }

    /// The file whose first save should fail, when a UI test names one (`UITestHooks.failSaveInArgument`).
    /// `nil` in every normal launch. `ModelContext.saveOrLog` reads it in Debug builds only.
    static let failingSaveFile = parseFailSaveIn(in: CommandLine.arguments)

    static func parseFailSaveIn(in arguments: [String]) -> String? {
        guard arguments.contains(UITestHooks.launchArgument),
              let flag = arguments.firstIndex(of: UITestHooks.failSaveInArgument),
              arguments.indices.contains(flag + 1) else { return nil }
        return arguments[flag + 1]
    }

    /// Split out to be tested, like `parseShotHour`. Anything after `-plan` that isn't a known value
    /// falls back to Pay once rather than to no plan: a typo should cost one test its wall, not stop
    /// fifty tests at it.
    static func parsePlan(in arguments: [String]) -> PlanAccess? {
        guard arguments.contains(UITestHooks.launchArgument) else { return nil }
        guard let flag = arguments.firstIndex(of: UITestHooks.planArgument),
              arguments.index(after: flag) < arguments.endIndex
        else { return .payOnce }
        switch arguments[arguments.index(after: flag)] {
        case UITestHooks.planFree, UITestHooks.planUnanswered: return PlanAccess.none
        case UITestHooks.planMonthly: return .monthly
        default: return .payOnce
        }
    }

    /// Split out from the `static let` for the same reason `parseShotHour` is, and named the same
    /// way: the argument that must *also* be present is the entire guarantee here, and a guarantee
    /// nothing checks is a comment.
    static func parseOracleDoor(in arguments: [String]) -> Bool {
        arguments.contains(UITestHooks.launchArgument)
            && arguments.contains(UITestHooks.oracleDoorArgument)
    }

    /// Split out from the `static let` so it can be tested: a launch argument cannot be varied
    /// inside a running process, which would otherwise make this the one piece of launch parsing
    /// with no way to check its edge cases.
    ///
    /// **Requires `-uiTesting` as well.** The override changes what the app displays, so it should
    /// not be reachable by a stray argument on a build a player is holding — and requiring the flag
    /// that already means "a test is driving this" keeps the number of ways the app can lie about
    /// itself at one.
    ///
    /// Anything malformed returns `nil` rather than a default hour: a shoot that asked for 19:00 and
    /// silently got 09:00 would produce a wrong figure that looks right, whereas falling back to the
    /// real clock gives the same disagreement the harness already knows how to spot.
    static func parseShotHour(in arguments: [String]) -> Int? {
        guard arguments.contains(UITestHooks.launchArgument),
              let flag = arguments.firstIndex(of: UITestHooks.shotHourArgument)
        else { return nil }

        let value = arguments.index(after: flag)
        guard value < arguments.endIndex,
              let hour = Int(arguments[value]),
              (0...23).contains(hour)
        else { return nil }
        return hour
    }
}
