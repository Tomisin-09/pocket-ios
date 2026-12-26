import SwiftData
import UserNotifications
import XCTest
@testable import Pocket

/// iOS as it was found to be (ADR 0409, measured on iOS 18.5 and 26.5). It takes every request it's handed, and it keeps only
/// the ones handed to it while it may notify. It says nothing about the rest. While it may not, it hides the ones it has and
/// lets go of none, and once it may again it has them all, as they were.
@MainActor
final class StandInForIOS: ReminderCentre {
    var says: NotificationPermission
    /// What's tapped when it asks. `nil` is Red Moon left with the question up.
    var answer: NotificationPermission?
    private(set) var timesAsked = 0
    private(set) var held: [String: UNNotificationRequest] = [:]
    private(set) var handed = 0
    /// Run while its question is up.
    var whileAsking: () -> Void = {}

    init(says: NotificationPermission, answer: NotificationPermission? = nil) {
        self.says = says
        self.answer = answer
    }

    func permission() async -> NotificationPermission { says }

    func ask() async -> NotificationPermission {
        guard says.next == .ask else { return says }
        timesAsked += 1
        await Task.yield()
        whileAsking()
        if let answer { says = answer }
        return says
    }

    func pending() async -> [PracticeReminderPlan.Request] {
        says == .granted ? held.values.map(PracticeReminderPlan.Request.init) : []
    }

    func add(_ request: UNNotificationRequest) {
        handed += 1
        if says == .granted { held[request.identifier] = request }
    }

    func remove(_ identifiers: [String]) {
        if says == .granted { identifiers.forEach { held[$0] = nil } }
    }

    /// What it would show for a routine, by weekday.
    func waiting(for routine: UUID) -> [Int: String] {
        held.values.filter { $0.content.userInfo[PracticeReminder.routineUIDKey] as? String == routine.uuidString }
            .reduce(into: [:]) { days, request in
                let time = (request.trigger as? UNCalendarNotificationTrigger)?.dateComponents
                let words = [request.content.title, request.content.body, "\(time?.hour ?? 0):\(time?.minute ?? 0)"]
                days[time?.weekday ?? 0] = words.joined(separator: ", ")
            }
    }
}

/// **A reminder that's on is one iOS is holding** (ADR 0409 D1). Until 1.7 the first one anybody set wasn't: it was handed over
/// as the switch went on, before they had tapped Allow, and iOS dropped it.
@MainActor
final class RemindersReachIOSTests: XCTestCase {
    private let chords = UUID(), scales = UUID()
    private var library: [UUID: PracticeReminder.Material] = [:]

    override func setUp() async throws {
        library = [chords: ("Chords", 4), scales: ("Scales", 1)]
    }

    private func makeReminder(_ iOS: StandInForIOS) throws -> PracticeReminder {
        let name = "RemindersReachIOSTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        addTeardownBlock { defaults.removePersistentDomain(forName: name) }
        return PracticeReminder(defaults: defaults, centre: iOS) { [unowned self] in library[$0] }
    }

    /// The switch going on, as the page and the sheet have it.
    @discardableResult
    private func switchOn(_ reminder: PracticeReminder, _ routine: UUID,
                          days: Set<Int> = [2, 4]) -> Task<Void, Never>? {
        let about = library[routine]
        reminder.setSchedule(.init(isOn: true, weekdays: days, hour: 18, minute: 30), for: routine,
                             name: about?.name ?? "", blockCount: about?.blockCount ?? 0)
        return reminder.ask()
    }

    func testTheFirstReminderIsWithIOSOnceItsAllowed() async throws {
        let iOS = StandInForIOS(says: .notDetermined, answer: .granted), reminder = try makeReminder(iOS)
        await reminder.look()
        let asking = switchOn(reminder, chords)
        XCTAssertEqual(iOS.waiting(for: chords), [:], "iOS keeps nothing before it's allowed: the stand-in is wrong")
        await asking?.value
        XCTAssertEqual(iOS.waiting(for: chords), [2: "Chords, 4 blocks, 18:30", 4: "Chords, 4 blocks, 18:30"])
        XCTAssertEqual(reminder.permission, .granted)
        XCTAssertEqual(reminder.isSilent, false)
    }

    /// Left while iOS was asking, nobody has said no. Nothing is promised, and it can be asked again.
    func testOneNobodyAnsweredIsntPromisedAndCanBeAskedAgain() async throws {
        let iOS = StandInForIOS(says: .notDetermined), reminder = try makeReminder(iOS)
        await reminder.look()
        await switchOn(reminder, chords)?.value
        XCTAssertEqual(reminder.permission, .notDetermined, "nobody said no")
        XCTAssertEqual(reminder.permission?.next, .ask)
        XCTAssertEqual(reminder.isSilent, true)
        XCTAssertEqual(PracticeReminderPlan.status(for: reminder.schedule(for: chords), permission: reminder.permission,
                                                   now: .now), .notDelivered)
        iOS.answer = .granted
        await reminder.ask()?.value
        XCTAssertEqual(iOS.timesAsked, 2)
        XCTAssertEqual(iOS.waiting(for: chords).count, 2)
    }

    /// Both of them: the one switched on when it was asked the first time is still on.
    func testAllowingItHandsOverEveryReminderThatsOn() async throws {
        let iOS = StandInForIOS(says: .notDetermined), reminder = try makeReminder(iOS)
        await switchOn(reminder, chords)?.value
        iOS.answer = .granted
        await switchOn(reminder, scales, days: [7])?.value
        XCTAssertEqual(Set(iOS.waiting(for: chords).keys), [2, 4])
        XCTAssertEqual(iOS.waiting(for: scales), [7: "Scales, 1 block, 18:30"])
    }

    /// The page would otherwise warn under the question, and take it back on Allow. The widget isn't on the page: Red Moon left
    /// just then has been allowed nothing.
    func testThePageDoesntWarnWhileIOSIsAsking() async throws {
        let iOS = StandInForIOS(says: .notDetermined), reminder = try makeReminder(iOS)
        await reminder.look()
        XCTAssertEqual(reminder.permission, .notDetermined)
        var said: [(NotificationPermission?, Bool?)] = []
        iOS.whileAsking = { said.append((reminder.permission, reminder.isSilent)) }
        let asking = switchOn(reminder, chords)
        XCTAssertNil(reminder.permission, "the page has a warning up before iOS has asked")
        XCTAssertNil(reminder.ask(), "it's being asked already")
        await reminder.look()       // the phone locked and unlocked with the question still up
        XCTAssertNil(reminder.permission)
        await asking?.value
        XCTAssertEqual(said.count, 1)
        XCTAssertNil(said.first?.0)
        XCTAssertEqual(said.first?.1, true)
    }

    func testANoIsntAskedAboutAgain() async throws {
        let iOS = StandInForIOS(says: .denied), reminder = try makeReminder(iOS)
        await reminder.look()
        let asking = switchOn(reminder, chords)
        XCTAssertEqual(reminder.permission, .denied, "the warning went, and came back")
        await asking?.value
        XCTAssertEqual(iOS.timesAsked, 0)
        XCTAssertEqual(reminder.permission, .denied)
        XCTAssertEqual(reminder.isSilent, true)
    }

    /// Set while notifications were off, then allowed in the Settings app: the note's own way back.
    func testOneAllowedInTheSettingsAppIsWithIOSOnComingBack() async throws {
        let iOS = StandInForIOS(says: .denied), reminder = try makeReminder(iOS)
        await switchOn(reminder, chords)?.value
        let handed = iOS.handed
        await reminder.look()
        XCTAssertEqual(iOS.handed, handed, "it was handed over while they're off")
        XCTAssertEqual(iOS.waiting(for: chords), [:])
        iOS.says = .granted
        await reminder.look()
        XCTAssertEqual(reminder.permission, .granted)
        XCTAssertEqual(iOS.waiting(for: chords).count, 2)
    }

    /// iOS has them all back once notifications are on again: the one moved in the meantime at its old time, the one switched
    /// off, and the one whose routine was deleted.
    func testWhatChangedWhileTheyWereOffIsPutRightOnComingBack() async throws {
        let iOS = StandInForIOS(says: .granted), reminder = try makeReminder(iOS), bends = UUID()
        library[bends] = ("Bends", 2)
        for routine in [chords, scales, bends] { await switchOn(reminder, routine)?.value }
        iOS.says = .denied
        await reminder.look()
        reminder.setSchedule(.init(isOn: true, weekdays: [4], hour: 19, minute: 15), for: chords,
                             name: "Chords", blockCount: 4)
        reminder.setSchedule(.init(isOn: false, weekdays: [2, 4], hour: 18, minute: 30), for: scales,
                             name: "Scales", blockCount: 1)
        reminder.cancel(routineUID: bends)
        library[bends] = nil
        await reminder.look()
        XCTAssertEqual(iOS.held.count, 6, "it let go of one while they were off: the stand-in is wrong")
        iOS.says = .granted
        await reminder.look()
        XCTAssertEqual(iOS.waiting(for: chords), [4: "Chords, 4 blocks, 19:15"])
        XCTAssertEqual(iOS.waiting(for: scales), [:], "it's off")
        XCTAssertEqual(iOS.waiting(for: bends), [:], "its routine has gone")
    }

    /// Started with its settings out of reach, Red Moon has nothing stored for a reminder that iOS still holds. Its routine is
    /// there, so nobody has taken it away.
    func testOneWithNothingStoredForItIsLeftWhileItsRoutineIsThere() async throws {
        let iOS = StandInForIOS(says: .granted)
        await switchOn(try makeReminder(iOS), chords)?.value
        let started = try makeReminder(iOS)     // each has settings of its own, and this one's are empty
        await started.look()
        XCTAssertEqual(iOS.waiting(for: chords).count, 2)
        library[chords] = nil
        await started.look()
        XCTAssertEqual(iOS.waiting(for: chords), [:], "its routine has gone")
    }

    /// Coming back hands over what iOS is missing and nothing else: not what it's holding already, not one that's off, and not
    /// one whose routine has gone.
    func testComingBackLeavesTheRestAlone() async throws {
        let iOS = StandInForIOS(says: .granted), reminder = try makeReminder(iOS)
        await switchOn(reminder, chords)?.value
        let handed = iOS.handed
        await reminder.look()
        XCTAssertEqual(iOS.handed, handed, "it was handed over again")

        await switchOn(reminder, scales, days: [7])?.value
        iOS.remove(iOS.held.keys.filter { $0.hasSuffix(".7") || $0.hasSuffix(".2") })
        library[scales] = nil
        await reminder.look()
        XCTAssertEqual(iOS.waiting(for: scales), [:], "its routine has gone")
        XCTAssertEqual(iOS.waiting(for: chords).count, 2, "one of its two days was missing")

        reminder.setSchedule(.init(isOn: false, weekdays: [2, 4], hour: 18, minute: 30), for: chords,
                             name: "Chords", blockCount: 4)
        await reminder.look()
        XCTAssertEqual(iOS.waiting(for: chords), [:], "it's off")
    }

    /// What only a phone could show before a test could be iOS: a day unticked, a routine deleted, and one gone some other way
    /// (ADR 0186 D3).
    func testWhatsTakenAwayIsTakenFromIOS() async throws {
        let iOS = StandInForIOS(says: .granted), reminder = try makeReminder(iOS)
        await switchOn(reminder, chords)?.value
        await switchOn(reminder, chords, days: [4])?.value
        XCTAssertEqual(Set(iOS.waiting(for: chords).keys), [4])
        await switchOn(reminder, scales, days: [7])?.value
        reminder.cancel(routineUID: chords)
        XCTAssertEqual(iOS.waiting(for: chords), [:])
        XCTAssertEqual(iOS.held.count, 1)
        await reminder.reconcile(liveRoutineUIDs: [])
        XCTAssertEqual(iOS.held.count, 0)
    }

    /// Where the app's own finds a routine's name and length to hand it over again. Finding nothing would lose it in silence.
    func testTheLibrarySaysWhatItsNotificationSays() throws {
        let store = try ModelContainer(for: Schema(PocketStore.models),
                                       configurations: .init(isStoredInMemoryOnly: true))
        let routines = ["Chords", "Scales"].map { Routine(name: $0) }
        routines.forEach(store.mainContext.insert)
        let found = PracticeReminder.material(of: routines[1].uid, in: store)
        XCTAssertEqual(found?.name, "Scales")
        XCTAssertEqual(found?.blockCount, 0)
        XCTAssertNil(PracticeReminder.material(of: UUID(), in: store), "a routine that's gone")
    }

    /// Nothing is asked of iOS, or said about it, in a preview.
    func testWithoutIOSThereIsNothingToSay() async throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "RemindersReachIOSTests-none"))
        let reminder = PracticeReminder(defaults: defaults, centre: nil)
        await reminder.look()
        XCTAssertNil(reminder.ask())
        XCTAssertNil(reminder.permission)
        XCTAssertNil(reminder.isSilent)
    }
}
