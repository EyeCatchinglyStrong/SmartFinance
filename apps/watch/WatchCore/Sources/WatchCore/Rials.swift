/// The server sent something the contract does not allow, or a number that does not fit.
public struct BadAnswer: Error, Equatable {
    public init() {}
}

/// An amount in Rials, the minor unit of the Iranian currency. Whole numbers only (INV-7).
public struct Rials: Hashable, Comparable, Sendable {
    public let minor: Int64

    public init(_ minor: Int64) { self.minor = minor }

    /// Reads the contract's `MinorUnits`: an optional minus sign and ASCII digits, within 64 bits.
    public init(wire text: String) throws {
        let digits = text.hasPrefix("-") ? text.dropFirst() : text[...]
        guard !digits.isEmpty, digits.utf8.allSatisfy({ (48...57).contains($0) }), let minor = Int64(text) else {
            throw BadAnswer()
        }
        self.minor = minor
    }

    public func adding(_ other: Rials) throws -> Rials {
        let (sum, overflow) = minor.addingReportingOverflow(other.minor)
        if overflow { throw BadAnswer() }
        return Rials(sum)
    }

    /// The amount in Toman, cut off after the last whole one, as «۱۲۵٬۰۰۰».
    public var tomanText: String {
        let digits = Array(String(minor.magnitude / 10))
        var text = minor < 0 ? "-" : ""
        for (index, digit) in digits.enumerated() {
            if index > 0, (digits.count - index) % 3 == 0 { text.append("٬") }
            text.append(digit)
        }
        return text.persianDigits
    }

    public static func < (left: Rials, right: Rials) -> Bool { left.minor < right.minor }
}

extension String {
    /// The same text with ۰ to ۹ in place of 0 to 9.
    public var persianDigits: String {
        String(String.UnicodeScalarView(unicodeScalars.map { scalar in
            (48...57).contains(scalar.value) ? Unicode.Scalar(scalar.value - 48 + 0x06F0)! : scalar
        }))
    }
}
