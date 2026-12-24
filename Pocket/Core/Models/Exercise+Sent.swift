import Foundation

/// A drill somebody sent on its own (ADR 0399): yours to read and keep without the plan, as a routine is (0393).
/// Practising it is the plan's. One that came in a routine isn't marked: it's read from that routine.
extension Exercise {
    var wasReceived: Bool { receivedFrom != nil }

    /// Whether it opens as a page to read, in place of the wall. The one rule, asked by the gate alone.
    func opensToRead(planIsOff: Bool) -> Bool { planIsOff && wasReceived }
}
