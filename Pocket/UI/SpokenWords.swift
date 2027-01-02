import SwiftUI

/// What VoiceOver says for words with a sign in them (ADR 0440 D8). It names the sign: *80 → 87 BPM* was *80 right arrow 87 BPM*, and
/// *~6 min* *tilde 6 min*.
enum SpokenWords {
    static func said(_ words: String) -> String {
        words.replacingOccurrences(of: "→", with: "to")
            .replacingOccurrences(of: "≈ ", with: "about ")
            .replacingOccurrences(of: "~(?=[0-9])", with: "about ", options: .regularExpression)
            .replacingOccurrences(of: "(?<![0-9])1 min\\b", with: "1 minute", options: .regularExpression)
            .replacingOccurrences(of: "([0-9]) min\\b", with: "$1 minutes", options: .regularExpression)
    }
}

extension Text {
    /// These words on the screen, and the same said without their signs.
    static func saying(_ words: String) -> Text {
        Text(words).accessibilityLabel(SpokenWords.said(words))
    }
}
