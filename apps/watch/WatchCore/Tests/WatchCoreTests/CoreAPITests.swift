import CryptoKit
import Foundation
import Testing

@testable import WatchCore

struct CoreAPITests {
    private let server = FakeServer()
    private var api: CoreAPI { CoreAPI(address: ServerAddress("https://api.example.ir")!, transport: server) }

    @Test func asksForAMonthTheWayTheContractSays() async throws {
        await server.answer("/v1/dashboard/summary", 200, "{}")
        _ = try await api.month(JalaliMonth(year: 1405, month: 3), token: "secret")
        let call = try #require(await server.calls.first)
        #expect(call.method == "GET")
        #expect(call.path == "/v1/dashboard/summary")
        #expect(call.query == "month=140503")
        #expect(call.headers["Authorization"] == "Bearer secret")
        #expect(call.headers["Accept-Language"] == "fa")
    }

    @Test(arguments: [
        (401, "{}", [:], ServerError.signedOut),
        (403, "{}", [:], .noData),
        (404, "{}", [:], .noData),
        (410, "{}", [:], .codeExpired),
        (422, #"{"remaining_attempts":2}"#, [:], .codeWrong(triesLeft: 2)),
        (422, "{}", [:], .unavailable),
        (429, "{}", ["Retry-After": "120"], .wait(seconds: 120)),
        (429, "{}", [:], .wait(seconds: nil)),
        (429, "{}", ["Retry-After": "soon"], .wait(seconds: nil)),
        (500, "<html>", [:], .unavailable),
        (302, "", [:], .unavailable),
    ] as [(Int, String, [String: String], ServerError)])
    func turnsAnswersIntoErrors(_ status: Int, _ body: String, _ headers: [String: String], _ error: ServerError) async {
        await server.answer("/v1/dashboard/summary", status, body, headers: headers)
        await #expect(throws: error) { try await api.month(JalaliMonth(year: 1405, month: 10), token: "t") }
    }

    @Test func tellsNoConnectionFromAServerThatFails() async {
        await server.set { $0.isOffline = true }
        await #expect(throws: ServerError.offline) { try await api.challenge() }
    }

    @Test func refusesAnAnswerThatIsNotInTheContract() async {
        await server.answer("/v1/devices/challenge", 200, #"{"nonsense":1}"#)
        await #expect(throws: BadAnswer.self) { try await api.challenge() }
    }

    @Test func sendsTokensNumbersAndCodesInTheBodyOnly() async throws {
        await server.answer("/v1/auth/otp/verify", 200, #"{"user":{"masked_phone":"0912***6789"},"tokens":{"access_token":"a","expires_in":9,"refresh_token":"r"}}"#)
        _ = try await api.checkCode("47138", phone: PhoneNumber("09123456789")!, token: "guest")
        let call = try #require(await server.calls.first)
        #expect(call.query == nil)
        #expect(call.json["phone"] as? String == "+989123456789")
        #expect(call.json["code"] as? String == "47138")
        #expect(call.headers["Content-Type"] == "application/json")
    }
}

struct ServerAddressTests {
    @Test(arguments: ["https://api.example.ir", "http://localhost:8080", "http://127.0.0.1:8080"])
    func allowsHTTPSAndTheLocalMachine(_ text: String) { #expect(ServerAddress(text) != nil) }

    @Test(arguments: ["http://api.example.ir", "http://localhost.example.ir", "ftp://localhost", "api.example.ir", "", "https://"])
    func refusesEverythingElse(_ text: String) { #expect(ServerAddress(text) == nil) }
}

struct PhoneNumberTests {
    @Test func isSentInTheInternationalForm() { #expect(PhoneNumber("09123456789")?.international == "+989123456789") }

    @Test(arguments: ["", "0912345678", "091234567890", "08123456789", "+989123456789", "0912345678a"])
    func mustBeAnIranianMobileNumber(_ text: String) { #expect(PhoneNumber(text) == nil) }
}

struct CaptchaTests {
    private func challenge(_ number: Int, upTo maximum: Int) -> CaptchaChallenge {
        let hash = SHA256.hash(data: Data("pepper\(number)".utf8)).map { String(format: "%02x", $0) }.joined()
        return CaptchaChallenge(algorithm: "SHA-256", challenge: hash, maxnumber: maximum, salt: "pepper", signature: "sig")
    }

    @Test(arguments: [0, 1, 99, 100, 1_000])
    func findsTheNumber(_ number: Int) async throws {
        let solution = try await challenge(number, upTo: 1_000).solved()
        let decoded = try #require(Data(base64Encoded: solution))
        let json = try #require(JSONSerialization.jsonObject(with: decoded) as? [String: Any])
        #expect(json["number"] as? Int == number)
        #expect(json["algorithm"] as? String == "SHA-256")
        #expect(json["salt"] as? String == "pepper")
        #expect(json["signature"] as? String == "sig")
        #expect(json["challenge"] as? String == challenge(number, upTo: 0).challenge)
    }

    @Test(arguments: [49, -1, .max]) func givesUpWhenThereIsNoSolution(_ maximum: Int) async {
        await #expect(throws: BadAnswer.self) { try await challenge(50, upTo: maximum).solved() }
    }

    @Test func refusesAChallengeThatIsNotAHash() async {
        for text in ["", "abc", "xy"] {
            let captcha = CaptchaChallenge(algorithm: "SHA-256", challenge: text, maxnumber: 5, salt: "", signature: "")
            await #expect(throws: BadAnswer.self) { try await captcha.solved() }
        }
    }

    @Test func stopsWhenNobodyWaitsAnyMore() async {
        let task = Task { try await challenge(-1, upTo: 1_000_000).solved() }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}
