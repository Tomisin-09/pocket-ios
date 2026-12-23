import Foundation

/// Why a support message didn't get through, in the two shapes the sheet has to tell apart.
///
/// The distinction is not pedantry: **`.network` is worth retrying and `.rejected` is not**, so the
/// sheet offers a different next step for each. Both carry a sentence written for a player rather than
/// a log line, because this error is displayed — there is nowhere else for it to go.
enum SupportSendError: Error, Equatable {
    /// The request never reached the server: no connection, a timeout, a DNS failure.
    case network
    /// The server answered and it didn't send: a malformed address, too many messages at once, or a
    /// fault of ours. `detail` is its reason, when it gave one.
    case rejected(detail: String?)

    /// What the sheet shows. Both endings point at the plain-text address, which is the fallback that
    /// works when every other part of this feature doesn't (ADR 0161 D5).
    ///
    /// The refusal **repeats the server's own reason when it gave one**. A bad address comes back as
    /// `"that email address doesn't look right"`, which the player can fix, so telling them only
    /// "trying again won't help" would be actively wrong. The reason is quoted rather than rewritten so
    /// that the server can say something new without an app update.
    var playerFacingMessage: String {
        switch self {
        case .network:
            return "That didn't send — check your connection and try again. Your message is still here."
        case let .rejected(detail):
            let reason = detail.map { " The reply came back: \($0)." } ?? ""
            return "That didn't send.\(reason) If it keeps failing you can email us directly at "
                + "\(FAQEntry.supportAddress) — your message is still here to copy."
        }
    }
}

/// Where a `SupportRequest` goes when the player taps Send (ADR 0161).
///
/// **This seam is why replacing Formspree touched no view.** ADR 0161 took a form service to get a closed
/// beta out, on the understanding that leaving it would be another conformance and another URL. ADR 0350
/// was that: `SupportServerSender` took its place before the app went on sale.
///
/// `Sendable` and free of the main actor: the send is awaited off the main thread from a `Task` the
/// sheet owns, and the only main-actor work is the state the sheet flips when it returns.
protocol SupportSending: Sendable {
    func send(_ request: SupportRequest) async throws
}

/// Posts a support message to Red Moon's own server, which emails it to the support inbox and keeps
/// nothing (ADR 0350). The other end is `infrastructure/support/handler.py`.
///
/// **The address ships inside the binary and holds no secret.** Someone who reads it out can send us
/// junk, and the server's rate limit is what caps that. It is not `POCKET_API_BASE_URL`, which belongs to
/// the parked Claude proxy and is empty in Release on purpose (`OracleEndpoint`).
///
/// What it answers:
///
/// - Sent: `204`, with no body.
/// - Refused: `422` with `{"errors": [{"field": "replyAddress", "message": "that email address …"}]}`.
/// - Too many at once, or the email couldn't be sent: `429` or `502`, with no reason to show.
struct SupportServerSender: SupportSending {
    /// Every copy of the app carries this, so it has to go on answering for as long as any copy is in
    /// use. A valid compile-time literal.
    static let defaultEndpoint = URL(string: "https://api.redmoonpracticestudio.co.uk/v1/support")!

    let endpoint: URL
    /// Injected so the tests can drive a stubbed protocol without reaching the network.
    let session: URLSession

    init(endpoint: URL = SupportServerSender.defaultEndpoint, session: URLSession = .shared) {
        self.endpoint = endpoint
        self.session = session
    }

    func send(_ request: SupportRequest) async throws {
        var urlRequest = URLRequest(url: endpoint)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try JSONEncoder().encode(request.payload)
        urlRequest.timeoutInterval = 30

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch {
            // Everything `URLSession` throws here is a transport failure — offline, timed out, DNS.
            // An HTTP refusal arrives as a response, not as a throw, and is handled below.
            throw SupportSendError.network
        }

        guard let http = response as? HTTPURLResponse else { throw SupportSendError.network }
        guard (200..<300).contains(http.statusCode) else {
            throw SupportSendError.rejected(detail: Self.firstErrorMessage(in: data))
        }
    }

    /// A refusal's body is `{"errors": [{"message": "…"}, …]}`. Best-effort by design: the status code
    /// has already decided the outcome, and this only sharpens what the player is told.
    static func firstErrorMessage(in data: Data) -> String? {
        try? JSONDecoder().decode(SupportRefusal.self, from: data).errors?
            .compactMap(\.message).first
    }
}

/// A refusal's body: `{"errors": [{"message": "…"}, …]}`. File-scoped rather than nested inside
/// `firstErrorMessage` only because the nesting depth trips SwiftLint.
private struct SupportRefusal: Decodable {
    struct Item: Decodable { let message: String? }
    let errors: [Item]?
}

/// Keeps every request it is given and fails on command, for tests and previews. Not compiled out
/// of the app target (it costs nothing and `@testable import` needs it visible), but never installed
/// outside a test or a `#Preview`.
final class RecordingSupportSender: SupportSending, @unchecked Sendable {
    /// Guards `requests` — `send` is called from a detached task, so the array is touched off the main
    /// actor and the `@unchecked` conformance has to be earned rather than assumed.
    private let lock = NSLock()
    private var stored: [SupportRequest] = []
    private let failure: SupportSendError?

    init(failing failure: SupportSendError? = nil) {
        self.failure = failure
    }

    var requests: [SupportRequest] {
        lock.withLock { stored }
    }

    func send(_ request: SupportRequest) async throws {
        lock.withLock { stored.append(request) }
        if let failure { throw failure }
    }
}
