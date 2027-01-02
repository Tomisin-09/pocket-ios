import Foundation

/// **Where a long word may be broken** (ADR 0440 D7). At the largest text sizes one word can be wider than the screen. iOS writes
/// a hyphen into such a word in its own font and in no other: Futura's is broken wherever the line ends, *My progression / s*. So
/// where not even a whole line would hold it, `WholeWords` has iOS's own places written in, as soft hyphens. They're drawn only
/// where a line ends at one.
enum WordBreaks {
    static let softHyphen = "\u{AD}"
    /// A shorter word fits a small iPhone at every size, and would only ever be broken for nothing.
    static let shortest = 9

    static func written(into text: String) -> String {
        // The app's words are English, and so are the rules.
        let english = Locale(identifier: "en_GB") as CFLocale
        guard CFStringIsHyphenationAvailableForLocale(english) else { return text }
        let whole = text as NSString
        var places: [Int] = []
        whole.enumerateSubstrings(in: NSRange(location: 0, length: whole.length), options: .byWords) { _, word, _, _ in
            guard word.length >= shortest else { return }
            let letters = CFRange(location: word.location, length: word.length)
            var end = word.upperBound
            while true {
                let place = CFStringGetHyphenationLocationBeforeIndex(whole, end, letters, 0, english, nil)
                guard place > word.location, place < end else { break }
                places.append(place)
                end = place
            }
        }
        let written = NSMutableString(string: whole)
        for place in places.sorted(by: >) { written.insert(softHyphen, at: place) }
        return written as String
    }
}
