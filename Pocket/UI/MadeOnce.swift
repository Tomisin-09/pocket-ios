import SwiftUI

/// What a screen owns and has to make, such as a player with its audio engine: made when the screen first draws,
/// once, and kept for as long as the screen is open (ADR 0388).
///
/// `@State` keeps the first value it's given, but it's **given one every time the view is made**, and SwiftUI makes
/// views freely: a `NavigationLink` makes its destination with the row it's in, and a sheet's closure runs again with
/// every change to the screen under it. The Library made an audio engine for every song on screen that way, and
/// again after every save. This is given the recipe instead, as `@StateObject` is, for classes that are `@Observable`.
///
/// **Once a visit, not once a view.** A row can show the one screen it made again and again. Kept in a `@State`, what
/// the first visit made and stopped would still be there for the second; `@StateObject` runs the recipe each time.
@propertyWrapper
struct MadeOnce<Value>: DynamicProperty {

    /// Publishes nothing, so filling it while a body runs sets nothing off.
    private final class Box: ObservableObject {
        private let make: () -> Value
        private(set) var made: Value?

        init(_ make: @escaping () -> Value) { self.make = make }

        var value: Value {
            if let made { return made }
            let value = make()
            made = value
            return value
        }
    }

    @StateObject private var box: Box

    init(wrappedValue make: @autoclosure @escaping () -> Value) {
        _box = StateObject(wrappedValue: Box(make))
    }

    @MainActor var wrappedValue: Value { box.value }

    /// What's been made so far, or `nil` if nothing has used it yet. For a screen that's closing: `$click?.stop()` has
    /// nothing to stop then, where `click.stop()` would make one first.
    @MainActor var projectedValue: Value? { box.made }
}
