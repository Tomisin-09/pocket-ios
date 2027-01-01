#if DEBUG
import Foundation
import SwiftData
import UIKit
import UniformTypeIdentifiers

/// The References library with something in each of its two sections, for the manual's `references/library` and
/// `references/source`: three sources nobody has filed yet, two links and a PDF, over four that are (ADR 0264 D4).
///
/// `-seedHistory` already files three on *Alternate Picking*. This files a fourth on a song, puts one of the three on a
/// routine as well, so a drill's, a song's and a routine's colour are all there, and keeps three for later. It has a launch
/// argument of its own because the Toolkit's row counts what's waiting to be filed, and `toolkit/hub` shows that row.
///
/// The hosts are nobody's, and so is the PDF, for the reason `seedReferences` gives.
extension PracticeHistorySeed {
    static let referenceLibraryLaunchArgument = "-seedReferenceLibrary"

    @MainActor
    static func seedReferenceLibraryIfAsked(into context: ModelContext) {
        guard CommandLine.arguments.contains(referenceLibraryLaunchArgument) else { return }
        let filed = (try? context.fetch(FetchDescriptor<ReferenceLink>())) ?? []
        guard !filed.isEmpty, filed.allSatisfy(\.isFiled) else { return }

        // The three on the drill, some days apart, so the rows don't all say Today.
        for (link, daysAgo) in zip(filed.sorted { $0.order < $1.order }, [5, 9, 12]) { date(link, daysAgo: daysAgo) }
        let routines = (try? context.fetch(FetchDescriptor<Routine>())) ?? []
        if let routine = routines.first(where: { $0.name == "Evening technique" }),
           let tab = filed.first(where: { $0.title == "Tab for the whole run" }) {
            date(ReferenceLinkStore.add(title: tab.title, url: tab.urlString, to: routine, in: context), daysAgo: 6)
        }
        let songs = (try? context.fetch(FetchDescriptor<Song>())) ?? []
        if let song = songs.first(where: { $0.title == "Binta" }) {
            date(ReferenceLinkStore.add(title: "Chords for the verse", url: "https://example.com/songs/verse-chords",
                                        note: "The second one is a barre, not the open shape.", to: song, in: context),
                 daysAgo: 4)
        }

        let later = KeepForLater()
        date(ReferenceLinkStore.add(title: "Legato, slowly", url: "https://lessons.example.com/legato",
                                    note: "Two notes a string first, then three. Keep the picking hand still.",
                                    to: later, in: context), daysAgo: 1)
        date(ReferenceLinkStore.add(title: "Ways round a twelve-bar", url: "https://blues.example.org/turnarounds",
                                    to: later, in: context), daysAgo: 3)
        date(try? ReferenceLinkStore.addAttachment(onePagePDF(), contentType: .pdf, title: "Chord shapes, one page",
                                                   to: later, in: context), daysAgo: 8)
        context.saveOrLog()
    }

    private static func date(_ link: ReferenceLink?, daysAgo: Int) {
        guard let link, let day = calendarDay(daysAgo: daysAgo) else { return }
        link.dateAdded = day
    }

    private static func onePagePDF() -> Data {
        UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 595, height: 842)).pdfData { page in
            page.beginPage()
            NSString(string: "Chord shapes").draw(at: CGPoint(x: 60, y: 60),
                                                  withAttributes: [.font: UIFont.systemFont(ofSize: 28)])
        }
    }
}
#endif
