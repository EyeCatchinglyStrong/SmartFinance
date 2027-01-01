/// What one category of the taxonomy cost in a month, as the server counted it.
public struct CategoryTotal: Equatable, Sendable {
    public let id: String
    public let spent: Rials

    public init(id: String, spent: Rials) {
        self.id = id
        self.spent = spent
    }
}

/// A month's spending by main category, with the phone dashboard's rules: the three largest
/// and the rest, and percentages that add up to 100.
public struct Breakdown: Equatable, Sendable {
    public struct Share: Equatable, Sendable, Identifiable {
        public let id: String
        public let name: String
        public let spent: Rials
        public let percent: Int
    }

    /// The three largest main categories, and «بقیه» if there are more.
    public let top: [Share]
    /// Every main category, the largest first.
    public let all: [Share]
    public let total: Rials

    public init(_ categories: [CategoryTotal]) throws {
        var sums: [String: Rials] = [:]
        for category in categories where category.spent > Rials(0) {
            let root = category.id.prefix { $0 != "." }.description
            let id = CategoryNames.fa[root] == nil ? "other" : root
            sums[id] = try (sums[id] ?? Rials(0)).adding(category.spent)
        }
        let ranked = sums.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }
        let largest = ranked.prefix(3)
        let others = ranked.dropFirst(3)
        let rest = try others.reduce(Rials(0)) { try $0.adding($1.value) }
        total = try largest.reduce(rest) { try $0.adding($1.value) }

        var percents = Self.apportion(100, by: largest.map(\.value) + (others.isEmpty ? [] : [rest]))
        let restPercent = others.isEmpty ? 0 : percents.removeLast()
        let shares = zip(largest, percents).map(Self.share)
        // Splitting the share of the rest keeps both pages equal. Apportioning all of them
        // again could turn 24% on one page into 25% on the other.
        all = shares + zip(others, Self.apportion(restPercent, by: others.map(\.value))).map(Self.share)
        top = others.isEmpty
            ? shares : shares + [Share(id: "rest", name: CategoryNames.rest, spent: rest, percent: restPercent)]
    }

    private static func share(_ category: (key: String, value: Rials), _ percent: Int) -> Share {
        Share(id: category.key, name: CategoryNames.fa[category.key]!, spent: category.value, percent: percent)
    }

    /// Splits `points` in proportion to the amounts. What is left after rounding down goes to
    /// the largest fractions, and among equal ones to the first. Exact for every `Int64`.
    private static func apportion(_ points: Int, by amounts: [Rials]) -> [Int] {
        let weights = amounts.map(\.minor.magnitude)
        let total = weights.reduce(0, +)
        guard total > 0 else { return [] }
        let parts = weights.map { total.dividingFullWidth($0.multipliedFullWidth(by: UInt64(points))) }
        var result = parts.map { Int($0.quotient) }
        let byFraction = parts.indices.sorted {
            parts[$0].remainder != parts[$1].remainder ? parts[$0].remainder > parts[$1].remainder : $0 < $1
        }
        for index in byFraction.prefix(points - result.reduce(0, +)) { result[index] += 1 }
        return result
    }
}
