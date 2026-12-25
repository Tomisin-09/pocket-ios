import XCTest
@testable import Pocket

/// **Landscape is a lease, not a flag** (ADR 0226 D4).
///
/// The orientation mask is one process-wide slot. It used to be written straight from the practice
/// screen's `onAppear`/`onDisappear`, which is right for exactly one screen at a time: the moment two
/// landscape screens overlap, the outgoing one's teardown narrows the mask the incoming one just
/// widened. `KeepAwakeLease` shipped that bug (device pass 2026-08-06); these pin the same properties
/// here — the mask follows the *count*, the count survives interleaved teardown, and an unbalanced
/// release can't poison it.
///
/// Assertions are **deltas** against `holderCount`, never absolutes — the count is process-global for
/// the whole test run.
///
/// The mask the running app holds is the one for **its device**: on an iPad, all four orientations
/// whatever the count (ADR 0382 D5), so these run on either simulator. The pure rule is pinned for
/// both devices in `testLandscapeIsAllowedWhileAnyoneAsksAndOnlyThen` and
/// `testAnIPadAllowsEveryOrientationWhateverTheCount`.
@MainActor
final class OrientationLeaseTests: XCTestCase {

    /// What the running app's mask should be with this many holders, on the device the tests run on.
    private func expected(holders: Int) -> UIInterfaceOrientationMask {
        OrientationLease.mask(holders: holders, onPad: OrientationLease.onPad)
    }

    /// ADR 0382 D5: on an iPad the window turns with the device. The gate stands aside, so a claim
    /// neither widens nor narrows anything, and its rotation request is never made.
    func testAnIPadAllowsEveryOrientationWhateverTheCount() {
        XCTAssertEqual(OrientationLease.mask(holders: 0, onPad: true), .all)
        XCTAssertEqual(OrientationLease.mask(holders: 1, onPad: true), .all)
        XCTAssertEqual(OrientationLease.mask(holders: 3, onPad: true), .all)
        XCTAssertTrue(OrientationLease.mask(holders: 0, onPad: true).contains(.portraitUpsideDown))
        XCTAssertFalse(OrientationLease.mask(holders: 3, onPad: false).contains(.portraitUpsideDown),
                       "the iPhone never turns upside down")
    }

    func testLandscapeIsAllowedWhileAnyoneAsksAndOnlyThen() {
        XCTAssertEqual(OrientationLease.mask(holders: 0), .portrait)
        XCTAssertEqual(OrientationLease.mask(holders: 1), [.portrait, .landscape])
        XCTAssertEqual(OrientationLease.mask(holders: 3), [.portrait, .landscape])
    }

    /// ADR 0404 D7: *Full screen* holds the phone on its side, whichever way it's held, and only while it's asked
    /// for. An iPad's window is the player's to turn.
    func testHeldSidewaysAPhoneIsOnlyEverOnItsSide() {
        XCTAssertEqual(OrientationLease.mask(holders: 1, sideways: 1), .landscape)
        XCTAssertEqual(OrientationLease.mask(holders: 3, sideways: 1), .landscape, "whoever else allows upright")
        XCTAssertEqual(OrientationLease.mask(holders: 1, sideways: 0), [.portrait, .landscape])
        XCTAssertEqual(OrientationLease.mask(holders: 1, sideways: 1, onPad: true), .all)
    }

    /// **The bug, as a test.** One landscape screen replacing another: the incoming screen claims
    /// before the outgoing one lets go. Landscape must stay allowed throughout.
    func testAnOverlapNeverNarrowsTheMask() {
        let start = OrientationLease.holderCount
        var outgoing = OrientationClaim()
        var incoming = OrientationClaim()
        outgoing.take()
        incoming.take()
        outgoing.give()
        XCTAssertEqual(OrientationLease.holderCount, start + 1,
                       "the outgoing screen's teardown must not release the incoming screen's claim")
        XCTAssertEqual(AppDelegate.orientationMask, expected(holders: 1))

        incoming.give()
        XCTAssertEqual(OrientationLease.holderCount, start)
        if start == 0 {
            XCTAssertEqual(AppDelegate.orientationMask, expected(holders: 0),
                           "the last one out narrows it back")
        }
    }

    /// SwiftUI re-fires `onAppear`, and a screen can be torn down twice. Neither may move the count.
    func testAClaimIsIdempotentInBothDirections() {
        let start = OrientationLease.holderCount
        var claim = OrientationClaim()
        claim.take()
        claim.take()
        XCTAssertEqual(OrientationLease.holderCount, start + 1, "taking twice is still one holder")
        claim.give()
        claim.give()
        XCTAssertEqual(OrientationLease.holderCount, start, "and giving twice still releases one")
    }

    /// An unbalanced release is floored at zero, or it would defeat every later claim.
    func testAnUnbalancedReleaseCannotGoNegative() {
        let start = OrientationLease.holderCount
        for _ in 0...start { OrientationLease.release() }
        XCTAssertEqual(OrientationLease.holderCount, 0)

        var claim = OrientationClaim()
        claim.take()
        XCTAssertEqual(OrientationLease.holderCount, 1, "a claim after the extra release still counts")
        XCTAssertEqual(AppDelegate.orientationMask, expected(holders: 1))
        claim.give()
        for _ in 0..<start { OrientationLease.retain() }
    }
}
