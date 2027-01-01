import Foundation
import Testing

@testable import WatchCore

struct BreakdownTests {
    private func breakdown(_ amounts: KeyValuePairs<String, Int64>) throws -> Breakdown {
        try Breakdown(amounts.map { CategoryTotal(id: $0.key, spent: Rials($0.value)) })
    }

    /// The month of the mockup W01, in Rials.
    private var dey: KeyValuePairs<String, Int64> {
        [
            "entertainment": 10_260_000, "food.groceries": 100_000_000, "food.cafe": 53_900_000,
            "transport": 82_080_000, "health": 6_840_000, "shopping.online": 64_980_000, "bills": 23_940_000,
        ]
    }

    @Test func showsTheThreeLargestMainCategoriesAndTheRest() throws {
        let month = try breakdown(dey)
        #expect(month.top.map(\.name) == ["خوراک", "حمل و نقل", "خرید", "بقیه"])
        #expect(month.top.map(\.spent) == [153_900_000, 82_080_000, 64_980_000, 41_040_000].map(Rials.init))
        #expect(month.top.map(\.percent) == [45, 24, 19, 12])
        #expect(month.total == Rials(342_000_000))
    }

    @Test func listsEveryMainCategoryWithTheSamePercentages() throws {
        let month = try breakdown(dey)
        #expect(month.all.map(\.name) == ["خوراک", "حمل و نقل", "خرید", "قبوض", "سرگرمی", "سلامت"])
        #expect(month.all.map(\.percent) == [45, 24, 19, 7, 3, 2])
    }

    @Test func hasNoRestUpToThreeCategories() throws {
        let month = try breakdown(["food": 2, "transport": 1, "shopping": 1])
        #expect(month.top.map(\.name) == ["خوراک", "خرید", "حمل و نقل"])
        #expect(month.top.map(\.percent) == [50, 25, 25])
        #expect(month.all == month.top)
    }

    /// The first case is the one of the phone's `dashboard_state_test.dart`: equal amounts go by
    /// id, and the odd points to the largest fraction.
    @Test func givesTheOddPointsToTheLargestFraction() throws {
        let phone = try breakdown(["shopping": 3, "housing": 3, "bills": 3, "travel": 3, "transport": 1])
        #expect(phone.top.map(\.id) == ["bills", "housing", "shopping", "rest"])
        #expect(phone.top.map(\.percent) == [23, 23, 23, 31])
        #expect(try breakdown(["food": 1, "shopping": 1, "transport": 1]).top.map(\.percent) == [34, 33, 33])
        #expect(try breakdown(["food": 2, "shopping": 1]).top.map(\.percent) == [67, 33])
        #expect(try breakdown(["food": 999, "shopping": 1]).top.map(\.percent) == [100, 0])
    }

    @Test func countsUnknownCategoriesAsOther() throws {
        let month = try breakdown(["quantum.leap": 5, "other": 3, "": 2])
        #expect(month.top.map(\.name) == ["سایر"])
        #expect(month.top.map(\.spent) == [Rials(10)])
    }

    @Test func leavesOutWhatIsNotSpending() throws {
        #expect(try breakdown([:]).top.isEmpty)
        #expect(try breakdown(["food": 0, "bills": -5]).top.isEmpty)
        #expect(try breakdown(["food": 0, "bills": -5]).total == Rials(0))
    }

    @Test func refusesASumThatDoesNotFit() {
        #expect(throws: BadAnswer.self) { try breakdown(["food": .max, "bills": 1]) }
    }

    @Test func staysExactForTheLargestAmounts() throws {
        let month = try breakdown(["food": Int64.max - 2, "bills": 1, "health": 1])
        #expect(month.top.map(\.percent) == [100, 0, 0])
    }

    /// Whatever the amounts are, the percentages add up, never point the wrong way, and are
    /// the same on both pages.
    @Test func holdsForManyRandomMonths() throws {
        var random = SystemRandomNumberGenerator()
        let ids = CategoryNames.fa.keys.filter { $0 != "income" }.sorted()
        for _ in 0..<3_000 {
            let chosen = ids.shuffled(using: &random).prefix(Int.random(in: 1...ids.count, using: &random))
            let month = try Breakdown(chosen.map {
                CategoryTotal(id: $0, spent: Rials(Int64.random(in: 1...10_000_000_000, using: &random)))
            })
            #expect(month.top.map(\.percent).reduce(0, +) == 100)
            #expect(month.all.map(\.percent).reduce(0, +) == 100)
            #expect(month.all.prefix(3).map(\.percent) == month.top.prefix(3).map(\.percent))
            #expect(month.all.map(\.spent) == month.all.map(\.spent).sorted(by: >))
            #expect(try month.all.map(\.spent).reduce(Rials(0)) { try $0.adding($1) } == month.total)
        }
    }

    @Test func usesTheNamesOfThePhone() throws {
        struct Taxonomy: Decodable {
            struct Category: Decodable {
                let id: String
                let label_fa: String
                let parent_id: String?
            }
            let categories: [Category]
        }
        let phone: Taxonomy = try SharedCases.load("apps/mobile/assets/catalog/taxonomy.v1.json")
        let roots = phone.categories.filter { $0.parent_id == nil }
        #expect(Dictionary(uniqueKeysWithValues: roots.map { ($0.id, $0.label_fa) }) == CategoryNames.fa)
    }
}
