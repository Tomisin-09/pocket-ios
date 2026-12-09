import Foundation

extension PracticeLog {

    /// "1 h 20 min": time at the scale of a month's goal or a day, where "80 min" would make the reader
    /// do the division (ADR 0351 D4, D6, D7).
    ///
    /// Built from the same rounded minutes as `MinutesFigure`, so a figure can never read more or less
    /// than the minutes the rest of the log prints for the same seconds. Under an hour it reads in
    /// minutes, and a round hour drops its "0 min", the rule the all-time line keeps.
    struct HoursFigure: Equatable, Sendable {
        /// "<1 min", "45 min", "1 h", "22 h 55 min".
        let text: String
        /// The same, in words for VoiceOver: "1 hour 20 minutes".
        let spoken: String

        init(seconds: Double) {
            let total = PracticeLog.minutes(seconds)
            guard total > 0 else {
                text = seconds > 0 ? "<1 min" : "0 min"
                spoken = seconds > 0 ? "less than a minute" : "0 minutes"
                return
            }
            let hours = total / 60
            let rest = total % 60
            let minutesText = "\(rest) min"
            let minutesSpoken = "\(rest) \(rest == 1 ? "minute" : "minutes")"
            guard hours > 0 else {
                text = minutesText
                spoken = minutesSpoken
                return
            }
            let hoursSpoken = "\(hours) \(hours == 1 ? "hour" : "hours")"
            text = rest == 0 ? "\(hours) h" : "\(hours) h \(minutesText)"
            spoken = rest == 0 ? hoursSpoken : "\(hoursSpoken) \(minutesSpoken)"
        }
    }
}
