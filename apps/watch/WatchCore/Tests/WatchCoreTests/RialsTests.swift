import Foundation
import Testing

@testable import WatchCore

struct RialsTests {
    struct Case: Decodable {
        let rials: String
        let toman_display_fa: String
    }

    @Test func showsTomanLikeEveryOtherClient() throws {
        let cases: [Case] = try SharedCases.load("testdata/money-format-vectors.json")
        #expect(cases.count >= 25)
        for one in cases {
            #expect(try Rials(wire: one.rials).tomanText == one.toman_display_fa, "\(one.rials)")
        }
    }

    @Test(arguments: [
        "", "-", "+5", " 5", "5 ", "1.0", "1e3", "12a", "۱۲", "--1", "9223372036854775808",
        "-9223372036854775809", "99999999999999999999",
    ])
    func refusesAnythingButAWholeNumberOf64Bits(_ text: String) {
        #expect(throws: BadAnswer.self) { try Rials(wire: text) }
    }

    @Test func addsWithoutWrappingAround() throws {
        #expect(try Rials(40).adding(Rials(2)) == Rials(42))
        #expect(throws: BadAnswer.self) { try Rials(Int64.max).adding(Rials(1)) }
    }
}
