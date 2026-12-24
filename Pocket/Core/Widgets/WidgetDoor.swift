import Foundation
import Observation

/// **Where a widget or a Control Center button leads** (ADR 0396 D4).
enum WidgetDoor: Equatable, Sendable {
    /// The song practised last, by its `sourceID`.
    case song(String)
    /// The Metronome, with the click started as it last played.
    case metronome
    case tuner

    /// Not registered in the app's Info.plist, and that's the point: iOS hands a widget's address straight to the
    /// app it came with, so nothing else on the phone, no web page and no message, can open one of these doors.
    private static let scheme = "redmoon-widget"

    var url: URL? {
        var address = URLComponents()
        address.scheme = Self.scheme
        switch self {
        case .song(let id):
            address.host = "song"
            address.queryItems = [URLQueryItem(name: "id", value: id)]
        case .metronome: address.host = "metronome"
        case .tuner: address.host = "tuner"
        }
        return address.url
    }

    /// The door an address names, or `nil` for any address that isn't a widget's.
    init?(_ url: URL) {
        guard url.scheme == Self.scheme, let address = URLComponents(url: url, resolvingAgainstBaseURL: false)
        else { return nil }
        switch address.host {
        case "metronome": self = .metronome
        case "tuner": self = .tuner
        case "song":
            guard let id = address.queryItems?.first(where: { $0.name == "id" })?.value, !id.isEmpty else { return nil }
            self = .song(id)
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
