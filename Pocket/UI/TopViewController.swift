import UIKit

extension UIApplication {
    /// The controller everything else is under: the key window's root, followed up through whatever it presents. A
    /// controller already on its way out is not one to present from. `nil` when there's no window, which only
    /// happens with no scene in the foreground.
    var topViewController: UIViewController? {
        let windows = connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        var top = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController
        while let presented = top?.presentedViewController, !presented.isBeingDismissed {
            top = presented
        }
        return top
    }
}
