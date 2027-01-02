import XCTest

/// **The manual's screens at large text** (ADR 0213, its Pass C), each photographed from the top of the page to the bottom.
///
/// **The way in is walked at the usual size.** September's sweep ran the whole shoot at the largest one, where a row can be six
/// screens down: every pass stopped at a tap it couldn't make, and nothing was filed. Here a test opens its screen as it always
/// does and takes the manual's picture. Then it asks for each size in `POCKET_SHOOT_TEXT_SIZES`, photographs the page, and has
/// the usual size back and the page where it was before it goes on. `shoot-manual.sh` reads the asking in the run's own log,
/// since a test has no way to change the device it runs on.
///
/// A page is two attachments: the picture, and where everything on it is. The second is what says that a button is never
/// clear of the bar over it, or that a line is wider than the screen.
extension ManualShotCase {

    /// The sizes to add, by `simctl`'s names. None in an ordinary shoot.
    static var textSizes: [String] {
        (ProcessInfo.processInfo.environment["POCKET_SHOOT_TEXT_SIZES"] ?? "").split(separator: " ").map(String.init)
    }

    /// An iPhone SE shows less of a page than the phone these tests were written on, so what a screen's state asks to be in the
    /// frame can be further down. In a large-text shoot the page is photographed to its end, and that's in the log, not a failure.
    var photographsTheWholePage: Bool { !Self.textSizes.isEmpty }

    /// What a size is called in a picture's name: how large 17-point text comes out, in hundredths.
    static let percentOfUsual = [
        "extra-large": 112, "extra-extra-large": 124, "extra-extra-extra-large": 135, "accessibility-medium": 165,
        "accessibility-large": 194, "accessibility-extra-large": 235, "accessibility-extra-extra-large": 276,
        "accessibility-extra-extra-extra-large": 312
    ]

    /// Pictures of a page another picture in the same test has already walked, further down.
    static let furtherDownTheSamePage: Set = ["journal/month-heatmap", "songs/song-edit"]

    /// A page is given up on after this many: a library of sixty rows says no more in its twelfth screen than in its third.
    static let pagesAtMost = 9

    @MainActor
    func photographAtLargeText(_ app: XCUIApplication, slug: String, screen: String) {
        guard !Self.textSizes.isEmpty, !Self.furtherDownTheSamePage.contains(slug) else { return }
        let usual = look(at: app)
        for size in Self.textSizes {
            let first = top(of: app, from: change(to: size, in: app, from: look(at: app)))
            let name = "\(slug)@\(Self.percentOfUsual[size] ?? 0)"
            photographPages(of: app, from: first, named: name, screen: screen)
            // Once a screen and after its pictures: it scrolls the page to what it's checking, and leaves it there.
            if size == Self.textSizes.first { applesAudit(of: app, named: name) }
            bring(app, backTo: first)
        }
        _ = change(to: "large", in: app, from: look(at: app))
        bring(app, backTo: usual)
    }

    // MARK: - What's on the screen

    /// Something on the screen, and how it moves: with the page, sideways in a strip of its own, or not at all.
    struct Seen {
        let type: XCUIElement.ElementType
        let label: String, identifier: String, value: String
        let frame: CGRect
        let isEnabled: Bool
        var isOnThePage = false, isInAStrip = false

        /// What tells it from the rest, wherever it's moved to.
        var name: String { "\(type.rawValue)|\(label)|\(identifier)" }
    }

    /// The screen at one moment. `page` is the part that scrolls, where there is one.
    struct Look {
        var seen: [Seen] = []
        var page: CGRect?
        var pageIsAList = false
        var window = CGRect.zero
        /// Under a menu, which is a list, where a drag would choose something. A sheet has iOS's region for closing it too, and
        /// after that a grabber or a title bar of its own.
        var isUnderAMenu: Bool {
            guard pageIsAList, let region = seen.lastIndex(where: { $0.identifier == "PopoverDismissRegion" })
            else { return false }
            return !seen[region...].contains { $0.type == .navigationBar || $0.label == "Sheet Grabber" }
        }
        /// How far down the page is, where iOS says: its scroll bar reads *0%* at the top.
        var isAtTheTop: Bool? {
            seen.last { $0.label.hasPrefix("Vertical scroll bar") && $0.isOnThePage }.map { $0.value.hasPrefix("0%") }
        }
    }

    /// One picture of the tree, which costs the same as asking one element for its frame.
    @MainActor
    func look(at app: XCUIApplication) -> Look {
        guard let root = try? app.snapshot() else { return Look() }
        let scrolling: Set<XCUIElement.ElementType> = [.scrollView, .collectionView, .table]
        // The page is the last tall scroll view that isn't inside another: a sheet comes after what it covers.
        var pages: [XCUIElementSnapshot] = []
        func find(_ here: XCUIElementSnapshot) {
            guard !scrolling.contains(here.elementType) || here.frame.height < root.frame.height * 0.3 else {
                return pages.append(here)
            }
            here.children.forEach(find)
        }
        find(root)
        var look = Look(page: pages.last?.frame.intersection(root.frame),
                        pageIsAList: pages.last.map { $0.elementType != .scrollView } ?? false, window: root.frame)
        func read(_ here: XCUIElementSnapshot, onThePage: Bool, inAStrip: Bool) {
            let isThePage = pages.last.map { ($0 as AnyObject) === (here as AnyObject) } ?? false
            look.seen.append(Seen(type: here.elementType, label: here.label, identifier: here.identifier,
                                  value: here.value as? String ?? "", frame: here.frame, isEnabled: here.isEnabled,
                                  isOnThePage: onThePage, isInAStrip: inAStrip))
            let strip = inAStrip || (onThePage && scrolling.contains(here.elementType))
            here.children.forEach { read($0, onThePage: onThePage || isThePage, inAStrip: strip) }
        }
        read(root, onThePage: false, inAStrip: false)
        return look
    }

    /// How far the page has moved between two looks, down being more. `nil` where nothing is on both.
    private func movement(from before: Look, to after: Look) -> CGFloat? {
        func places(_ look: Look) -> [String: CGFloat] {
            Dictionary(grouping: look.seen.filter { $0.isOnThePage && !$0.isInAStrip && !$0.label.isEmpty }, by: \.name)
                .filter { $0.value.count == 1 && !$0.key.contains("scroll bar") }.mapValues { $0[0].frame.minY }
        }
        let now = places(after)
        let moved = places(before).compactMap { name, was in now[name].map { $0 - was } }.sorted()
        return moved.isEmpty ? nil : moved[moved.count / 2]
    }

    // MARK: - Moving

    /// Ask for a size, and wait until the screen has changed for it and then held still.
    @MainActor
    private func change(to size: String, in app: XCUIApplication, from before: Look) -> Look {
        print("TEXT-SIZE \(size)")
        fflush(stdout)
        let asked = Date(), frames = before.seen.map(\.frame)
        var last = before, changed = false
        while Date().timeIntervalSince(asked) < 12 {
            RunLoop.current.run(until: Date().addingTimeInterval(0.4))
            let now = look(at: app)
            changed = changed || now.seen.map(\.frame) != frames
            if changed, now.seen.map(\.frame) == last.seen.map(\.frame) { return now }
            last = now
        }
        note(changed ? "still moving 12 s after \(size)" : "nothing here changed for \(size)")
        return last
    }

    /// Drag the page by `distance`, down being more. It coasts on for about a third as far again, hold or no hold, and at twice
    /// the speed for more than as far again. In the page's own margin, because a drag that starts on a control, or on the
    /// Metronome's tape, doesn't scroll.
    @MainActor
    private func drag(_ page: CGRect, by distance: CGFloat, from start: CGFloat, in app: XCUIApplication) {
        let corner = app.coordinate(withNormalizedOffset: .zero)
        let from = corner.withOffset(CGVector(dx: page.minX + 7, dy: page.minY + page.height * start))
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: distance)),
                   withVelocity: .default, thenHoldForDuration: 0.2)
    }

    /// The top of the page, for a picture the test scrolled down to take.
    @MainActor
    private func top(of app: XCUIApplication, from start: Look) -> Look {
        var now = start
        for _ in 0..<20 where now.isAtTheTop == false {
            guard let page = now.page else { break }
            drag(page, by: page.height * 0.5, from: 0.3, in: app)
            now = look(at: app)
        }
        return now
    }

    /// Scroll until the page is where it was in `before`, by how far off it still is, so a sheet is never pulled past its top.
    @MainActor
    private func bring(_ app: XCUIApplication, backTo before: Look) {
        guard let page = before.page, !before.isUnderAMenu else { return }
        for _ in 0..<30 {
            let now = look(at: app)
            // Too far down to have anything in common with it: most of a screen at a time.
            let off = movement(from: now, to: before) ?? page.height * 0.6
            // Any less is too short to be a drag.
            guard abs(off) > 12 else { return }
            let step = min(abs(off), page.height * 0.6)
            drag(page, by: off > 0 ? step : -step, from: off > 0 ? 0.25 : 0.8, in: app)
        }
        note("couldn't put the page back where it was")
    }

    // MARK: - Pictures

    @MainActor
    private func photographPages(of app: XCUIApplication, from first: Look, named name: String, screen: String) {
        var now = first, down: CGFloat = 0
        for number in 1...Self.pagesAtMost {
            attach(now, of: app, named: "\(name)-\(number)", screen: screen, down: down)
            guard let page = now.page, !now.isUnderAMenu else { break }
            // From the middle, clear of a bar at either end; then from nearer the top, under a bar that fills the lower half.
            let last = now
            var moved: CGFloat = 0
            for start in [0.62, 0.38] where abs(moved) < 2 {
                drag(page, by: -page.height * (start - 0.06), from: start, in: app)
                now = look(at: app)
                moved = movement(from: last, to: now) ?? -page.height * 0.5
            }
            guard abs(moved) >= 2 else { break }
            // Too far on for the two pictures to meet.
            if -moved > page.height * 0.84 {
                drag(page, by: -moved - page.height * 0.7, from: 0.3, in: app)
                now = look(at: app)
                moved = movement(from: last, to: now) ?? moved
            }
            down -= moved
            if number == Self.pagesAtMost { note("\(name): more of the page than \(number) pictures") }
        }
    }

    @MainActor
    private func attach(_ look: Look, of app: XCUIApplication, named name: String, screen: String, down: CGFloat) {
        let file = name.replacingOccurrences(of: "/", with: "-")
        let picture = XCTAttachment(screenshot: photograph(app))
        picture.name = file
        picture.lifetime = .keepAlways
        add(picture)

        let page: [String: Any] = [
            "screen": screen, "down": down, "window": [look.window.width, look.window.height],
            "page": look.page.map { [$0.minX, $0.minY, $0.width, $0.height] } ?? [],
            "seen": look.seen.filter { !$0.label.isEmpty || !$0.identifier.isEmpty || !$0.value.isEmpty }.map { one in
                ["type": Self.name(for: one.type), "label": one.label, "identifier": one.identifier, "value": one.value,
                 "enabled": one.isEnabled, "onThePage": one.isOnThePage, "inAStrip": one.isInAStrip,
                 "frame": [one.frame.minX, one.frame.minY, one.frame.width, one.frame.height]] as [String: Any]
            }
        ]
        write(page, as: file + ".places")
    }

    @MainActor
    private func write(_ what: Any, as name: String) {
        guard let data = try? JSONSerialization.data(withJSONObject: what, options: [.sortedKeys]),
              let text = String(data: data, encoding: .utf8) else { return note("\(name) wouldn't be written down") }
        let places = XCTAttachment(string: text)
        places.name = name
        places.lifetime = .keepAlways
        add(places)
    }

    /// What Apple's own audit says of the screen. Nothing it finds fails the test: many aren't faults.
    /// Without the contrast check, which has nothing to do with size, and the one for Dynamic Type, which changes the size itself.
    @MainActor
    private func applesAudit(of app: XCUIApplication, named name: String) {
        guard ProcessInfo.processInfo.environment["POCKET_SHOOT_APPLES_AUDIT"] == "1" else { return }
        var found: [[String: Any]] = []
        let checks: XCUIAccessibilityAuditType = [.textClipped, .hitRegion, .elementDetection,
                                                  .sufficientElementDescription, .trait]
        do {
            try app.performAccessibilityAudit(for: checks) { issue in
                let frame = issue.element?.frame ?? .zero
                found.append(["check": issue.auditType.rawValue, "says": issue.compactDescription,
                              "more": issue.detailedDescription, "label": issue.element?.label ?? "",
                              "frame": [frame.minX, frame.minY, frame.width, frame.height]])
                return true
            }
        } catch { note("Apple's audit stopped: \(error.localizedDescription)") }
        write(found, as: name.replacingOccurrences(of: "/", with: "-") + ".apple")
    }
}
