import SwiftUI
import UserNotifications

// Per-screen orientation control (ADR 0042). Pure SwiftUI has no first-class per-view
// orientation lock, so the app is portrait-locked by default and individual screens opt
// into landscape. `Info.plist` lists the allowed orientations app-wide (portrait +
// landscape); this gate narrows them per screen by driving the app delegate's
// `supportedInterfaceOrientationsFor` from app state. Without the gate every screen would
// become rotatable the moment landscape is added to `Info.plist`.
//
// **iPhone only (ADR 0382 D5).** On an iPad the window turns with the device in all four
// orientations, and the gate allows every one of them: iPadOS doesn't promise to honour an
// orientation lock, and a window there can be any shape anyway. Layout follows the window's size
// (`WindowLayout`), not its orientation. An iPhone app running on an iPad in compatibility mode
// reports the phone idiom, so it keeps the iPhone's gate.

/// App delegate: answers UIKit's orientation query from a mutable mask, and — since ADR 0186 D6 —
/// receives notification taps.
///
/// **The second job is unrelated to the first, and that is a real (small) cost noted rather than
/// hidden.** A `UNUserNotificationCenterDelegate` must be set *before the app finishes launching*,
/// or a tap that woke the app cold is delivered to nobody; `@UIApplicationDelegateAdaptor` on
/// `PocketApp` is the app's only hook that early, and introducing a second delegate to keep this
/// file single-purpose would mean two of them competing for the same registration. The tap handling
/// itself lives in the extension at the foot of this file, and it does one thing: hand a `uid` to
/// `NotificationRouter`.
final class AppDelegate: NSObject, UIApplicationDelegate {
    /// The orientations currently allowed. Defaults to portrait — only a screen that opts
    /// in (via `.landscapeEnabled()`) widens it, through `OrientationLease`. On an iPad it is
    /// set to all four at launch and stays there (ADR 0382 D5).
    static var orientationMask: UIInterfaceOrientationMask = .portrait

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // First, before any window asks which orientations it may take: on an iPad, all four.
        AppDelegate.orientationMask = OrientationLease.mask(holders: 0, onPad: OrientationLease.onPad)
        // Install the global Futura navigation-title appearance once, before any bar is built
        // (ADR 0110). Isolated here so the whole feature is this call plus `NavigationBarStyle`.
        NavigationBarStyle.apply()
        // The same for every segmented control's labels (ADR 0061), which SwiftUI gives no font hook.
        SegmentedControlStyle.apply()
        // The one way off the keyboard, on every text surface — its own window, not a toolbar that
        // each screen has to remember to attach (see `KeyboardDismissAccessory`).
        KeyboardDismissAccessory.install()
        // Kill animations under UI test (ADR 0146). XCUITest blocks on app-idle before every
        // query and every tap, so each transition's duration is spent by the *test*, not just
        // by the app — and a loaded CI runner multiplies it. Done here rather than in the tests
        // because it has to land before the first view is built.
        if UITestRuntime.isActive {
            UIView.setAnimationsEnabled(false)
        }
        // Receive notification taps (ADR 0186 D6). Set here, in `didFinishLaunching`, because a tap
        // that launched the app cold is delivered to the delegate as soon as launch completes — set
        // it any later and that delivery has already been dropped, silently, on exactly the path
        // that matters most.
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    /// A click can outlast its screen but not the app (ADR 0405). iOS doesn't always say it's ending one, so the next launch
    /// puts the widgets right as well.
    func applicationWillTerminate(_ application: UIApplication) {
        LoneClick.shared.redMoonIsClosing()
    }

    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        AppDelegate.orientationMask
    }
}

/// Sets the allowed orientation mask and asks the active scene to re-evaluate it, so a
/// revert to `.portrait` actively rotates the device back if it's currently in landscape.
/// `OrientationLease` is its one caller — a screen that wrote it directly would be back to the
/// last-writer-wins bug the lease exists to prevent.
enum OrientationGate {
    // Touches `UIApplication.shared` and the scene's geometry, all main-actor APIs (and
    // `AppDelegate.orientationMask` is main-actor isolated too), so the call must be on the
    // main actor — Swift 6 enforces this. The `.onAppear`/`.onDisappear` callers already are.
    @MainActor
    static func set(_ mask: UIInterfaceOrientationMask) {
        AppDelegate.orientationMask = mask
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene }).first else { return }
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask))
        // Every window, not `windows.first`: the scene can hold a second one (the keyboard's
        // checkmark, `KeyboardDismissAccessory`), and which of the two is first is not ours to assume.
        for window in scene.windows {
            window.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        }
    }
}

/// Who is asking for landscape — **reference-counted, because the mask it drives is global** (ADR
/// 0226 D4). The mask is one process-wide slot, and it used to be written straight from a screen's
/// `onAppear`/`onDisappear` pair. That is right for exactly one screen at a time: the moment two
/// overlap, the outgoing screen's `onDisappear` narrows the mask the incoming one just widened, and
/// SwiftUI does not promise which of the pair runs first. `KeepAwakeLease` shipped that bug and was
/// fixed by this shape (device pass 2026-08-06); the gate had the same shape and was safe only
/// because one screen used it.
@MainActor
enum OrientationLease {
    private static var holders = 0
    /// Those of them asking for the phone on its side, whichever way it's held (ADR 0404 D7).
    private static var sidewaysHolders = 0

    /// How many screens are currently asking. Exposed for tests, which assert *deltas* — the count is
    /// process-global across a run.
    static var holderCount: Int { holders }

    /// Whether this is an iPad, where the gate stands aside (ADR 0382 D5). An orientation policy is
    /// about the device, so it may read the idiom; a layout never does (ADR 0382 D2).
    static var onPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    /// The whole decision, pure. On an iPhone, landscape is allowed while anyone asks, and only then. It's the
    /// only one allowed while one of them asks for the phone on its side, so the screen turns there whichever
    /// way the phone is held, its rotation lock on or off (ADR 0404 D7). On an iPad, every orientation, always.
    static func mask(holders: Int, sideways: Int = 0, onPad: Bool = false) -> UIInterfaceOrientationMask {
        if onPad { return .all }
        if sideways > 0 { return .landscape }
        return holders > 0 ? [.portrait, .landscape] : .portrait
    }

    static func retain(sideways: Bool = false) {
        holders += 1
        if sideways { sidewaysHolders += 1 }
        apply()
    }

    static func release(sideways: Bool = false) {
        // Floored rather than trusting balance: an unbalanced release would otherwise drive the count
        // negative and defeat every later `retain`.
        holders = max(0, holders - 1)
        if sideways { sidewaysHolders = max(0, sidewaysHolders - 1) }
        apply()
    }

    /// Writes only on a change, so a second holder arriving or one of two leaving asks the scene for
    /// nothing — a geometry request is a rotation the player may see.
    private static func apply() {
        let next = mask(holders: holders, sideways: sidewaysHolders, onPad: onPad)
        guard next != AppDelegate.orientationMask else { return }
        OrientationGate.set(next)
    }
}

/// One screen's claim on landscape — idempotent in both directions, so a re-fired `onAppear` can't
/// inflate the count and a double teardown can't deflate it.
@MainActor
struct OrientationClaim {
    /// Whether it asks for the phone on its side, rather than only allowing it (ADR 0404 D7).
    var sideways = false
    private var held = false

    init(sideways: Bool = false) { self.sideways = sideways }

    mutating func take() {
        guard !held else { return }
        held = true
        OrientationLease.retain(sideways: sideways)
    }

    mutating func give() {
        guard held else { return }
        held = false
        OrientationLease.release(sideways: sideways)
    }
}

private struct LandscapeEnabled: ViewModifier {
    @State private var claim = OrientationClaim()

    func body(content: Content) -> some View {
        content
            .onAppear { claim.take() }
            // The claim is released, **not** the mask narrowed: another landscape screen may already
            // be on screen and holds landscape through its own claim.
            .onDisappear { claim.give() }
    }
}

private struct HeldSideways: ViewModifier {
    let isOn: Bool

    @State private var claim = OrientationClaim(sideways: true)

    func body(content: Content) -> some View {
        content
            .onAppear { if isOn { claim.take() } }
            .onChange(of: isOn) { _, isOn in if isOn { claim.take() } else { claim.give() } }
            .onDisappear { claim.give() }
    }
}

extension View {
    /// Opt this screen into landscape; reverts to portrait-only (rotating back if needed) once the
    /// last screen asking for it disappears. ADR 0042: only the practice screen uses this. Safe to
    /// apply to a second screen — the lease counts (ADR 0226 D4).
    func landscapeEnabled() -> some View {
        modifier(LandscapeEnabled())
    }

    /// Hold a phone's screen on its side while `isOn`, turning it back once it isn't or the screen has gone. A
    /// puzzle round's *Full screen* (ADR 0404 D7).
    func heldSideways(_ isOn: Bool) -> some View {
        modifier(HeldSideways(isOn: isOn))
    }
}

/// Notification taps (ADR 0186 D6), kept apart from the orientation work above so the two
/// responsibilities at least read separately.
///
/// It resolves nothing and navigates nothing — it reads a `uid` out of the payload and posts it.
/// Resolving a `uid` needs a `ModelContext`, which is a SwiftUI-environment thing and not something
/// an app delegate should be reaching for; `HomeView` does that, where the store already is.
///
/// **The conformance is `@preconcurrency`, and the methods stay on the main actor.** This was got
/// wrong once, on device, and the wrong version is the one that compiles.
///
/// `UIApplicationDelegate` conformance makes `AppDelegate` main-actor isolated, while these
/// requirements are declared nonisolated — so a plain main-actor implementation fails to build:
/// *"non-Sendable parameter type … cannot be sent from caller of protocol requirement"*, because
/// `UNNotificationResponse` and `UNNotification` would cross an isolation boundary. Marking the
/// methods `nonisolated` silences that, and **crashes the app on every tap**: UIKit finishes
/// handling the response on whatever thread the async method completed on, and its snapshot and
/// state-restoration work then asserts off-main. `SIGABRT` inside this method, on
/// `com.apple.root.user-initiated-qos.cooperative` — device-verified 2026-09-02, twice. To the
/// player it looks like the notification unlocking the phone to the home screen.
///
/// `@preconcurrency` on the conformance is the tool for exactly this shape: an API that predates
/// concurrency annotations but does in fact always call back on the main thread. It downgrades the
/// sending error to a runtime check and lets the methods keep the isolation UIKit is relying on.
///
/// So the rule the `Sendable` family of traps actually teaches is narrower than "make it
/// nonisolated": keep non-`Sendable` OS types out of an actor region **when you own the call**
/// (`PracticeReminder.usesSystemNotifications`, `NotificationAuthorization`), and use
/// `@preconcurrency` when the OS owns it and hands you the values.
extension AppDelegate: @preconcurrency UNUserNotificationCenterDelegate {

    /// A tap. The **`uid`**, never a `persistentModelID` — see `PracticeReminder.content`.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        let info = response.notification.request.content.userInfo
        guard let raw = info[PracticeReminder.routineUIDKey] as? String,
              let uid = UUID(uuidString: raw) else { return }
        NotificationRouter.shared.open(routineUID: uid)
    }

    /// Show the reminder even when the app is already open.
    ///
    /// It is an appointment the player made, not an interruption the app decided on, so suppressing
    /// it in the foreground would be the app quietly overruling them. `.banner` only — **no
    /// `.badge`**, ever (ADR 0186 D2): a badge is a running tally of things left undone, which is
    /// the absence frame wearing a number.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification)
        async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
