import Foundation
import Observation

/// **Where a widget or a Control Center button leads** (ADR 0396 D4).
enum WidgetDoor: Equatable, Sendable {
    /// The song practised last, by its `sourceID`.
    case song(String)
    /// The Metronome, with the click started as it last played.
    case metronome
    case tuner
    /// A routine's page, by its `uid`, and the same routine playing (ADR 0406 D3).
    case routine(UUID)
    case startRoutine(UUID)
    /// The Practice hub, where a routine to be reminded of is picked.
    case practice
    /// A round of the puzzle's widget's own puzzle, starting with this question of its (ADR 0407 D4).
    case puzzle(UUID)

    /// Not registered in the app's Info.plist, and that's the point: iOS hands a widget's address straight to the
    /// app it came with, so nothing else on the phone, no web page and no message, can open one of these doors.
    private static let scheme = "redmoon-widget"

    var url: URL? {
        var address = URLComponents()
        address.scheme = Self.scheme
        switch self {
        case .song(let id): (address.host, address.queryItems) = ("song", Self.items(id))
        case .metronome: address.host = "metronome"
        case .tuner: address.host = "tuner"
        case .routine(let uid): (address.host, address.queryItems) = ("routine", Self.items(uid.uuidString))
        case .startRoutine(let uid): (address.host, address.queryItems) = ("start", Self.items(uid.uuidString))
        case .practice: address.host = "practice"
        case .puzzle(let question): (address.host, address.queryItems) = ("puzzle", Self.items(question.uuidString))
        }
        return address.url
    }

    private static func items(_ id: String) -> [URLQueryItem] { [URLQueryItem(name: "id", value: id)] }

    /// The door an address names, or `nil` for any address that isn't a widget's.
    init?(_ url: URL) {
        guard url.scheme == Self.scheme, let address = URLComponents(url: url, resolvingAgainstBaseURL: false)
        else { return nil }
        let id = address.queryItems?.first { $0.name == "id" }?.value ?? "", uid = UUID(uuidString: id)
        switch (address.host, uid) {
        case ("metronome", _): self = .metronome
        case ("tuner", _): self = .tuner
        case ("practice", _): self = .practice
        case ("song", _) where !id.isEmpty: self = .song(id)
        case ("routine", let uid?): self = .routine(uid)
        case ("start", let uid?): self = .startRoutine(uid)
        case ("puzzle", let uid?): self = .puzzle(uid)
        default: return nil
        }
    }
}

/// A mailbox, not a state, for the same reasons as `NotificationRouter`: a tap can arrive before there's a screen
/// to act on it, from a place no view can reach (an app intent), and it must open its door once.
@MainActor
@Observable
final class WidgetDoors {
    static let shared = WidgetDoors()

    private(set) var pending: WidgetDoor?

    init() {}

    func open(_ door: WidgetDoor) { pending = door }

    /// Take the door that was asked for, if any, and forget it. Whoever can't open it still takes it: a song that's
    /// gone means Home, saying nothing.
    func take() -> WidgetDoor? {
        defer { pending = nil }
        return pending
    }
}
