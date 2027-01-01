import SwiftUI
import XCTest
@testable import Pocket

/// **The song player fits a phone held upright**, and an iPad's window, at every text size (ADR 0438). Its rows had
/// outgrown the screen as they had on its side. At the accessibility sizes they were up to twice as wide as a phone, and
/// lost both ends. On an iPhone SE, at the standard size, the first song's guide pushed Back off the top.
///
/// Asked at every iPhone's size, of everything the screen can be doing. `SongPlayerRailTests` asks it of a phone on its side.
@MainActor
final class SongPlayerUprightTests: SongPlayerTestCase {

    private struct Place {
        let name: String
        let size: CGSize

        init(_ name: String, _ width: CGFloat, _ height: CGFloat) {
            self.name = name
            size = CGSize(width: width, height: height)
        }

        /// The layout of a window this size: the player, and the bars above and below it.
        var layout: SongPlayerLayout {
            SongPlayerLayout(window: WindowLayout(width: size.width, height: size.height + 44), size: size)
        }
        var isZoomed: Bool { name.hasSuffix("zoomed") }
    }

    /// What each leaves the player: the screen less the status bar and the home indicator.
    private static let phones = [
        Place("iPhone 17 Pro Max", 440, 860), Place("iPhone 17", 402, 778), Place("iPhone 16e", 390, 763),
        Place("iPhone 15", 393, 759), Place("iPhone 13 mini", 375, 728), Place("iPhone SE", 375, 647),
        Place("iPhone 17, zoomed", 320, 618), Place("iPhone SE, zoomed", 320, 548)
    ]
    /// An iPad's: a narrow window, half of an 11-inch on its side, and a mini and an 11-inch upright. Then the two
    /// columns: at their narrowest, in an 11-inch on its side with the sidebar beside them and without, in a mini, and in
    /// a 13-inch.
    private static let windows = [
        Place("iPad, a narrow window", 375, 1056), Place("iPad, half of it", 592, 790), Place("iPad mini", 744, 1089),
        Place("iPad 11-inch", 834, 1150), Place("iPad, the narrowest columns", 900, 790),
        Place("iPad 11-inch on its side, with the sidebar", 924, 790), Place("iPad 11-inch on its side", 1194, 790),
        Place("iPad mini on its side", 1133, 700), Place("iPad 13-inch on its side", 1376, 988)
    ]
    /// Each layout as short as it goes, before it's a phone's on its side, and either side of the heights where the
    /// overview strip comes, more space between the rows, and the markers under the transport. Last, the top half of a
    /// 13-inch upright.
    private static let shortHeights: [CGFloat] = [595, 599, 600, 619, 620, 634, 635, 659, 660, 669, 670]
    private static let shortWindows = shortHeights.flatMap { height in
        [CGFloat(375), 834, 1000].map { Place("iPad, a window \(Int($0)) by \(Int(height))", $0, height) }
    } + [Place("iPad 13-inch, half of it upright", 1032, 644)]
    private static let uprightPads = windows.filter { ["iPad mini", "iPad 11-inch"].contains($0.name) }
    /// One of each width there is: what's cut doesn't go by the height.
    private static let widths = phones.filter {
        ["iPhone 17 Pro Max", "iPhone 16e", "iPhone SE", "iPhone 17, zoomed"].contains($0.name)
    }

    // MARK: - On the screen

    /// Whatever it's doing and however large the text, it's as wide and as tall as the screen, so Back and Play are on it.
    func testNothingIsPushedOffAPhone() throws {
        try assertOnTheScreen(Self.phones, at: [.large, .xxLarge, .xxxLarge, .accessibility5])
    }

    func testNothingIsPushedOffAnIPadsWindow() throws {
        try assertOnTheScreen(Self.windows, at: [.large, .xxxLarge, .accessibility5])
    }

    func testNothingIsPushedOffAShortWindow() throws {
        try assertOnTheScreen(Self.shortWindows, at: [.large, .xLarge, .accessibility5],
                              doing: [.nothing, .aLoop, .movingALoopsEnds, .correctingTheOne, .loopIt])
    }

    private func assertOnTheScreen(_ places: [Place], at texts: [DynamicTypeSize], doing all: [Doing] = Doing.allCases,
                                   line: UInt = #line) throws {
        for doing in all {
            let model = try player(doing)
            for place in places {
                XCTAssertNotEqual(place.layout, .rail, "SongPlayerRailTests has those: an \(place.name)", line: line)
                for text in texts {
                    let player = page(model, on: place).environment(\.dynamicTypeSize, text)
                    let taken = UIHostingController(rootView: player).sizeThatFits(in: place.size)
                    let asked = "\(doing) on an \(place.name) at \(text)"
                    XCTAssertGreaterThan(taken.height, 300, "it measured too little to tell, \(asked)", line: line)
                    // A pixel over is its rounding up.
                    XCTAssertLessThanOrEqual(taken.width, place.size.width + 0.5, asked, line: line)
                    XCTAssertLessThanOrEqual(taken.height, place.size.height + 0.5, asked, line: line)
                }
            }
        }
    }

    // MARK: - Words

    /// Every word above the loops is whole, and but for the sentences on one line.
    @available(iOS 18.0, *)
    func testItsWordsAreWhole() throws {
        for doing in Doing.allCases where !doing.hasGuide {
            let model = try player(doing)
            for place in Self.widths {
                for text in [DynamicTypeSize.large, .xxLarge, .accessibility5] {
                    let page = try words(of: model, on: place, text: text)
                    let asked = "\(doing) on an \(place.name) at \(text)"
                    XCTAssertGreaterThan(page.texts, 8, "it drew too little to tell, \(asked)")
                    XCTAssertEqual(page.cut, 0, asked)
                    if doing.hasASentence || doing == .aSpan { continue }   // a long song's times can take two
                    XCTAssertEqual(page.drawn.filter { $0.lines > 1 }.count, 0, "two lines, \(asked)")
                }
            }
        }
    }

    /// While you move a loop's ends, a name with more to say than there's room for is what's cut. Its times never are:
    /// they're what you're setting, and *0:06…* was all an iPhone 17 said of a loop called *Verse riff*.
    @available(iOS 18.0, *)
    func testALongNameLeavesTheTimesOfALoopWhole() throws {
        let model = try player(.movingALoopsEnds)
        model.song.loops[0].name = "The last chorus, from the turnaround to the very end of the song"
        let times = "0:06 – 0:12"
        for place in Self.widths {
            for text in [DynamicTypeSize.large, .accessibility5] {
                let page = try words(of: model, on: place, text: text)
                let asked = "on an \(place.name) at \(text)"
                let cut = Set(page.drawn.filter(\.isCut).map(\.width))
                let its = page.drawn.filter { $0.letters == times.count }
                XCTAssertEqual(cut.count, 2, "only its name is cut, in the bar and over Play, \(asked)")
                XCTAssertTrue(its.contains { !$0.isCut }, "its times, \(asked)")
            }
        }
    }

    /// *Set 85% as command* shrinks where its line is too short for it. It shrank for want of height as well, to three
    /// quarters of its size on every iPhone, while the bar it's on was never offered all of its own.
    @available(iOS 18.0, *)
    func testTheCommandButtonIsNotSquashed() throws {
        let model = try player(.aLoop), letters = "Set 85% as command".count
        for place in Self.phones + Self.windows {
            let withRoomToSpare = Place(place.name, place.size.width, 2000)
            let its = try width(ofTheText: letters, by: model, on: place, text: .large)
            let full = try width(ofTheText: letters, by: model, on: withRoomToSpare, text: .large)
            XCTAssertEqual(its, full, accuracy: 0.5, place.name)
        }
    }

    // MARK: - The waveform, and the guide

    /// At the standard size every iPhone keeps the 140 pt of waveform it had, whatever it's doing but for the first
    /// song's guide, and has the loops' name and the first of them under it.
    func testTheWaveformKeepsItsHeightAtTheStandardSize() throws {
        let mayGive = SongPlayerLayout.phoneWaveformHeight - SongPlayerLayout.waveformMinimum
        for doing in Doing.allCases where !doing.hasGuide {
            let model = try player(doing)
            for phone in Self.phones where !phone.isZoomed {
                let stack = SongPlayerStack(model: model, layout: phone.layout, size: phone.size)
                let least = height(of: rows(stack, text: .large), width: phone.size.width, text: .large)
                XCTAssertGreaterThan(least, 400, "it measured too little to tell")
                let under = 1 + (model.isSettingDownbeat ? 0 : SongPlayerLayout.loopsMinimumHeight)
                XCTAssertLessThanOrEqual(least + mayGive + under, phone.size.height, "\(doing) on an \(phone.name)")
            }
        }
    }

    /// Where the guide shows its three steps they fit without scrolling, and so does the one it shows on an iPhone SE.
    func testTheGuideFitsUnderTheTransport() throws {
        for doing in [Doing.loopIt, .slowItWithTheClick, .keepIt, .offered, .firstLoopKept, .whereToEditIt] {
            let model = try player(doing)
            for place in Self.phones.filter({ !$0.isZoomed }) + Self.uprightPads {
                for text in DynamicTypeSize.allCases where text >= .large {
                    let stack = SongPlayerStack(model: model, layout: place.layout, size: place.size)
                    let room = stack.room(for: text)
                    let three = room.hasThreeSteps(withAHint: model.walkthroughHint != nil)
                    guard three || (text == .large && doing != .slowItWithTheClick) else { continue }
                    let above = height(of: rows(stack, text: text), width: place.size.width, text: text)
                    let card = WalkthroughCard(model: model, oneStep: !three, largestText: room.largestTextForTheGuide)
                        .padding(.horizontal, SongPlayerLayout.cockpitPadding).padding(.top, 12)
                    XCTAssertLessThanOrEqual(height(of: card, width: place.size.width, text: text),
                                             place.size.height - above - 1,
                                             "\(doing) on an \(place.name) at \(text)")
                }
            }
        }
    }

    /// An upright iPad's guide grows as far as the rows over it do. A phone's stops at *xxxLarge*: larger, there'd be a line
    /// of it to read at a time.
    @available(iOS 18.0, *)
    func testTheGuidesTextGrowsWhereTheRowsDo() throws {
        let model = try player(.offered)
        let letters = "Your first loop, in three steps".count - 1       // Futura draws *fi* as one
        for place in Self.uprightPads + Self.widths {
            let larger = try width(ofTheText: letters, by: model, on: place, text: .xxxLarge)
            let largest = try width(ofTheText: letters, by: model, on: place, text: .accessibility5)
            if Self.uprightPads.contains(where: { $0.name == place.name }) {
                XCTAssertGreaterThan(largest, 1.5 * larger, place.name)
            } else {
                XCTAssertEqual(largest, larger, accuracy: 0.5, place.name)
            }
        }
    }

    /// At the standard size an SE is the one iPhone that shows the guide a step at a time, until a hint is on it too.
    func testWhoSeesTheGuidesThreeSteps() {
        func oneStep(_ text: DynamicTypeSize, hint: Bool) -> [String] {
            Self.phones.filter { !CockpitRoom(width: $0.size.width - 32, height: $0.size.height, text: text)
                .hasThreeSteps(withAHint: hint) }.map(\.name)
        }
        let small = ["iPhone SE", "iPhone 17, zoomed", "iPhone SE, zoomed"]
        XCTAssertEqual(oneStep(.large, hint: false), small)
        XCTAssertEqual(oneStep(.large, hint: true), ["iPhone 13 mini"] + small)
        XCTAssertEqual(oneStep(.accessibility5, hint: false), ["iPhone 16e", "iPhone 15", "iPhone 13 mini"] + small)
    }

    // MARK: - How large the text gets

    /// The rows stop at *xxxLarge* on a phone, and at *xLarge* with its display zoomed. A full-screen iPad has room for the
    /// largest there is, but for an 11-inch or a mini on its side.
    func testTheTextStopsWhereTheRowsNoLongerFitAcross() {
        func largest(_ place: Place) -> DynamicTypeSize {
            let across = place.layout == .columns ? SongPlayerLayout.cockpitWidth(playerWidth: place.size.width)
                                                  : place.size.width - 2 * SongPlayerLayout.cockpitPadding
            return CockpitRoom(width: across, height: place.size.height, text: .accessibility5).largestText
        }
        for phone in Self.phones { XCTAssertEqual(largest(phone), phone.isZoomed ? .xLarge : .xxxLarge, phone.name) }
        XCTAssertEqual(Self.windows.filter { largest($0) == .accessibility5 }.map(\.name),
                       ["iPad mini", "iPad 11-inch", "iPad 13-inch on its side"])
    }

    // MARK: - A player

    /// As the song player puts it on the screen. The overview strip is on, whatever this simulator was last left with.
    private func page(_ model: WaveformPracticeModel, on place: Place) -> some View {
        Group {
            if place.layout == .columns {
                PracticeColumns(model: model, playerSize: place.size,
                                waveform: place.layout.waveform(playerSize: place.size))
            } else {
                SongPlayerStack(model: model, layout: place.layout, size: place.size)
            }
        }
        .defaultAppStorage(Self.settings)
    }

    /// Everything above the loops, as the stack has it.
    private func rows(_ stack: SongPlayerStack, text: DynamicTypeSize) -> some View {
        stack.rows(in: stack.room(for: text))
            .padding(.horizontal, SongPlayerLayout.cockpitPadding).padding(.top, 4).padding(.bottom, 12)
            .defaultAppStorage(Self.settings)
    }

    @available(iOS 18.0, *)
    private func words(of model: WaveformPracticeModel, on place: Place,
                       text: DynamicTypeSize) throws -> ReadsEachText.Page {
        let stack = SongPlayerStack(model: model, layout: place.layout, size: place.size)
        let screen = try DrawnScreen(rows(stack, text: text), size: place.size, text: text)
        defer { screen.close() }
        return screen.read()
    }

    /// How wide the text with this many letters is drawn on the whole player, with its lines end to end.
    @available(iOS 18.0, *)
    private func width(ofTheText letters: Int, by model: WaveformPracticeModel, on place: Place,
                       text: DynamicTypeSize) throws -> CGFloat {
        let screen = try DrawnScreen(page(model, on: place), size: place.size, text: text)
        defer { screen.close() }
        let its = screen.read().drawn.filter { $0.letters == letters }
        return try XCTUnwrap(its.map { $0.width * CGFloat($0.lines) }.max(),
                             "no text of \(letters) letters on an \(place.name) at \(text)")
    }

    private static let settings = UserDefaults(suiteName: "SongPlayerUprightTests") ?? .standard
}
