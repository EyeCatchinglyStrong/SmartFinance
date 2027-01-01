import Foundation
import Testing

@testable import WatchCore

@MainActor struct SignInFlowTests {
    private let server = FakeServer()
    private let clock = Clock()
    private let flow: SignInFlow
    private let session: Session

    init() {
        session = Session(
            address: ServerAddress("https://api.example.ir")!, transport: server, vault: MemoryVault(),
            appVersion: "1.0.0", now: { [clock] in clock.now })
        flow = SignInFlow(session: session, now: { [clock] in clock.now })
    }

    private func type(_ text: String) async {
        for digit in text { await flow.type(digit.wholeNumberValue!) }
    }
    private func askForCode() async {
        flow.start()
        await type("09123456789")
        await flow.confirm()
    }

    @Test func goesFromTheNumberToTheMonth() async {
        #expect(flow.step == .welcome)
        flow.start()
        #expect(flow.step == .phone)
        await type("0912345678")
        #expect(flow.canConfirm == false)
        await flow.confirm()
        #expect(await server.calls.isEmpty)
        await type("99")  // one too many
        #expect(flow.digits == "09123456789")
        #expect(flow.canConfirm)
        await flow.confirm()
        #expect(flow.step == .code)
        #expect(flow.digits == "")
        await type("4713")
        #expect(await server.count("/v1/auth/otp/verify") == 0)
        await type("8")  // no other tap is needed
        #expect(flow.step == .done)
        #expect(await session.maskedPhone == "0912***6789")
    }

    @Test func deletesTheLastDigit() async {
        flow.start()
        flow.delete()
        await type("091")
        flow.delete()
        #expect(flow.digits == "09")
    }

    @Test func saysHowManyTriesAreLeftAndStartsOver() async {
        await askForCode()
        await type("00000")
        #expect(flow.step == .code)
        #expect(flow.problem == .codeWrong(triesLeft: 2))
        #expect(flow.digits == "00000")
        #expect(flow.canConfirm == false)  // the same code would be wrong again
        await type("4")
        #expect(flow.digits == "4")
        #expect(flow.problem == nil)
        await type("7138")
        #expect(flow.step == .done)
    }

    @Test func clearsAWrongCodeWithDelete() async {
        await askForCode()
        await type("00000")
        flow.delete()
        #expect(flow.digits == "")
        #expect(flow.problem == nil)
    }

    @Test(arguments: [(422, #"{"remaining_attempts":0}"#), (410, "{}"), (401, "{}")])
    func offersANewCodeWhenThisOneIsOfNoUse(_ status: Int, _ body: String) async {
        await askForCode()
        await server.answer("/v1/auth/otp/verify", status, body)
        await type("47138")
        #expect(flow.step == .expired)
        await server.set { $0.answers = [:] }
        await flow.sendCode()
        #expect(flow.step == .code)
        #expect(flow.digits == "")
        #expect(await server.calls.last { $0.path == "/v1/auth/otp/send" }?.json["phone"] as? String == "+989123456789")
    }

    @Test func letsAnotherCodeBeSentAfterAWhile() async {
        await askForCode()
        #expect(flow.secondsUntilResend(at: clock.now) == 60)
        #expect(flow.secondsUntilResend(at: clock.now + 59.5) == 1)
        #expect(flow.secondsUntilResend(at: clock.now + 60) == 0)
        await flow.sendCode()
        #expect(await server.count("/v1/auth/otp/send") == 1)
        clock.advance(60)
        await flow.sendCode()
        #expect(await server.count("/v1/auth/otp/send") == 2)
    }

    @Test func saysHowLongToWaitAndKeepsTheNumber() async {
        await server.answer("/v1/auth/otp/send", 429, headers: ["Retry-After": "90"])
        await askForCode()
        #expect(flow.step == .wait(until: clock.now + 90))
        flow.start()
        #expect(flow.step == .phone)
        #expect(flow.digits == "09123456789")
    }

    @Test func waitsAMinuteWhenTheServerDoesNotSayHowLong() async {
        await server.answer("/v1/auth/otp/send", 429)
        await askForCode()
        #expect(flow.step == .wait(until: clock.now + 60))
    }

    @Test func canTryAgainWithoutTypingWhenThereWasNoConnection() async {
        flow.start()
        await type("09123456789")
        await server.set { $0.isOffline = true }
        await flow.confirm()
        #expect(flow.step == .phone)
        #expect(flow.problem == .offline)
        #expect(flow.canConfirm)
        await server.set { $0.isOffline = false }
        await flow.confirm()
        await server.set { $0.isOffline = true }
        await type("47138")
        #expect(flow.step == .code)
        #expect(flow.problem == .offline)
        #expect(flow.canConfirm)
        await server.set { $0.isOffline = false }
        await flow.confirm()
        #expect(flow.step == .done)
    }

    @Test func sendsOneCodeForTwoTaps() async {
        flow.start()
        await type("09123456789")
        async let first: Void = flow.confirm()
        async let second: Void = flow.confirm()
        _ = await (first, second)
        #expect(await server.count("/v1/auth/otp/send") == 1)
    }

    /// Every wrong code costs one of a few tries.
    @Test func triesACodeOnceForTwoTaps() async {
        await askForCode()
        await server.set { $0.isOffline = true }
        await type("00000")
        await server.set { $0.isOffline = false }
        async let first: Void = flow.confirm()
        async let second: Void = flow.confirm()
        _ = await (first, second)
        #expect(await server.count("/v1/auth/otp/verify") == 1)
    }

    @Test func takesNoDigitsWhileItIsBusy() async {
        flow.start()
        await type("09123456789")
        await server.set { $0.holdsAnswers = true }
        let sending = Task { await flow.confirm() }
        await server.waitForHeldAnswer()
        #expect(flow.isBusy)
        flow.delete()
        #expect(flow.digits == "09123456789")
        await server.set { $0.holdsAnswers = false }
        await sending.value
        #expect(flow.isBusy == false)
    }
}
