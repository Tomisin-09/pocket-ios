import SwiftUI
import XCTest
@testable import Pocket

/// **A run editor's menu shows its value** (ADR 0414 D4), however little room its row offers it. In the Triads editor
/// the Key's menu shares its row with Major and Minor, and squeezed there it lost its letter and showed the arrows alone.
@MainActor
final class EditorMenuTests: XCTestCase {

    /// The text sizes at which a menu stands beside its label. At the accessibility ones it's under it.
    private let besideItsLabel = DynamicTypeSize.allCases.filter { !$0.isAccessibilitySize }

    private func width(_ view: some View, offered: CGFloat, at size: DynamicTypeSize) -> CGFloat {
        UIHostingController(rootView: view.environment(\.dynamicTypeSize, size))
            .sizeThatFits(in: CGSize(width: offered, height: 1000)).width
    }

    private func menu(_ value: String, isAnyLength: Bool = false) -> some View {
        EditorMenu(value: value, isAnyLength: isAnyLength) { Button("Another") {} }
    }

    func testAValueIsNeverSqueezed() {
        for value in ["C", "B\u{266D}", GuitarScale.minorPentatonic.displayName] {
            for size in besideItsLabel {
                let needed = width(menu(value), offered: 1000, at: size)
                XCTAssertEqual(width(menu(value), offered: 20, at: size), needed, accuracy: 0.5, "\(value), \(size)")
                XCTAssertGreaterThan(needed, width(menu(""), offered: 1000, at: size) + 5, "\(value) takes no room")
            }
        }
    }

    /// Since it keeps its width, everything a menu can say has to fit beside its label: in a form on the narrowest
    /// iPhone, at each of those sizes.
    func testEveryValueFitsBesideItsLabel() {
        let form: CGFloat = 320 - 4 * 16
        let rows: [(label: String, values: [String])] = [
            ("Scale", GuitarScale.allCases.map(\.displayName)),
            ("Arpeggio", ArpeggioQuality.allCases.map(\.displayName)),
            ("Layout", ScaleLayout.allCases.map(\.displayName)),
            // Under both of the names some go by (ADR 0427 D2).
            ("Sequence", [GuitarScale.major, .minorPentatonic].flatMap { scale in
                SequencePattern.allCases.map { $0.name(over: scale.intervals) }
            }),
            ("Rhythm", FretboardSubdivisions.options.map(\.label)),
            ("Climb in", (0..<3).map { TriadRun.inversionName($0) })
        ]
        for row in rows {
            for value in row.values {
                for size in besideItsLabel {
                    let line = LabeledMenuRow(label: row.label) { menu(value) }
                    XCTAssertLessThanOrEqual(width(line, offered: form, at: size), form + 0.5,
                                             "\(row.label): \(value), \(size)")
                }
            }
        }
        for repeats in RunRepeats.allCases {
            for size in besideItsLabel {
                let row = RepeatsRow(repeats: .constant(repeats), line: nil)
                XCTAssertLessThanOrEqual(width(row, offered: form, at: size), form + 0.5, "\(repeats.label), \(size)")
            }
        }
    }

    /// Under its label, a long value wraps rather than running off the form.
    func testALongValueWrapsAtTheLargestSizes() {
        let name = GuitarScale.minorPentatonic.displayName
        XCTAssertLessThanOrEqual(width(menu(name), offered: 280, at: .accessibility5), 280.5)
    }

    /// A progression's name is the player's own, and can be any length.
    func testAPlayersOwnNameKeepsToTheRoomThereIs() {
        let name = "The changes from the bridge, twice, then the long way home"
        XCTAssertLessThanOrEqual(width(menu(name, isAnyLength: true), offered: 160, at: .large), 160.5)
    }
}
