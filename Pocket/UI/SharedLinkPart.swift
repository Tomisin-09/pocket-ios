import LinkPresentation
import UIKit

extension SharePresenter {
    /// Show the share sheet for a link (ADR 0392), titled with what's being sent.
    static func present(_ message: PracticeLinkMessage) {
        present(items: [SharedLinkPart(.words, of: message), SharedLinkPart(.address, of: message)])
    }
}

/// Half of a link on its way out: its words, or its address. Two items because the sheet asks each one's type before
/// it knows which app was picked, and a type can't change afterwards.
///
/// Who gets what is `item(_:of:for:)`. Messages and Mail take both. AirDrop, Copy and Reading List take the address
/// alone: words dropped on another iPhone open as a note, and pasted into a browser open nothing. **Every other app
/// takes one piece of text with the address in it**, since an app that keeps one item of two may keep the words.
final class SharedLinkPart: NSObject, UIActivityItemSource {
    enum Part { case words, address }

    private let part: Part
    private let message: PracticeLinkMessage

    init(_ part: Part, of message: PracticeLinkMessage) {
        self.part = part
        self.message = message
    }

    static func item(_ part: Part, of message: PracticeLinkMessage, for app: UIActivity.ActivityType?) -> Any? {
        switch app {
        case UIActivity.ActivityType.message?, UIActivity.ActivityType.mail?:
            return part == .words ? message.words : message.url
        case UIActivity.ActivityType.airDrop?, UIActivity.ActivityType.copyToPasteboard?,
             UIActivity.ActivityType.addToReadingList?:
            return part == .words ? nil : message.url
        default:
            return part == .words ? message.text : nil
        }
    }

    func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any {
        part == .words ? message.words : message.url
    }

    func activityViewController(_ activityViewController: UIActivityViewController,
                                itemForActivityType activityType: UIActivity.ActivityType?) -> Any? {
        Self.item(part, of: message, for: activityType)
    }

    func activityViewController(_ activityViewController: UIActivityViewController,
                                subjectForActivityType activityType: UIActivity.ActivityType?) -> String {
        message.title
    }

    /// The sheet's own header: the title, and the site's name. Without it the sheet asks the site for a preview.
    /// Only the address says so: when both halves do, the sheet reads *2 Links* in place of the title.
    func activityViewControllerLinkMetadata(_ activityViewController: UIActivityViewController) -> LPLinkMetadata? {
        guard part == .address else { return nil }
        let metadata = LPLinkMetadata()
        metadata.title = message.title
        metadata.originalURL = URL(string: PracticeLink.site)
        metadata.url = metadata.originalURL
        metadata.iconProvider = UIImage(named: "IconTile").map { NSItemProvider(object: $0) }
        return metadata
    }
}
