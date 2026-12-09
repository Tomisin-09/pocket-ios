import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers

/// The Practice log as a spreadsheet on its way out through the share sheet (ADR 0351 D8).
///
/// Carries the runs and the names, not the file: `ShareLink` rebuilds its item on every pass of the
/// body, so the CSV is written in the transfer representation, once a destination is picked. The
/// split `ExportedTabFile` makes.
///
/// A **file**, where the month's recap goes as an image (`SharePresenter.present(image:title:)`): a
/// spreadsheet is a document, to save to Files, mail or open in Numbers, and those take it as one.
struct PracticeLogSpreadsheetFile: Transferable, Sendable {
    let records: [SessionRecord]
    let names: PracticeBreakdown.Names
    /// *Red Moon practice log · 9 Dec 2026.csv*.
    let fileName: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .commaSeparatedText) { SentTransferredFile(try $0.written()) }
    }

    /// Write the CSV into the outbox (ADR 0236) and return where it is.
    func written() throws -> URL {
        try ExportStaging.write(PracticeLogSpreadsheet.data(records, names: names), as: fileName)
    }
}

/// **The Practice log's ⋯ menu** (ADR 0351 D8), holding *Export spreadsheet…*. A menu for one item
/// because 0126's grammar puts a screen's actions behind `ellipsis.circle`, and the export is an action
/// on the whole log, not on a period, so it belongs in neither section.
///
/// Shown only when there is a log to export: the fresh-install screen has no runs, and an export of a
/// header row would be a file that says nothing.
struct PracticeLogActionsMenu: View {
    let file: PracticeLogSpreadsheetFile

    var body: some View {
        Menu {
            ShareLink(item: file, preview: SharePreview(file.fileName)) {
                Label("Export spreadsheet…", systemImage: "tablecells")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .accessibilityLabel("Practice log actions")
        .accessibilityIdentifier(UITestHooks.practiceLogActions)
    }
}
