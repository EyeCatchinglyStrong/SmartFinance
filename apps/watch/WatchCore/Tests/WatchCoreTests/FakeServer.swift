import CryptoKit
import Foundation

@testable import WatchCore

/// Behaves like core-api as far as the watch can tell: single-use nonces, guest and user
/// tokens that expire, renewal tokens that end the session when they are used twice.
actor FakeServer: HTTPTransport {
    struct Call: Sendable {
        let method: String
        let path: String
        let query: String?
        let headers: [String: String]
        let body: Data
        var token: String? { headers["Authorization"].map { String($0.dropFirst("Bearer ".count)) } }
        var json: [String: any Sendable] {
            ((try? JSONSerialization.jsonObject(with: body)) as? [String: any Sendable]) ?? [:]
        }
    }

    private(set) var calls: [Call] = []
    private(set) var publicKeys: [Data] = []
    private var nonces: Set<String> = []
    /// Access token -> is it a user's?
    private var access: [String: Bool] = [:]
    private var renewals: [String: Bool] = [:]
    private var usedRenewals: Set<String> = []
    private var minted = 0

    var code = "47138"
    var isOffline = false
    var summary = Data(#"{"month":140510,"currency":"IRR","income_minor":"515000000","expense_minor":"10","categories":[{"category_id":"food","expense_minor":"10","count":1}]}"#.utf8)
    /// Answers given instead of the normal ones, by path.
    var answers: [String: (status: Int, headers: [String: String], body: Data)] = [:]

    /// Requests arrive, and their answers wait until this is off again.
    var holdsAnswers = false
    private var held = 0

    func set(_ change: @Sendable (isolated FakeServer) -> Void) { change(self) }
    func waitForHeldAnswer() async { await wait { self.held > 0 } }
    func answer(_ path: String, _ status: Int, _ body: String = "{}", headers: [String: String] = [:]) {
        answers[path] = (status, headers, Data(body.utf8))
    }
    func endAccessTokens() { access = [:] }
    func count(_ path: String) -> Int { calls.filter { $0.path == path }.count }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        await Task.yield()
        if isOffline { throw URLError(.notConnectedToInternet) }
        let url = request.url!
        let call = Call(
            method: request.httpMethod!, path: url.path(), query: url.query(),
            headers: request.allHTTPHeaderFields ?? [:], body: request.httpBody ?? Data())
        calls.append(call)
        let (status, headers, body) = answers[call.path] ?? normalAnswer(to: call)
        held += 1
        while holdsAnswers { await Task.yield() }
        held -= 1
        return (body, HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: headers)!)
    }

    private func normalAnswer(to call: Call) -> (Int, [String: String], Data) {
        func json(_ status: Int, _ object: [String: Any]) -> (Int, [String: String], Data) {
            (status, ["Content-Type": "application/json"], try! JSONSerialization.data(withJSONObject: object))
        }
        func tokens(user: Bool) -> [String: Any] {
            minted += 1
            access["access-\(minted)"] = user
            renewals["renewal-\(minted)"] = user
            return [
                "access_token": "access-\(minted)", "token_type": "Bearer", "expires_in": 900,
                "refresh_token": "renewal-\(minted)",
            ]
        }
        let isUser = call.token.flatMap { access[$0] }
        switch (call.method, call.path) {
        case ("POST", "/v1/devices/challenge"):
            let nonce = "nonce-\(calls.count)-\(UUID().uuidString)"
            nonces.insert(nonce)
            return json(200, ["nonce": nonce, "expires_at": "2027-01-02T00:01:00Z"])
        case ("POST", "/v1/devices/register"):
            let body = call.json
            guard let nonce = body["nonce"] as? String, nonces.remove(nonce) != nil,
                let key = Data(base64url: body["public_key"] as? String ?? ""), !publicKeys.contains(key),
                let signature = Data(base64url: body["signature"] as? String ?? ""),
                key.prefix(12) == Data([0x30, 0x2A, 0x30, 0x05, 0x06, 0x03, 0x2B, 0x65, 0x70, 0x03, 0x21, 0x00]),
                let verifier = try? Curve25519.Signing.PublicKey(rawRepresentation: key.dropFirst(12)),
                verifier.isValidSignature(signature, for: Data(nonce.utf8))
            else { return json(401, [:]) }
            publicKeys.append(key)
            return json(201, ["device_id": UUID().uuidString, "tokens": tokens(user: false)])
        case ("POST", "/v1/auth/token/refresh"):
            let renewal = call.json["refresh_token"] as? String ?? ""
            if usedRenewals.contains(renewal) {  // used twice: the whole session ends
                renewals = [:]
                access = [:]
            }
            guard let user = renewals.removeValue(forKey: renewal) else { return json(401, [:]) }
            usedRenewals.insert(renewal)
            return json(200, tokens(user: user))
        case _ where isUser == nil:
            return json(401, [:])
        case ("GET", "/v1/auth/captcha"):
            let hash = SHA256.hash(data: Data("salt42".utf8)).map { String(format: "%02x", $0) }.joined()
            return json(200, ["algorithm": "SHA-256", "challenge": hash, "maxnumber": 100, "salt": "salt", "signature": "s"])
        case ("POST", "/v1/auth/otp/send"):
            guard let captcha = Data(base64Encoded: call.json["captcha"] as? String ?? ""),
                let solved = try? JSONSerialization.jsonObject(with: captcha) as? [String: Any],
                solved["number"] as? Int == 42
            else { return json(422, [:]) }
            return json(202, ["expires_in": 120, "resend_after": 60, "channel": "sms"])
        case ("POST", "/v1/auth/otp/verify"):
            guard call.json["code"] as? String == code else { return json(422, ["remaining_attempts": 2]) }
            return json(200, [
                "user": ["id": UUID().uuidString, "masked_phone": "0912***6789", "role": "user", "linked_devices": 2],
                "tokens": tokens(user: true), "is_new_user": false,
            ])
        case ("POST", "/v1/auth/logout"):
            access = [:]
            renewals = [:]
            return (204, [:], Data())
        case ("GET", _) where isUser == false:
            return json(403, [:])
        case ("GET", "/v1/dashboard/summary"):
            return (200, [:], summary)
        default:
            return json(404, [:])
        }
    }
}

/// Gives up after five seconds, so that a mistake fails a test and does not hang it.
func wait(isolation: isolated (any Actor)? = #isolation, until done: () async -> Bool) async {
    let end = ContinuousClock.now + .seconds(5)
    while await !done(), ContinuousClock.now < end { await Task.yield() }
}

/// Remembers the session in memory, and what was stored at which point.
final class MemoryVault: Vault, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: Data?
    init(_ stored: Data? = nil) { self.stored = stored }
    func read() -> Data? { lock.withLock { stored } }
    func write(_ data: Data?) { lock.withLock { stored = data } }
}

/// A clock that only moves when a test moves it.
final class Clock: @unchecked Sendable {
    private let lock = NSLock()
    private var moment: Date
    init(_ text: String = "2027-01-02T09:00:00Z") { moment = date(text) }
    var now: Date { lock.withLock { moment } }
    func advance(_ seconds: TimeInterval) { lock.withLock { moment += seconds } }
    func set(_ text: String) { lock.withLock { moment = date(text) } }
}

extension Data {
    init?(base64url text: String) {
        var text = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        text += String(repeating: "=", count: (4 - text.count % 4) % 4)
        self.init(base64Encoded: text)
    }
}
