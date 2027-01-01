import Foundation

/// One month as the server counted it.
public struct MonthSummary: Equatable, Sendable {
    public let month: JalaliMonth
    public let income: Rials
    public let spending: Breakdown

    public init(month: JalaliMonth, income: Rials, spending: Breakdown) {
        self.month = month
        self.income = income
        self.spending = spending
    }

    /// Reads the contract's `DashboardSummary`. An answer that contradicts itself is refused,
    /// because no number is better than a wrong one.
    init(answer: Data, for month: JalaliMonth) throws {
        struct Answer: Decodable {
            struct Category: Decodable {
                let categoryId: String
                let expenseMinor: String
            }
            let month: Int
            let currency: String
            let incomeMinor: String
            let expenseMinor: String
            let categories: [Category]
        }
        let answer: Answer = try decode(answer)
        let spending = try Breakdown(answer.categories.map {
            CategoryTotal(id: $0.categoryId, spent: try Rials(wire: $0.expenseMinor))
        })
        guard answer.month == month.yearMonth, answer.currency == "IRR",
            spending.total == (try Rials(wire: answer.expenseMinor))
        else { throw BadAnswer() }
        self.init(month: month, income: try Rials(wire: answer.incomeMinor), spending: spending)
    }
}
