import SwiftUI
import WidgetKit
import XCTest
@testable import Pocket

/// The widgets as they're drawn (ADR 0396 D3). A widget can't grow, so what it says has to fit the smallest one iOS
/// makes: an iPhone SE's, 148 points high with 16 of margin all round.
@MainActor
final class WidgetFacesTests: XCTestCase {

    private static let small = CGSize(width: 116, height: 116)
    private static let medium = CGSize(width: 289, height: 116)

    /// How tall `face` has to be at `width`, with its spacers at their least.
    private func height(_ face: some View, width: CGFloat, text: DynamicTypeSize) -> CGFloat {
        let view = face.environment(\.dynamicTypeSize, text)
            .frame(width: width).fixedSize(horizontal: false, vertical: true)
        return UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: width, height: 1_000)).height
    }

    private func assertFits(_ face: some View, in size: CGSize, _ name: String,
                            file: StaticString = #filePath, line: UInt = #line) {
        for text in [DynamicTypeSize.xSmall, .large, .xxxLarge, .accessibility5] {
            let needed = height(face, width: size.width, text: text)
            XCTAssertGreaterThan(needed, 50, "\(name) at \(text) drew nothing", file: file, line: line)
            XCTAssertLessThanOrEqual(needed, size.height, "\(name) at \(text)", file: file, line: line)
        }
    }

    func testEveryWidgetFitsTheSmallestPhonesWidgetAtEveryTextSize() throws {
        let look = WidgetLook(theme: .standard), song = try XCTUnwrap(WidgetSnapshot.example.song)
        assertFits(SongWidgetFace(song: song, look: look, day: .now, isWide: false), in: Self.small, "small song")
        assertFits(SongWidgetFace(song: song, look: look, day: .now, isWide: true), in: Self.medium, "medium song")
        assertFits(SongWidgetFace(song: nil, look: look, day: .now, isWide: false), in: Self.small, "day one")
        assertFits(MetronomeWidgetFace(click: .init(bpm: 288, marking: "Prestissimo", meter: "12/8"), look: look),
                   in: Self.small, "metronome")
        assertFits(MetronomeWidgetFace(click: .init(bpm: 288, marking: "Prestissimo", meter: "12/8", isOn: true),
                                       look: look), in: Self.small, "metronome, clicking")
        assertFits(TunerWidgetFace(tuner: .init(), look: look), in: Self.small, "tuner")
    }

    /// The same for the reminder's (ADR 0406), with a name that runs to two lines, more blocks than there's room for, and
    /// each thing it can say instead.
    func testTheRemindersWidgetFitsWhateverItSays() throws {
        let look = WidgetLook(theme: .standard)
        var long = try XCTUnwrap(WidgetSnapshot.example.reminders)
        long.routines[0].name = "Fingerpicking and string skipping"
        long.routines[0].symbols = Array(repeating: "stairs", count: 14)
        (long.routines[0].size, long.routines[0].shortSize) = ("14 blocks, about 125 minutes", "14 blocks, ~125 min")
        var locked = long, silent = long
        locked.isLocked = true
        silent.isSilent = true
        let faces: [(String, WidgetSnapshot.Reminders?)] = [
            ("set", long), ("locked", locked), ("silent", silent), ("nothing", nil),
            ("nothing, locked", .init(isLocked: true))]
        for (name, reminders) in faces {
            assertFits(ReminderWidgetFace(reminders: reminders, look: look, now: .now, isWide: false), in: Self.small,
                       "small reminder, \(name)")
            assertFits(ReminderWidgetFace(reminders: reminders, look: look, now: .now, isWide: true), in: Self.medium,
                       "medium reminder, \(name)")
        }
    }

    func testMoreBlocksThanFitAreCounted() {
        XCTAssertEqual([0, 1, 6, 7, 14].map(ReminderWidgetFace.hidden(of:)), [0, 0, 0, 2, 9])
    }

    /// VoiceOver hears the bell and the lock in words, and never both.
    func testTheReminderIsReadAsOneThing() throws {
        var reminders = try XCTUnwrap(WidgetSnapshot.example.reminders)
        let now = Date.now, next = try XCTUnwrap(reminders.showing(at: now))
        let day = WidgetDay.words(forReminder: next.date, on: now)
        XCTAssertEqual(ReminderWidgetFace.spoken(next, in: reminders, on: now),
                       "Next reminder. \(day). Morning Routine. 6 blocks, about 7 minutes")
        reminders.isSilent = true
        XCTAssertEqual(ReminderWidgetFace.spoken(next, in: reminders, on: now),
                       "Next reminder. \(day). Morning Routine. 6 blocks, about 7 minutes. Notifications are off")
        reminders.isLocked = true
        XCTAssertEqual(ReminderWidgetFace.spoken(next, in: reminders, on: now),
                       "Next reminder. \(day). Morning Routine. Practising is part of the plan")
        XCTAssertEqual("\(ReminderWidgetFace.needsPlan).", PlanWallCopy.headline(returning: false),
                       "the wall's own words")
    }

    func testTheSmallSongKeepsTheLouderOfEachPairOfBars() {
        XCTAssertEqual(SongWidgetFace.halved([1, 9, 4, 2, 7]), [9, 4, 7])
        XCTAssertEqual(SongWidgetFace.halved([]), [])
    }

    /// A tinted Home Screen keeps how solid each thing is and drops its colour, so the ▶ needs a fainter disc behind it.
    func testABadgeKeepsItsSymbolWhenTheHomeScreenIsTinted() throws {
        for (mode, disc) in [(WidgetRenderingMode.fullColor, 1.0), (.accented, 0.2)] {
            let badge = WidgetBadge(symbol: "play.fill", ink: .black, fill: .black)
                .environment(\.widgetRenderingMode, mode)
            let image = try XCTUnwrap(ImageRenderer(content: badge).cgImage)
            XCTAssertEqual(try alpha(of: image, across: 0.5, down: 0.08), disc, accuracy: 0.03, "\(mode) disc")
            XCTAssertEqual(try alpha(of: image, across: 0.5, down: 0.5), 1, accuracy: 0.03, "\(mode) symbol")
        }
    }

    /// ▶ or ■, and nothing in between.
    func testTheMetronomesButtonSaysWhetherItsClicking() throws {
        func picture(_ isOn: Bool?) throws -> Data {
            let face = MetronomeWidgetFace(click: .init(isOn: isOn), look: WidgetLook(theme: .standard))
                .frame(width: Self.small.width, height: Self.small.height)
            let image = try XCTUnwrap(ImageRenderer(content: face).uiImage)
            return try XCTUnwrap(image.pngData())
        }
        XCTAssertNotEqual(try picture(nil), try picture(true))
        XCTAssertEqual(try picture(nil), try picture(false))
    }

    /// How solid one point of `image` is, 0 to 1. The point is a share of its width and its height.
    private func alpha(of image: CGImage, across: CGFloat, down: CGFloat) throws -> Double {
        var pixel: [UInt8] = [0, 0, 0, 0]
        let made = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                             space: CGColorSpaceCreateDeviceRGB(),
                             bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        let context = try XCTUnwrap(made), size = CGSize(width: image.width, height: image.height)
        let origin = CGPoint(x: -size.width * across, y: -size.height * (1 - down))
        context.draw(image, in: CGRect(origin: origin, size: size))
        return Double(pixel[3]) / 255
    }

    /// VoiceOver hears one sentence for the card, with nothing said for what isn't there.
    func testTheSongIsReadAsOneThing() throws {
        var song = try XCTUnwrap(WidgetSnapshot.example.song)
        XCTAssertEqual(SongWidgetFace.spoken(song, practised: "Yesterday"),
                       "Jump back in. Binta. Jack Trader. Last practised yesterday. Slowest loop at 75 percent")
        song.artist = ""
        song.spokenSpeed = nil
        XCTAssertEqual(SongWidgetFace.spoken(song, practised: "Today"), "Jump back in. Binta. Last practised today")
    }

    /// Every colour a widget names is in the catalog, in every theme: one that isn't draws clear, and says nothing.
    func testEveryThemesColoursAreInTheCatalog() {
        let roles: [ThemeRole] = [.practice, .practiceButton, .practiceCardWash, .practiceCircleWash, .metronome,
                                  .metronomeButton, .metronomeCardWash, .metronomeCircleWash,
                                  .toolkit, .toolkitCardWash, .toolkitCircleWash]
        for theme in MoonTheme.allCases {
            for role in roles {
                XCTAssertNotNil(UIColor(named: theme.colorSet(role)), "\(theme) \(role)")
            }
        }
    }
}
