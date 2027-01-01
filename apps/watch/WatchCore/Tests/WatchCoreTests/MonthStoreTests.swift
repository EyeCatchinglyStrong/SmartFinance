import Foundation
import Testing

@testable import WatchCore

struct MonthSummaryTests {
    private let dey = JalaliMonth(year: 1405, month: 10)

    private func answer(
        month: Int = 140510, currency: String = "IRR", spent: String = "30", income: String = "90",
        categories: String = #"{"category_id":"food.cafe","expense_minor":"10","count":2},{"category_id":"bills","expense_minor":"20","count":1}"#
    ) -> Data {
        Data(#"{"month":\#(month),"currency":"\#(currency)","income_minor":"\#(income)","expense_minor":"\#(spent)","categories":[\#(categories)]}"#.utf8)
    }

    @Test func readsTheAnswerOfTheServer() throws {
        let summary = try MonthSummary(answer: answer(), for: dey)
        #expect(summary.month == dey)
        #expect(summary.income == Rials(90))
        #expect(summary.spending.total == Rials(30))
        #expect(summary.spending.top.map(\.id) == ["bills", "food"])
    }

    @Test func readsAMonthWithoutSpending() throws {
        let summary = try MonthSummary(answer: answer(spent: "0", income: "0", categories: ""), for: dey)
        #expect(summary.spending.top.isEmpty)
    }

    @Test func refusesWhatItWouldHaveToShowWrongly() {
        let wrong = [
            answer(month: 140509), answer(currency: "USD"), answer(spent: "31"), answer(income: "9.5"),
            answer(spent: "9223372036854775808"), Data("{}".utf8), Data("<html>".utf8), Data(),
        ]
        for data in wrong {
            #expect(throws: BadAnswer.self, "\(String(decoding: data, as: UTF8.self))") { try MonthSummary(answer: data, for: dey) }
        }
    }
}

@MainActor struct MonthStoreTests {
    private let server = FakeServer()
    private let tokens = MemoryVault()
    private let file = MemoryVault()
    private let clock = Clock()

    private func session() -> Session {
        Session(
            address: ServerAddress("https://api.example.ir")!, transport: server, vault: tokens, appVersion: "1.0.0",
            now: { [clock] in clock.now })
    }
    private func open(_ session: Session) -> MonthStore { MonthStore(session: session, vault: file, now: { [clock] in clock.now }) }

    private func signedIn() async throws -> MonthStore {
        let session = session()
        let phone = try #require(PhoneNumber("09123456789"))
        _ = try await session.requestCode(for: phone)
        try await session.signIn(phone, code: "47138")
        let store = open(session)
        await store.refresh()
        return store
    }

    private func answer(_ spent: Int, month: Int = 140510) -> String {
        #"{"month":\#(month),"currency":"IRR","income_minor":"0","expense_minor":"\#(spent)","categories":[{"category_id":"food","expense_minor":"\#(spent)","count":1}]}"#
    }
    private func spent(_ store: MonthStore) -> Rials? {
        if case .month(let summary, _, _) = store.screen { summary.spending.total } else { nil }
    }
    private func isOld(_ store: MonthStore) -> Bool? {
        if case .month(_, _, let isOld) = store.screen { isOld } else { nil }
    }
    private var requests: Int { get async { await server.count("/v1/dashboard/summary") } }

    @Test func asksForTheMonthInTehran() async throws {
        clock.set("2027-01-20T20:30:00Z")  // 1 Bahman in Tehran, still 30 Dey in London
        await server.answer("/v1/dashboard/summary", 200, answer(7, month: 140511))
        let store = try await signedIn()
        #expect(await server.calls.last?.query == "month=140511")
        #expect(spent(store) == Rials(7))
        #expect(isOld(store) == false)
        #expect(store.maskedPhone == "0912***6789")
    }

    @Test func showsTheStoredMonthBeforeItAsks() async throws {
        _ = try await signedIn()
        clock.advance(10 * 60)
        let calls = await server.calls.count
        let later = open(session())
        #expect(spent(later) == Rials(10))
        #expect(isOld(later) == false)
        #expect(await server.calls.count == calls)
    }

    @Test func asksAgainAfterAQuarterOfAnHourOrOnRequest() async throws {
        let store = try await signedIn()
        clock.advance(15 * 60 - 1)
        await store.refresh()
        #expect(await requests == 1)
        await store.refresh(force: true)
        #expect(await requests == 2)
        clock.advance(15 * 60)
        await store.refresh()
        #expect(await requests == 3)
    }

    @Test func asksAgainWhenTheClockWasSetBack() async throws {
        let store = try await signedIn()
        clock.advance(-3_600)
        await store.refresh()
        #expect(await requests == 2)
    }

    @Test func asksOnceWhenOpenedTwiceQuickly() async throws {
        let store = try await signedIn()
        async let first: Void = store.refresh(force: true)
        async let second: Void = store.refresh(force: true)
        _ = await (first, second)
        #expect(await requests == 2)
    }

    @Test func marksNumbersThatAreOlderThanAnHour() async throws {
        _ = try await signedIn()
        clock.advance(3_600)
        #expect(isOld(open(session())) == false)
        clock.advance(1)
        #expect(isOld(open(session())) == true)
    }

    @Test(arguments: [500, 429]) func keepsTheLastNumbersWhenTheServerFails(_ status: Int) async throws {
        let store = try await signedIn()
        let received = clock.now
        await server.answer("/v1/dashboard/summary", status)
        clock.advance(20 * 60)
        await store.refresh()
        #expect(spent(store) == Rials(10))
        #expect(isOld(store) == true)
        if case .month(_, let receivedAt, _) = store.screen { #expect(receivedAt == received) }
    }

    @Test func keepsTheLastNumbersWhenTheAnswerIsNonsense() async throws {
        let store = try await signedIn()
        await server.answer("/v1/dashboard/summary", 200, #"{"month":140510}"#)
        await store.refresh(force: true)
        #expect(spent(store) == Rials(10))
        #expect(isOld(store) == true)
        #expect(spent(open(session())) == Rials(10))
    }

    @Test func doesNotShowLastMonthAsThisMonth() async throws {
        let store = try await signedIn()
        clock.set("2027-01-20T20:30:00Z")
        await server.set { $0.isOffline = true }
        #expect(open(session()).screen == .loading)
        await store.refresh()
        #expect(store.screen == .problem(.offline))
    }

    @Test(arguments: [
        (403, ServerError.noData), (404, .noData), (500, .unavailable), (429, .wait(seconds: nil)), (200, .unavailable),
    ])
    func saysWhyThereIsNothingToShow(_ status: Int, _ error: ServerError) async throws {
        await server.answer("/v1/dashboard/summary", status)
        #expect(try await signedIn().screen == .problem(error))
    }

    /// Who turns cloud sync off does not expect the numbers to stay on the watch.
    @Test func forgetsTheMonthWhenTheServerHasNone() async throws {
        let store = try await signedIn()
        await server.answer("/v1/dashboard/summary", 404)
        await store.refresh(force: true)
        #expect(store.screen == .problem(.noData))
        #expect(file.read() == nil)
    }

    @Test func forgetsTheMonthWhenTheSessionEnds() async throws {
        let store = try await signedIn()
        await server.answer("/v1/dashboard/summary", 401)
        await store.refresh(force: true)
        #expect(store.screen == .signIn)
        #expect(store.maskedPhone == nil)
        #expect(file.read() == nil)
        #expect(tokens.read() == nil)
    }

    @Test func asksForASignInTheFirstTime() async {
        let store = open(session())
        #expect(store.screen == .loading)
        await store.refresh()
        #expect(store.screen == .signIn)
        #expect(await server.calls.isEmpty)
    }

    @Test func leavesNothingBehindAfterSigningOutWithoutAConnection() async throws {
        let store = try await signedIn()
        await server.set { $0.isOffline = true }
        await store.signOut()
        #expect(store.screen == .signIn)
        #expect(file.read() == nil)
        #expect(tokens.read() == nil)
    }

    /// An answer that arrives after signing out must not bring the numbers back.
    @Test(arguments: [200, 500]) func staysEmptyWhenAnAnswerArrivesAfterSigningOut(_ status: Int) async throws {
        let store = try await signedIn()
        await server.answer("/v1/dashboard/summary", status, answer(20))
        await server.set { $0.holdsAnswers = true }
        let refresh = Task { await store.refresh(force: true) }
        await server.waitForHeldAnswer()
        let signOut = Task { await store.signOut() }
        await wait { store.screen == .signIn }
        await server.set { $0.holdsAnswers = false }
        await signOut.value
        await refresh.value
        #expect(store.screen == .signIn)
        #expect(file.read() == nil)
    }

    @Test func ignoresAFileItCannotRead() async {
        file.write(Data("old format".utf8))
        #expect(open(session()).screen == .loading)
    }
}

struct FileVaultTests {
    @Test func keepsReplacesAndRemoves() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let vault = FileVault(folder.appending(path: "month.json"))
        #expect(vault.read() == nil)
        vault.write(nil)
        vault.write(Data("one".utf8))
        vault.write(Data("two".utf8))
        #expect(vault.read() == Data("two".utf8))
        vault.write(nil)
        #expect(vault.read() == nil)
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path()).isEmpty)
    }
}
