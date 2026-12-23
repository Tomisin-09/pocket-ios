import XCTest
@testable import Pocket

/// `SupportServerSender`'s half of ADR 0350 — the request it builds and the verdict it reads back. The
/// server's half is `infrastructure/support/test_handler.py`.
///
/// Driven through a stubbed `URLProtocol`, so **no test here touches the network**. The live address
/// emails a real support inbox, and a suite that posted to it would fill that inbox on every CI run.
///
/// The case worth understanding is `testAnHTTPFailureIsRejectedNotNetwork`. The server answers a refusal
/// with a 4xx *response*, not a transport error, so a sender that only caught thrown errors would call
/// every refusal a success. The two are told apart because the sheet offers a different next step for
/// each.
final class SupportServerSenderTests: XCTestCase {

    private let endpoint = URL(string: "https://support.example/v1/support")!

    private var request: SupportRequest {
        SupportRequest(
            message: "The loop keeps jumping back a bar.",
            replyAddress: "player@example.com",
            diagnostics: SupportDiagnostics(appVersion: "1.2 (4)",
                                            systemVersion: "18.5",
                                            deviceModel: "iPhone17,1")
        )
    }

    private func sender() -> SupportServerSender {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return SupportServerSender(endpoint: endpoint, session: URLSession(configuration: configuration))
    }

    override func tearDown() {
        StubURLProtocol.reset()
        super.tearDown()
    }

    // MARK: - The request that goes out

    func testSendsJSONByPOST() async throws {
        StubURLProtocol.respond(status: 204, body: Data())

        try await sender().send(request)

        let sent = try XCTUnwrap(StubURLProtocol.lastRequest)
        XCTAssertEqual(sent.httpMethod, "POST")
        XCTAssertEqual(sent.url, endpoint)
        XCTAssertEqual(sent.value(forHTTPHeaderField: "Content-Type"), "application/json")
    }

    func testTheBodyIsThePayload() async throws {
        StubURLProtocol.respond(status: 204, body: Data())

        try await sender().send(request)

        let body = try XCTUnwrap(StubURLProtocol.lastBody)
        let decoded = try XCTUnwrap(try JSONSerialization.jsonObject(with: body) as? [String: String])
        XCTAssertEqual(decoded, request.payload)
    }

    // MARK: - The verdict that comes back

    func testAnEmptyTwoOhFourIsASuccess() async throws {
        StubURLProtocol.respond(status: 204, body: Data())
        try await sender().send(request)
    }

    func testAnHTTPFailureIsRejectedNotNetwork() async {
        StubURLProtocol.respond(status: 422,
                                body: Data(#"{"errors":[{"message":"Email is invalid"}]}"#.utf8))

        await XCTAssertThrowsSupportError(try await sender().send(request),
                                          .rejected(detail: "Email is invalid"))
    }

    func testARejectionWithNoReasonStillRejects() async {
        // The status code decides the outcome; the detail only sharpens the wording. The first is what
        // the server answers when the email can't be sent, the second what API Gateway answers over the
        // rate limit: its `message` is for a developer, and must not reach the player.
        for (status, body) in [(502, ""), (429, #"{"message":"Too Many Requests"}"#)] {
            StubURLProtocol.respond(status: status, body: Data(body.utf8))

            await XCTAssertThrowsSupportError(try await sender().send(request), .rejected(detail: nil))
        }
    }

    func testATransportFailureIsNetwork() async {
        StubURLProtocol.fail(with: URLError(.notConnectedToInternet))

        await XCTAssertThrowsSupportError(try await sender().send(request), .network)
    }

    // MARK: - What the player is told

    func testNetworkFailureInvitesARetryAndPromisesTheMessageIsKept() {
        let message = SupportSendError.network.playerFacingMessage
        XCTAssertTrue(message.contains("try again"))
        XCTAssertTrue(message.contains("still here"))
    }

    func testRejectionPointsAtTheAddress() {
        // A refusal may not be fixable by retrying, so this ending has to carry the fallback address —
        // which is why `FAQEntry.supportAddress` may not be deleted.
        let message = SupportSendError.rejected(detail: nil).playerFacingMessage
        XCTAssertTrue(message.contains(FAQEntry.supportAddress))
    }

    func testRejectionRepeatsTheReasonWhenThereIsOne() {
        // A bad address is something the player *can* fix. Swallowing the reason and saying only "that
        // didn't send" would hide the fix.
        let reason = "that email address doesn't look right"
        XCTAssertTrue(SupportSendError.rejected(detail: reason).playerFacingMessage.contains(reason))
    }

    func testTheLiveErrorBodyIsDecoded() {
        // The exact 422 body the live server returned for an invalid address, pinned verbatim so a
        // change in its shape fails here rather than silently blanking the reason.
        let body = Data(#"{"errors": [{"field": "replyAddress", "#.utf8)
            + Data(#""message": "that email address doesn't look right"}]}"#.utf8)
        XCTAssertEqual(SupportServerSender.firstErrorMessage(in: body),
                       "that email address doesn't look right")
    }

    func testAnUnreadableErrorBodyYieldsNoReason() {
        XCTAssertNil(SupportServerSender.firstErrorMessage(in: Data("<html>nope</html>".utf8)))
    }

    // MARK: - The live endpoint

    func testTheDefaultEndpointIsOurOwnServerOverHTTPS() {
        // Written out rather than read back: every copy of the app that ships carries this address, so a
        // change to it strands them. Terraform's `domain` is the other half
        // (`infrastructure/support/variables.tf`).
        XCTAssertEqual(SupportServerSender.defaultEndpoint.absoluteString,
                       "https://api.redmoonpracticestudio.co.uk/v1/support")
    }

    /// `XCTAssertThrowsError` has no async form that reads well, and the failure this checks is a typed
    /// enum with an associated value — so the comparison is explicit rather than a cast.
    private func XCTAssertThrowsSupportError(
        _ expression: @autoclosure () async throws -> Void,
        _ expected: SupportSendError,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async {
        do {
            try await expression()
            XCTFail("Expected \(expected), but the send succeeded", file: file, line: line)
        } catch let error as SupportSendError {
            XCTAssertEqual(error, expected, file: file, line: line)
        } catch {
            XCTFail("Expected \(expected), got \(error)", file: file, line: line)
        }
    }
}

/// Answers every request with whatever the test last set, and records what it was asked to send.
///
/// `URLProtocol` registration is process-wide, so the state is static and `tearDown` resets it. The
/// lock is not ceremony: `URLSession` calls this on its own queue while the test awaits on another.
private final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    /// All of the stub's mutable state in one box, so the `nonisolated(unsafe)` escape hatch is taken
    /// exactly once and its justification — every access goes through `lock` — is stated in one place
    /// rather than three.
    private struct State {
        var status = 200
        var body = Data()
        var failure: (any Error)?
        var recorded: URLRequest?
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var state = State()

    private static func withState<T>(_ body: (inout State) -> T) -> T {
        lock.withLock { body(&state) }
    }

    static func respond(status: Int, body: Data) {
        withState {
            $0.status = status
            $0.body = body
            $0.failure = nil
        }
    }

    static func fail(with error: any Error) {
        withState { $0.failure = error }
    }

    static func reset() {
        withState { $0 = State() }
    }

    static var lastRequest: URLRequest? {
        withState { $0.recorded }
    }

    /// `URLProtocol` strips `httpBody` from the request it hands over, keeping it only as a stream —
    /// reading the stream is the only way to see what was actually posted.
    static var lastBody: Data? {
        guard let stream = withState({ $0.recorded })?.httpBodyStream else {
            return withState { $0.recorded }?.httpBody
        }
        stream.open()
        defer { stream.close() }
        var data = Data()
        let size = 1024
        var buffer = [UInt8](repeating: 0, count: size)
        while stream.hasBytesAvailable {
            let read = stream.read(&buffer, maxLength: size)
            guard read > 0 else { break }
            data.append(contentsOf: buffer[0..<read])
        }
        return data
    }

    override static func canInit(with request: URLRequest) -> Bool { true }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let snapshot = Self.withState { state -> State in
            state.recorded = request
            return state
        }

        if let failure = snapshot.failure {
            client?.urlProtocol(self, didFailWithError: failure)
            return
        }

        guard let url = request.url,
              let response = HTTPURLResponse(url: url, statusCode: snapshot.status,
                                             httpVersion: "HTTP/1.1", headerFields: nil) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: snapshot.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
