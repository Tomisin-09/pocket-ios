import Foundation

/// **Export as spreadsheet** (ADR 0351 D8): every logged run as a row of a CSV file, for the player to
/// open in Numbers, Excel or Google Sheets and count however they like.
///
/// **Local, like the other exports (ADR 0236).** The file is written into the outbox and handed to the
/// share sheet; nothing leaves the phone unless the player sends it somewhere.
///
/// **What a run says, never what it means.** One row per run, oldest first, with the columns the log
/// already holds: when, how long, what kind, what it was, the song it counts under, and the tempo it
/// was played at. No totals, no best, no column that grades (ADR 0070). A spreadsheet can add those;
/// the export does not.
///
/// **Names as they are now**, as *What you played* gives them (`PracticeBreakdown.name(of:names:)`):
/// a renamed exercise reads by its new name on every row, and a deleted one by the name it was logged
/// under.
///
/// Pure, so the columns, the quoting and the guard below are pinned by `PracticeLogSpreadsheetTests`.
enum PracticeLogSpreadsheet {

    /// The first row. A loop's tempo is a percent of the original (ADR 0082) and an exercise's is a
    /// BPM, and a run never has both, so they are two columns: each holds a number a spreadsheet can
    /// sum or chart, where one *Tempo* column of "96 BPM" and "85%" would hold text.
    static let header = ["Date", "Start", "Minutes", "Kind", "Name", "Song", "Tempo (BPM)", "Rhythm", "Speed (%)"]

    /// The whole file: a byte-order mark, then the rows. Excel reads a CSV without the mark in the
    /// system's legacy encoding and garbles every `·` and accented name; Numbers and Google Sheets read
    /// it either way.
    static func data(_ records: [SessionRecord], names: PracticeBreakdown.Names,
                     calendar: Calendar = .current) -> Data {
        Data([0xEF, 0xBB, 0xBF]) + Data(text(records, names: names, calendar: calendar).utf8)
    }

    /// The rows as text, CRLF-separated as RFC 4180 has it, with a CRLF after the last.
    static func text(_ records: [SessionRecord], names: PracticeBreakdown.Names,
                     calendar: Calendar = .current) -> String {
        let rows = [header] + records.sorted { $0.startedAt < $1.startedAt }
            .map { row($0, names: names, calendar: calendar) }
        return rows.map { $0.map(cell).joined(separator: ",") + "\r\n" }.joined()
    }

    /// One run's row, in `header`'s order. Empty where the run has nothing to say: a metronome run has
    /// no song, a play-along no tempo.
    static func row(_ record: SessionRecord, names: PracticeBreakdown.Names, calendar: Calendar) -> [String] {
        let day = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: record.startedAt)
        return [
            String(format: "%04d-%02d-%02d", day.year ?? 0, day.month ?? 0, day.day ?? 0),
            String(format: "%02d:%02d", day.hour ?? 0, day.minute ?? 0),
            String(format: "%.1f", record.durationSeconds / 60),
            record.kind.label,
            PracticeBreakdown.name(of: record, names: names),
            song(record, names: names),
            record.tempoBPM.map(String.init) ?? "",
            record.tempoBPM == nil ? "" : (record.noteRate?.label ?? ""),
            record.tempoPercent.map(String.init) ?? ""
        ]
    }

    /// The song a run counts under in *By song* (`PracticeBreakdown.songSourceID(of:names:)`): a
    /// play-along's own, a loop's, and an exercise's when it is for exactly one song (ADR 0295 D3), so
    /// a filter on the column gathers everything that went into one song. A song gone from the library
    /// keeps the name a play-along was logged under; a loop's row never kept its song's name, so it has
    /// none to give.
    static func song(_ record: SessionRecord, names: PracticeBreakdown.Names) -> String {
        guard let sourceID = PracticeBreakdown.songSourceID(of: record, names: names) else { return "" }
        if let title = names.songs[sourceID] { return title.isEmpty ? "Untitled song" : title }
        switch record.kind {
        case .song, .exploring: return record.unitLabel ?? ""
        default: return ""
        }
    }

    /// One cell, written so any spreadsheet reads back exactly the text that went in.
    ///
    /// - **Quoted** when it holds a comma, a quote, a line break, or space at either end, with each
    ///   quote doubled (RFC 4180).
    /// - **Never a formula.** A cell that starts with `=`, `+`, `-` or `@` is run as a formula by
    ///   Excel, Numbers and Sheets alike, and a name can come from someone else, in a routine or a song
    ///   they sent (ADR 0188). Such a cell is led with an apostrophe, so it is read as text (OWASP's
    ///   answer to CSV injection). The apostrophe shows, which is the cost of a name that starts like
    ///   a formula. Only the text columns can start that way: the numbers never do.
    static func cell(_ value: String) -> String {
        var text = value
        if let first = text.unicodeScalars.first, formulaLeads.contains(first) {
            text = "'" + text
        }
        let needsQuotes = text.contains { $0 == "," || $0 == "\"" || $0.isNewline }
            || text.first?.isWhitespace == true || text.last?.isWhitespace == true
        guard needsQuotes else { return text }
        return "\"" + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    /// What a spreadsheet takes as the start of a formula, the tab and carriage return included, which
    /// some read past to a formula behind them.
    private static let formulaLeads = CharacterSet(charactersIn: "=+-@\t\r")

    /// *Red Moon practice log · 9 Dec 2026.csv*: whose log, and the day it was taken, so a second
    /// export doesn't arrive under the first one's name.
    static func fileName(now: Date, locale: Locale = .autoupdatingCurrent,
                         timeZone: TimeZone = .autoupdatingCurrent) -> String {
        let date = now.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted,
                                                  locale: locale, timeZone: timeZone))
        return ExportStaging.fileName(stem: "Red Moon practice log · \(date)", fileExtension: "csv")
    }
}
