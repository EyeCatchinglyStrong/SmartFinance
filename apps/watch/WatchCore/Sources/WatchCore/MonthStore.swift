import Foundation
import Observation

/// This month, as the watch last received it.
@MainActor @Observable
public final class MonthStore {
    public enum Screen: Equatable {
        case signIn
        case loading
        /// `isOld` asks for the time of the numbers to be shown with them.
        case month(MonthSummary, receivedAt: Date, isOld: Bool)
        case problem(ServerError)
    }

    public private(set) var screen = Screen.loading
    public private(set) var maskedPhone: String?

    private struct Stored: Codable {
        let receivedAt: Date
        let answer: Data
    }

    private let session: Session
    private let vault: any Vault
    private let now: @Sendable () -> Date
    private var refreshing: Task<Void, Never>?

    public init(session: Session, vault: any Vault, now: @escaping @Sendable () -> Date = { Date() }) {
        self.session = session
        self.vault = vault
        self.now = now
        showStoredMonth()
    }

    /// Asks the server if the numbers are older than a quarter of an hour, or if `force` is set.
    public func refresh(force: Bool = false) async {
        if refreshing == nil {
            refreshing = Task {
                await load(force: force)
                if !Task.isCancelled { refreshing = nil }
            }
        }
        await refreshing?.value
    }

    public func signOut() async {
        forget()
        await session.signOut()
    }

    private func load(force: Bool) async {
        maskedPhone = await session.maskedPhone
        if maskedPhone == nil { return forget() }
        showStoredMonth()
        if case .month(_, let receivedAt, _) = screen, !force,
            (0..<15 * 60).contains(now().timeIntervalSince(receivedAt))
        {
            return
        }
        let month = JalaliMonth(containing: now())
        do {
            let answer = try await session.month(month)
            let summary = try MonthSummary(answer: answer, for: month)
            if Task.isCancelled { return }  // signed out meanwhile
            vault.write(try? JSONEncoder().encode(Stored(receivedAt: now(), answer: answer)))
            screen = .month(summary, receivedAt: now(), isOld: false)
        } catch ServerError.signedOut {
            forget()
        } catch ServerError.noData {
            vault.write(nil)
            screen = .problem(.noData)
        } catch {
            if Task.isCancelled { return }
            if case .month(let summary, let receivedAt, _) = screen {
                screen = .month(summary, receivedAt: receivedAt, isOld: true)
            } else {
                screen = .problem(error as? ServerError ?? .unavailable)
            }
        }
    }

    private func showStoredMonth() {
        let month = JalaliMonth(containing: now())
        if let stored = vault.read().flatMap({ try? JSONDecoder().decode(Stored.self, from: $0) }),
            let summary = try? MonthSummary(answer: stored.answer, for: month)
        {
            let age = now().timeIntervalSince(stored.receivedAt)
            screen = .month(summary, receivedAt: stored.receivedAt, isOld: age > 3_600)
        } else {
            screen = .loading
        }
    }

    private func forget() {
        refreshing?.cancel()
        refreshing = nil
        vault.write(nil)
        maskedPhone = nil
        screen = .signIn
    }
}
