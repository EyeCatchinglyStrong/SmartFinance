import Foundation

/// A place that survives the app: the keychain for the session, a file for the month.
public protocol Vault: Sendable {
    func read() -> Data?
    /// Replaces what is there. `nil` removes it.
    func write(_ data: Data?)
}

/// Who the watch is signed in as. Nothing else sees a token.
public actor Session {
    private struct Tokens: Codable {
        let access: String
        let refresh: String
        let expiresAt: Date
        /// Nil for a guest. Only a registered device may ask for a code, so everyone starts as one.
        let maskedPhone: String?
    }

    private let api: CoreAPI
    private let vault: any Vault
    private let appVersion: String
    private let now: @Sendable () -> Date
    private var tokens: Tokens?
    private var renewal: Task<Tokens, any Error>?

    public init(
        address: ServerAddress, transport: any HTTPTransport, vault: any Vault, appVersion: String,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        api = CoreAPI(address: address, transport: transport)
        self.vault = vault
        self.appVersion = appVersion
        self.now = now
        tokens = vault.read().flatMap { try? JSONDecoder().decode(Tokens.self, from: $0) }
    }

    /// The number of whoever is signed in, as «0912***6789».
    public var maskedPhone: String? { tokens?.maskedPhone }

    public func requestCode(for phone: PhoneNumber) async throws -> CodeSent {
        if tokens == nil { try await registerAsGuest() }
        do {
            return try await sendCode(to: phone)
        } catch ServerError.signedOut {
            try await registerAsGuest()  // the guest session was too old
            return try await sendCode(to: phone)
        }
    }

    public func signIn(_ phone: PhoneNumber, code: String) async throws {
        let answer = try await authorized { [api] in try await api.checkCode(code, phone: phone, token: $0) }
        keep(answer.tokens, maskedPhone: answer.user.maskedPhone)
    }

    public func month(_ month: JalaliMonth) async throws -> Data {
        guard maskedPhone != nil else { throw ServerError.signedOut }
        return try await authorized { [api] in try await api.month(month, token: $0) }
    }

    /// Forgets the tokens first, and then tells the server if it can be reached.
    public func signOut() async {
        let access = tokens?.access
        forget()
        if let access { try? await api.signOut(token: access) }
    }

    private func registerAsGuest() async throws {
        let nonce = try await api.challenge().nonce
        let proof = try DeviceProof(nonce: nonce)
        let guest = try await api.register(
            publicKey: proof.publicKey, nonce: nonce, signature: proof.signature, appVersion: appVersion)
        keep(guest, maskedPhone: nil)
    }

    private func sendCode(to phone: PhoneNumber) async throws -> CodeSent {
        let captcha = try await authorized { [api] in try await api.captcha(token: $0) }.solved()
        return try await authorized { [api] in try await api.sendCode(to: phone, captcha: captcha, token: $0) }
    }

    /// Makes a request with a valid access token, and once more if the server refuses it.
    private func authorized<Answer: Sendable>(
        _ request: @Sendable (String) async throws -> Answer
    ) async throws -> Answer {
        let access = try await accessToken()
        do {
            return try await request(access)
        } catch ServerError.signedOut {
            let renewed = try await accessToken(insteadOf: access)
            do {
                return try await request(renewed)
            } catch ServerError.signedOut {
                forget()
                throw ServerError.signedOut
            }
        }
    }

    private func accessToken(insteadOf refused: String? = nil) async throws -> String {
        guard let tokens else { throw ServerError.signedOut }
        if tokens.access != refused, now() < tokens.expiresAt.addingTimeInterval(-30) { return tokens.access }
        // The server ends the whole session when a refresh token is used twice, so everyone who
        // needs a new access token waits for the same renewal.
        let renewal = self.renewal ?? Task { try await renew(tokens) }
        self.renewal = renewal
        return try await renewal.value.access
    }

    private func renew(_ old: Tokens) async throws -> Tokens {
        // If the watch slept before the answer is stored, the session would be lost: the server
        // has replaced the token, and the watch would use the old one again.
        let awake = StayAwake("session renewal")
        defer {
            awake.end()
            renewal = nil
        }
        do {
            let pair = try await api.renew(old.refresh)
            guard tokens?.refresh == old.refresh else { throw ServerError.signedOut }  // signed out meanwhile
            return keep(pair, maskedPhone: old.maskedPhone)
        } catch ServerError.signedOut {
            if tokens?.refresh == old.refresh { forget() }
            throw ServerError.signedOut
        }
    }

    @discardableResult
    private func keep(_ pair: CoreAPI.TokenPair, maskedPhone: String?) -> Tokens {
        let new = Tokens(
            access: pair.accessToken, refresh: pair.refreshToken,
            expiresAt: now().addingTimeInterval(TimeInterval(pair.expiresIn)), maskedPhone: maskedPhone)
        vault.write(try? JSONEncoder().encode(new))
        tokens = new
        return new
    }

    private func forget() {
        tokens = nil
        vault.write(nil)
    }
}
