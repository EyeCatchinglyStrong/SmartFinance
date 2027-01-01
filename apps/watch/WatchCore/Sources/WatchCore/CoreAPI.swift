import Foundation

/// The one server the watch talks to (INV-4): over HTTPS, or on this very machine.
public struct ServerAddress: Sendable {
    let url: URL

    public init?(_ text: String) {
        guard let url = URL(string: text), let host = url.host(), !host.isEmpty else { return nil }
        let isLocal = url.scheme == "http" && ["localhost", "127.0.0.1"].contains(host)
        guard url.scheme == "https" || isLocal else { return nil }
        self.url = url
    }
}

/// Sends one request: `URLSession` in the app, a made-up server in tests.
public protocol HTTPTransport: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

/// Why there is no answer, in terms of what the watch can say or do about it.
public enum ServerError: Error, Equatable {
    case offline
    case signedOut
    /// Cloud sync is off on the phone, or nothing has arrived from it yet.
    case noData
    case codeWrong(triesLeft: Int)
    case codeExpired
    case wait(seconds: Int?)
    case unavailable
}

/// The calls of `services/core/api/openapi.yaml` that the watch makes.
struct CoreAPI: Sendable {
    let address: ServerAddress
    let transport: any HTTPTransport

    struct Challenge: Decodable {
        let nonce: String
    }
    struct Registration: Decodable {
        let tokens: TokenPair
    }
    struct TokenPair: Decodable {
        let accessToken: String
        let expiresIn: Int
        let refreshToken: String
    }
    struct SignIn: Decodable {
        struct User: Decodable {
            let maskedPhone: String
        }
        let user: User
        let tokens: TokenPair
    }

    func challenge() async throws -> Challenge {
        try await call("POST", "/v1/devices/challenge")
    }

    func register(publicKey: String, nonce: String, signature: String, appVersion: String) async throws -> TokenPair {
        let registration: Registration = try await call(
            "POST", "/v1/devices/register",
            body: [
                "public_key": publicKey, "nonce": nonce, "signature": signature,
                "platform": "watchos", "app_version": appVersion,
            ])
        return registration.tokens
    }

    func renew(_ refreshToken: String) async throws -> TokenPair {
        try await call("POST", "/v1/auth/token/refresh", body: ["refresh_token": refreshToken])
    }

    func captcha(token: String) async throws -> CaptchaChallenge {
        try await call("GET", "/v1/auth/captcha", token: token)
    }

    func sendCode(to phone: PhoneNumber, captcha: String, token: String) async throws -> CodeSent {
        try await call(
            "POST", "/v1/auth/otp/send", token: token,
            body: ["phone": phone.international, "channel": "sms", "captcha": captcha])
    }

    func checkCode(_ code: String, phone: PhoneNumber, token: String) async throws -> SignIn {
        try await call("POST", "/v1/auth/otp/verify", token: token, body: ["phone": phone.international, "code": code])
    }

    func signOut(token: String) async throws {
        _ = try await send("POST", "/v1/auth/logout", token: token)
    }

    func month(_ month: JalaliMonth, token: String) async throws -> Data {
        try await send("GET", "/v1/dashboard/summary?month=\(month.yearMonth)", token: token)
    }

    private func call<Answer: Decodable>(
        _ method: String, _ path: String, token: String? = nil, body: [String: String]? = nil
    ) async throws -> Answer {
        try decode(await send(method, path, token: token, body: body))
    }

    private func send(
        _ method: String, _ path: String, token: String? = nil, body: [String: String]? = nil
    ) async throws -> Data {
        var request = URLRequest(url: URL(string: path, relativeTo: address.url)!)
        request.httpMethod = method
        request.setValue("fa", forHTTPHeaderField: "Accept-Language")
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(body)
        }
        let (data, response): (Data, HTTPURLResponse)
        do {
            (data, response) = try await transport.send(request)
        } catch is URLError {
            throw ServerError.offline
        }
        switch response.statusCode {
        case 200..<300: return data
        case 401: throw ServerError.signedOut
        case 403, 404: throw ServerError.noData
        case 410: throw ServerError.codeExpired
        case 422:
            struct Problem: Decodable {
                let remainingAttempts: Int
            }
            guard let problem: Problem = try? decode(data) else { throw ServerError.unavailable }
            throw ServerError.codeWrong(triesLeft: problem.remainingAttempts)
        case 429: throw ServerError.wait(seconds: response.value(forHTTPHeaderField: "Retry-After").flatMap(Int.init))
        default: throw ServerError.unavailable
        }
    }
}

func decode<Answer: Decodable>(_ data: Data) throws -> Answer {
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    do { return try decoder.decode(Answer.self, from: data) } catch { throw BadAnswer() }
}
