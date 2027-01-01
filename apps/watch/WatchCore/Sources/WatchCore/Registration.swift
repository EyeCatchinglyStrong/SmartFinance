import CryptoKit
import Foundation

/// An Iranian mobile number, typed as 0912….
public struct PhoneNumber: Equatable, Sendable {
    let national: String
    /// The form the contract wants: +98912….
    var international: String { "+98" + national.dropFirst() }

    public init?(_ digits: String) {
        guard digits.wholeMatch(of: /09[0-9]{9}/) != nil else { return nil }
        national = digits
    }
}

/// How long a code is valid, and when another one may be sent, both in seconds.
public struct CodeSent: Decodable, Sendable {
    public let expiresIn: Int
    public let resendAfter: Int
}

/// ALTCHA: a number has to be found by trial. That costs a watch a moment, and a program that
/// wants a thousand codes a lot.
struct CaptchaChallenge: Codable, Sendable {
    let algorithm: String
    let challenge: String
    let maxnumber: Int
    let salt: String
    let signature: String

    /// The answer in the form `SendOtpRequest.captcha` wants.
    func solved() async throws -> String {
        guard algorithm == "SHA-256", (0...1_000_000).contains(maxnumber), let wanted = Data(hex: challenge) else {
            throw BadAnswer()
        }
        var salted = SHA256()
        salted.update(data: Data(salt.utf8))
        for number in 0...maxnumber {
            if number.isMultiple(of: 1_000) { try Task.checkCancellation() }
            var hash = salted
            hash.update(data: Data(String(number).utf8))
            // Comparing bytes is 30 times faster than writing every hash as text.
            if hash.finalize() == wanted {
                return try JSONEncoder().encode(Solution(self, number)).base64EncodedString()
            }
        }
        throw BadAnswer()
    }

    private struct Solution: Encodable {
        let algorithm: String
        let challenge: String
        let number: Int
        let salt: String
        let signature: String

        init(_ captcha: CaptchaChallenge, _ number: Int) {
            algorithm = captcha.algorithm
            challenge = captcha.challenge
            self.number = number
            salt = captcha.salt
            signature = captcha.signature
        }
    }
}

/// Proves to the server that whoever registers holds the key. The server takes a key once and
/// never asks for it again, so each registration makes its own and nothing has to be kept.
struct DeviceProof {
    let publicKey: String
    let signature: String

    init(nonce: String) throws {
        let key = Curve25519.Signing.PrivateKey()
        // The fixed beginning of every Ed25519 public key in SPKI DER (RFC 8410).
        let header = Data([0x30, 0x2A, 0x30, 0x05, 0x06, 0x03, 0x2B, 0x65, 0x70, 0x03, 0x21, 0x00])
        publicKey = (header + key.publicKey.rawRepresentation).base64URL
        signature = try key.signature(for: Data(nonce.utf8)).base64URL
    }
}

extension Data {
    fileprivate init?(hex text: String) {
        let digits = text.compactMap(\.hexDigitValue)
        guard digits.count == text.count, digits.count.isMultiple(of: 2) else { return nil }
        self.init(stride(from: 0, to: digits.count, by: 2).map { UInt8(digits[$0] * 16 + digits[$0 + 1]) })
    }

    fileprivate var base64URL: String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
