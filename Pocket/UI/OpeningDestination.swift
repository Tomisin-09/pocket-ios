import SwiftUI

extension View {
    /// Pushes a screen while there's something to open, and a **new** screen when that changes for something
    /// else. Without the `.id`, SwiftUI keeps the screen it has: a second song opened over the first left the
    /// first one's player up, playing the first one's audio. An iPad's sidebar can do that, since its **+**
    /// works with a song open (ADR 0382 D3).
    ///
    /// Bool-bound, not `item:`-bound: a just-inserted model's `persistentModelID` changes on the first
    /// autosave, and an item-based destination closes when it does (ADR 0090, `docs/swiftdata-gotchas.md`).
    /// The object itself stays the same through that, so its identity is what the `.id` uses.
    func navigationDestination<Item: AnyObject, Screen: View>(
        opening item: Binding<Item?>, @ViewBuilder screen: @escaping (Item) -> Screen) -> some View {
        navigationDestination(isPresented: Binding(get: { item.wrappedValue != nil },
                                                   set: { if !$0 { item.wrappedValue = nil } })) {
            if let object = item.wrappedValue { screen(object).id(ObjectIdentifier(object)) }
        }
    }
}
