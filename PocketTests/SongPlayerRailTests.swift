import SwiftData
import SwiftUI
import XCTest
@testable import Pocket

/// **The song player fits a phone on its side** (ADR 0437), which is short. Its rows had outgrown it one at a time: an
/// iPhone 17 leaves 382 pt, and with a loop playing they took 454. Too tall, they were centred, so Back went off the
/// top and Play off the bottom.
///
/// Asked at every iPhone's size, and in an iPad's smallest window, of everything the screen can be doing, from the
/// standard text to the largest. `SongPlayerTurnedUITests` turns a real phone.
@MainActor
final class SongPlayerRailTests: SongTabTestCase {

    private struct Place {
        let name: String
        let size: CGSize

        init(_ name: String, _ width: CGFloat, _ height: CGFloat) {
            self.name = name
            size = CGSize(width: width, height: height)
        }

        var isZoomed: Bool { name.hasSuffix("zoomed") }
    }

    /// What each leaves the player: the screen less the camera's end, as much at the other, and the home indicator.
    private static let phones = [
        Place("iPhone 17 Pro Max", 832, 420), Place("iPhone 17", 750, 382), Place("iPhone SE", 667, 375),
        Place("iPhone 15", 734, 372), Place("iPhone 16e", 750, 369), Place("iPhone 13 mini", 712, 354),
        Place("iPhone SE, zoomed", 568, 320), Place("iPhone 17, zoomed", 597, 303)
    ]
    /// An iPad's short window has the same player. Its smallest is 375 by 486, narrower than any phone on its side.
    private static let places = phones + [Place("iPad, its smallest window", 375, 460)]
    private static let texts: [DynamicTypeSize] = [.large, .xLarge, .xxxLarge, .accessibility5]

    private enum Doing: CaseIterable {
        case nothing, noOneSet, noTempo, firstTap, aSpan, movingALoopsEnds, aLoop, aLoopAtItsCommand
        case placingTheOne, correctingTheOne
        case offered, loopIt, slowItWithTheClick, keepIt, firstLoopKept, whereToEditIt

        /// The first song's guide is beside the waveform.
        var hasGuide: Bool {
            switch self {
            case .offered, .loopIt, .slowItWithTheClick, .keepIt, .firstLoopKept, .whereToEditIt: true
            default: false
            }
        }
        /// It has a sentence on it, which can take a second line: the guide's, or the one for placing the 1.
        var hasASentence: Bool { hasGuide || self == .placingTheOne || self == .correctingTheOne }
    }

    // MARK: - Height

    /// The least the player can be with every row whole: the waveform at its shortest, and nothing else cut.
    func testEveryRowFitsEverywhere() throws {
        for doing in Doing.allCases where !doing.hasGuide {
            let model = try player(doing)
            for place in Self.places {
                for text in Self.texts {
                    let needs = height(of: rail(model, on: place), width: place.size.width, text: text)
                    XCTAssertGreaterThan(needs, 200, "it measured too little to tell")
                    XCTAssertLessThanOrEqual(needs, place.size.height, "\(doing) on an \(place.name) at \(text)")
                }
            }
        }
    }

    /// What's left is the waveform's. With a loop playing, when there's a row more, 80 pt is 40 for its marker and loop
    /// bands and 40 for the bars, more than the minimap gives them. A row added to the player shows up here first.
    func testTheWaveformKeepsARealHeight() throws {
        let model = try player(.aLoop)
        for phone in Self.phones where !phone.isZoomed {
            let others = height(of: rail(model, on: phone), width: phone.size.width, text: .large)
                - SongPlayerLayout.railWaveformMinimum
            XCTAssertGreaterThanOrEqual(phone.size.height - others, 80, "on an \(phone.name)")
        }
    }

    /// The guide scrolls when it's taller than the waveform beside it, and takes the player no taller: that had put
    /// Back, Play, Marker and Loop all off the screen.
    func testNothingIsPushedOffTheScreen() throws {
        for doing in Doing.allCases {
            let model = try player(doing)
            for place in Self.places {
                for text in Self.texts {
                    let player = rail(model, on: place).environment(\.dynamicTypeSize, text)
                    let taken = UIHostingController(rootView: player).sizeThatFits(in: place.size)
                    let asked = "\(doing) on an \(place.name) at \(text)"
                    XCTAssertLessThanOrEqual(taken.height, place.size.height + 0.5, asked)    // it rounds up to a pixel
                    XCTAssertLessThanOrEqual(taken.width, place.size.width + 0.5, asked)
                }
            }
        }
    }

    // MARK: - Words

    /// Every word is whole, and but for the sentences on one line: *Follow* beside *Set the 1* too, which lost its end
    /// though there was room for it, and a loop's name and times while its ends are moved.
    @available(iOS 18.0, *)
    func testItsWordsAreWhole() throws {
        for doing in Doing.allCases {
            let model = try player(doing, song: "Binta")
            // In so narrow a window the loop's name can push its times out, as it can on a phone upright.
            for place in doing == .movingALoopsEnds ? Self.phones : Self.places {
                for text in doing.hasGuide ? [DynamicTypeSize.large] : [.large, .xxxLarge] {
                    let screen = try DrawnScreen(rail(model, on: place), size: place.size, text: text)
                    let page = screen.read()
                    // Where the guide's ring breathes, on Loop and on the click, they're drawn with its next frame.
                    let limit = Date().addingTimeInterval(2)
                    while page.texts == 0, Date() < limit { RunLoop.main.run(until: Date().addingTimeInterval(0.02)) }
                    screen.close()
                    let asked = "\(doing) on an \(place.name) at \(text)"
                    XCTAssertGreaterThan(page.texts, 8, "it drew too little to tell, \(asked)")
                    XCTAssertEqual(page.cut, 0, asked)
                    if doing.hasASentence { continue }
                    XCTAssertEqual(page.drawn.filter { $0.lines > 1 }.count, 0, "two lines, \(asked)")
                }
            }
        }
    }

    /// With more to say than there's room for, it's the song's name that's cut, and the artist's, and never what you
    /// press or the times of what you're setting.
    @available(iOS 18.0, *)
    func testOnlyTheSongsNameIsCut() throws {
        for doing in [Doing.nothing, .noOneSet, .firstTap, .aSpan] {
            let model = try player(doing, song: "Everything I Play When Nobody Is Listening, Live in the Front Room")
            model.song.artist = "Jack Trader and the Whole of the Travelling Band, with Everybody Who Was There"
            for phone in Self.phones {
                for text in [DynamicTypeSize.large, .xxxLarge] {
                    let screen = try DrawnScreen(rail(model, on: phone), size: phone.size, text: text)
                    let cut = screen.read().cut
                    screen.close()
                    let names = RailRoom(size: phone.size, text: text).hasArtist ? 2 : 1
                    XCTAssertEqual(cut, names, "\(doing) on an \(phone.name) at \(text)")
                }
            }
        }
    }

    /// *Loop controls* goes to its ⓘ before the song's name loses anything, which it would here.
    @available(iOS 18.0, *)
    func testTheWordsGoBeforeTheSongsName() throws {
        let phone = try XCTUnwrap(Self.phones.first { $0.name == "iPhone SE" })
        let screen = try DrawnScreen(rail(try player(.nothing), on: phone), size: phone.size, text: .xxxLarge)
        let page = screen.read()
        screen.close()
        XCTAssertGreaterThan(page.texts, 8, "it drew too little to tell")
        XCTAssertEqual(page.cut, 0)
    }

    // MARK: - What there's room for

    func testWhoHasTheMinimap() {
        func have(_ text: DynamicTypeSize) -> [String] {
            Self.phones.filter { RailRoom(size: $0.size, text: text).hasMinimap }.map(\.name)
        }
        XCTAssertEqual(have(.large), ["iPhone 17 Pro Max", "iPhone 17", "iPhone SE", "iPhone 15", "iPhone 16e"])
        XCTAssertEqual(have(.xLarge), ["iPhone 17 Pro Max"])
    }

    /// A phone on its side has no height for another row, and an iPad's window always does.
    func testWhoHasItsStatusInTheHeader() {
        for place in Self.places {
            let room = RailRoom(size: place.size, text: .large)
            XCTAssertEqual(room.statusIsInHeader, !place.name.hasPrefix("iPad"), "on an \(place.name)")
        }
    }

    /// Beside the guide, an iPhone 17's waveform is as wide as it is upright: 370 pt.
    func testTheGuideLeavesTheWaveformItsUprightWidth() {
        let guide = RailRoom(size: CGSize(width: 750, height: 382), text: .large).guideWidth
        let padding = 2 * SongPlayerLayout.cockpitPadding
        XCTAssertEqual(750 - padding - 12 - guide, 402 - padding, accuracy: 10)
        XCTAssertEqual(RailRoom(size: CGSize(width: 1194, height: 480), text: .large).guideWidth, 340,
                       "and in a wide, short window it stays a card")
    }

    // MARK: - A player

    /// The minimap is on, whatever this simulator was last left with.
    private func rail(_ model: WaveformPracticeModel, on place: Place) -> some View {
        SongPlayerRail(model: model, size: place.size)
            .defaultAppStorage(UserDefaults(suiteName: "SongPlayerRailTests") ?? .standard)
    }

    /// The demo song with its tempo, its 1, two loops and two markers, raised by two semitones so its chip is there.
    private func player(_ doing: Doing, song title: String = "Slow Bend") throws -> WaveformPracticeModel {
        let song = Song.sample()
        song.title = title
        song.downbeatSeconds = 0.4
        song.pitchShift = 2
        let model = try model(song)
        switch doing {
        case .nothing: break
        case .noOneSet: song.downbeatSeconds = nil
        case .noTempo: song.bpm = nil
        case .firstTap: model.abSpan = .armed(0.2)
        case .aSpan:
            song.duration = 3000        // 10:00 – 20:00, near enough as wide as *Save as loop* beside it
            model.abSpan = .set(start: 0.2, end: 0.4)
        case .movingALoopsEnds:
            model.abSpan = .set(start: 0.2, end: 0.4)
            model.abEditingLoop = song.loops[0]
        case .aLoop, .aLoopAtItsCommand:
            song.loops[0].commandTempo = 0.75
            model.activeLoopID = song.loops[0].uid
            model.speed = doing == .aLoop ? 0.85 : 0.75
        case .placingTheOne:
            song.downbeatSeconds = nil
            model.downbeatDraft = 0.2
        case .correctingTheOne:
            song.extraDownbeatSeconds = [12, 20]
            model.downbeatDraft = 0.2
        default: guide(doing, on: model)
        }
        return model
    }

    /// The first song's guide, as far as `doing`, with the loop or the span it has got the player to by then.
    private func guide(_ doing: Doing, on model: WaveformPracticeModel) {
        if [.firstLoopKept, .whereToEditIt].contains(doing) { model.activeLoopID = model.song.loops[0].uid }
        if [.slowItWithTheClick, .keepIt].contains(doing) { model.abSpan = .set(start: 0.2, end: 0.4) }
        if doing == .slowItWithTheClick {
            model.starterHints = StarterTrackHints()
            model.starterHints?.loopStarted(click: .off)
        }
        var guide = SongWalkthrough(entry: doing == .offered ? .offered : .started, ceremonyAlreadyShown: false)
        if doing != .offered, doing != .loopIt { guide.record(.spanClosed) }
        if [.keepIt, .firstLoopKept, .whereToEditIt].contains(doing) { guide.record(.speedChanged(to: 0.5)) }
        if [.firstLoopKept, .whereToEditIt].contains(doing) { guide.record(.loopSaved) }
        if doing == .whereToEditIt {
            guide.dismissCeremony()
            model.starterHints = StarterTrackHints(onStarterTrack: false)
            model.starterHints?.loopKept(id: model.song.loops[0].uid, start: 8.7, end: 14.1)
        }
        model.walkthrough = guide
    }
}
