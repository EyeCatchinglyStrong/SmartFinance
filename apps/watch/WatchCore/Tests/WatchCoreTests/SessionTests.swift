import Foundation
import Testing

@testable import WatchCore

struct SessionTests {
    private let server = FakeServer()
    private let vault = MemoryVault()
    private let clock = Clock()
    private let phone = PhoneNumber("09123456789")!
    private let dey = JalaliMonth(year: 1405, month: 10)

    private func session() -> Session {
        Session(
            address: ServerAddress("https://api.example.ir")!, transport: server, vault: vault, appVersion: "1.0.0",
            now: { [clock] in clock.now })
    }

    private func signedIn() async throws -> Session {
        let session = session()
        _ = try await session.requestCode(for: phone)
        try await session.signIn(phone, code: "47138")
        return session
    }

    @Test func registersAsAWatchOnlyWhenACodeIsNeeded() async throws {
        let session = session()
        #expect(await session.maskedPhone == nil)
        #expect(await server.calls.isEmpty)

        let sent = try await session.requestCode(for: phone)
        #expect(sent.expiresIn == 120)
        #expect(sent.resendAfter == 60)
        let register = try #require(await server.calls.first { $0.path == "/v1/devices/register" })
        #expect(register.json["platform"] as? String == "watchos")
        #expect(register.json["app_version"] as? String == "1.0.0")
        #expect(await session.maskedPhone == nil)

        _ = try await session.requestCode(for: phone)
        #expect(await server.count("/v1/devices/register") == 1)
    }

    @Test func staysSignedInAfterTheAppIsClosed() async throws {
        _ = try await signedIn()
        let later = session()
        #expect(await later.maskedPhone == "0912***6789")
        _ = try await later.month(dey)
        #expect(await server.count("/v1/devices/register") == 1)
    }

    @Test func keepsTheGuestSessionAfterAWrongCode() async throws {
        let session = session()
        _ = try await session.requestCode(for: phone)
        await #expect(throws: ServerError.codeWrong(triesLeft: 2)) { try await session.signIn(phone, code: "00000") }
        #expect(await session.maskedPhone == nil)
        try await session.signIn(phone, code: "47138")
        #expect(await session.maskedPhone == "0912***6789")
    }

    @Test func asksForAMonthOnlyAfterSigningIn() async throws {
        let session = session()
        await #expect(throws: ServerError.signedOut) { try await session.month(dey) }
        _ = try await session.requestCode(for: phone)  // a guest now
        await #expect(throws: ServerError.signedOut) { try await session.month(dey) }
        #expect(await server.count("/v1/dashboard/summary") == 0)
    }

    @Test func renewsATokenThatIsAboutToExpire() async throws {
        let session = try await signedIn()
        clock.advance(900 - 20)
        _ = try await session.month(dey)
        #expect(await server.count("/v1/auth/token/refresh") == 1)
        #expect(await server.count("/v1/dashboard/summary") == 1)
    }

    @Test func renewsOnceWhenTheServerRefusesAToken() async throws {
        let session = try await signedIn()
        await server.endAccessTokens()
        _ = try await session.month(dey)
        #expect(await server.count("/v1/auth/token/refresh") == 1)
        #expect(await server.count("/v1/dashboard/summary") == 2)
    }

    @Test func endsTheSessionWhenTheNewTokenIsRefusedToo() async throws {
        let session = try await signedIn()
        await server.answer("/v1/dashboard/summary", 401)
        await #expect(throws: ServerError.signedOut) { try await session.month(dey) }
        #expect(await server.count("/v1/dashboard/summary") == 2)
        #expect(await session.maskedPhone == nil)
        #expect(vault.read() == nil)
    }

    /// The server ends the session when a renewal token is used twice, so this is the test
    /// that matters most here.
    @Test func renewsOnlyOnceForManyRequestsAtTheSameTime() async throws {
        let session = try await signedIn()
        clock.advance(3_600)
        await server.endAccessTokens()
        try await withThrowingTaskGroup(of: Data.self) { group in
            for _ in 0..<20 { group.addTask { try await session.month(dey) } }
            for try await _ in group {}
        }
        #expect(await server.count("/v1/auth/token/refresh") == 1)
        #expect(await session.maskedPhone == "0912***6789")
    }

    @Test func storesNewTokensBeforeItUsesThem() async throws {
        let session = try await signedIn()
        clock.advance(3_600)
        let before = vault.read()
        await server.answer("/v1/dashboard/summary", 500)  // the app could be closed right here
        await #expect(throws: ServerError.unavailable) { try await session.month(dey) }
        let used = try #require(await server.calls.last?.token)
        let stored = try #require(vault.read().flatMap { String(data: $0, encoding: .utf8) })
        #expect(vault.read() != before)
        #expect(stored.contains(used))
    }

    @Test func endsTheSessionWhenItCannotBeRenewed() async throws {
        let session = try await signedIn()
        clock.advance(3_600)
        await server.answer("/v1/auth/token/refresh", 401)
        await #expect(throws: ServerError.signedOut) { try await session.month(dey) }
        #expect(await session.maskedPhone == nil)
        #expect(vault.read() == nil)
    }

    @Test func keepsTheSessionWhenThereIsNoConnection() async throws {
        let session = try await signedIn()
        clock.advance(3_600)
        await server.set { $0.isOffline = true }
        await #expect(throws: ServerError.offline) { try await session.month(dey) }
        #expect(await session.maskedPhone == "0912***6789")
        await server.set { $0.isOffline = false }
        _ = try await session.month(dey)
    }

    @Test func forgetsTheTokensEvenWithoutAConnection() async throws {
        let session = try await signedIn()
        await server.set { $0.isOffline = true }
        await session.signOut()
        #expect(vault.read() == nil)
        #expect(await session.maskedPhone == nil)
        await #expect(throws: ServerError.signedOut) { try await session.month(dey) }
    }

    @Test func tellsTheServerWhenSomeoneSignsOut() async throws {
        let session = try await signedIn()
        await session.signOut()
        #expect(await server.count("/v1/auth/logout") == 1)
        _ = try await session.requestCode(for: phone)
        #expect(await Set(server.publicKeys).count == 2)  // the server takes a key only once
    }

    @Test func registersAgainWhenTheGuestSessionIsGone() async throws {
        let session = session()
        _ = try await session.requestCode(for: phone)
        clock.advance(40 * 86_400)
        await server.answer("/v1/auth/token/refresh", 401)
        _ = try await session.requestCode(for: phone)
        #expect(await server.count("/v1/devices/register") == 2)
    }

    @Test func ignoresAVaultItCannotRead() async {
        vault.write(Data("old format".utf8))
        #expect(await session().maskedPhone == nil)
    }

    /// Otherwise an answer that arrives late would sign them in again.
    @Test func staysSignedOutWhenARenewalIsUnderWay() async throws {
        let session = try await signedIn()
        clock.advance(3_600)
        await server.answer("/v1/auth/logout", 503)  // the server does not help
        await server.set { $0.holdsAnswers = true }
        let month = Task { try await session.month(dey) }
        await server.waitForHeldAnswer()
        let signOut = Task { await session.signOut() }
        await wait { await session.maskedPhone == nil }
        await server.set { $0.holdsAnswers = false }
        await signOut.value
        await #expect(throws: ServerError.signedOut) { try await month.value }
        #expect(await session.maskedPhone == nil)
        #expect(vault.read() == nil)
    }

    /// The server has already replaced the old token when the answer arrives.
    @Test func keepsTheNewTokensWhenNobodyWaitsForThemAnyMore() async throws {
        let session = try await signedIn()
        clock.advance(3_600)
        await server.set { $0.holdsAnswers = true }
        let month = Task { try await session.month(dey) }
        await server.waitForHeldAnswer()
        month.cancel()
        await server.set { $0.holdsAnswers = false }
        _ = try? await month.value
        _ = try await session.month(dey)
        #expect(await server.count("/v1/auth/token/refresh") == 1)
    }
}
