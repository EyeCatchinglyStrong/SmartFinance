import Foundation
import Observation

/// From a phone number to a session, one keypad at a time.
@MainActor @Observable
public final class SignInFlow {
    public enum Step: Equatable {
        case welcome
        case phone
        case code
        case expired
        case wait(until: Date)
        case done
    }

    public private(set) var step = Step.welcome
    /// What has been typed on the keypad, as 0 to 9.
    public private(set) var digits = ""
    public private(set) var problem: ServerError?
    public private(set) var isBusy = false

    private let session: Session
    private let now: @Sendable () -> Date
    private var phone: PhoneNumber?
    private var resendAt = Date.distantPast

    public init(session: Session, now: @escaping @Sendable () -> Date = { Date() }) {
        self.session = session
        self.now = now
    }

    public var canConfirm: Bool {
        if isBusy { return false }
        if case .codeWrong = problem { return false }
        return step == .phone ? PhoneNumber(digits) != nil : step == .code && digits.count == 5
    }

    /// Shows the keypad for the number, with the last one still in it.
    public func start() {
        digits = phone?.national ?? ""
        problem = nil
        step = .phone
    }

    public func type(_ digit: Int) async {
        guard !isBusy else { return }
        clearWrongCode()
        guard digits.count < (step == .phone ? 11 : 5) else { return }
        digits.append(String(digit))
        if step == .code { await confirm() }
    }

    public func delete() {
        guard !isBusy, !clearWrongCode() else { return }
        digits = String(digits.dropLast())
    }

    public func confirm() async {
        guard canConfirm else { return }
        if step == .phone {
            phone = PhoneNumber(digits)
            await sendCode()
        } else if let phone {
            await attempt {
                try await session.signIn(phone, code: digits)
                step = .done
            }
        }
    }

    /// Sends a code, or another one, to the number that was typed.
    public func sendCode() async {
        guard let phone, !isBusy, step != .code || secondsUntilResend(at: now()) == 0 else { return }
        await attempt {
            let sent = try await session.requestCode(for: phone)
            resendAt = now().addingTimeInterval(TimeInterval(sent.resendAfter))
            digits = ""
            step = .code
        }
    }

    public func secondsUntilResend(at moment: Date) -> Int {
        max(0, Int(resendAt.timeIntervalSince(moment).rounded(.up)))
    }

    private func attempt(_ work: () async throws -> Void) async {
        isBusy = true
        defer { isBusy = false }
        problem = nil
        do {
            try await work()
        } catch ServerError.wait(let seconds) {
            step = .wait(until: now().addingTimeInterval(TimeInterval(seconds ?? 60)))
        } catch ServerError.codeWrong(let triesLeft) where triesLeft > 0 {
            problem = .codeWrong(triesLeft: triesLeft)
        } catch ServerError.codeWrong, ServerError.codeExpired, ServerError.signedOut {
            step = .expired
        } catch {
            problem = error as? ServerError ?? .unavailable
        }
    }

    @discardableResult
    private func clearWrongCode() -> Bool {
        guard case .codeWrong = problem else { return false }
        digits = ""
        problem = nil
        return true
    }
}
