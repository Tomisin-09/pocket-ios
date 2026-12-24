import Foundation

/// Whether the send screens offer a link (ADR 0392). **Debug builds only for now**: a link needs the page it opens on
/// to be live, and Red Moon needs to be allowed to open it from Messages. Until both are so, a link somebody sent
/// would open a missing page. Reading one works in every build.
///
/// Turning it on is its own decision, recorded in the ADR, with the steps it lists done first.
enum PracticeLinkSending {
    static var isOn: Bool {
        #if DEBUG
        return UITestRuntime.practiceLinksAreOn
        #else
        return false
        #endif
    }
}
