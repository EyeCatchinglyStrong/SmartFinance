import Foundation

/// A month of the Iranian calendar. It begins at midnight in Tehran, wherever the watch is.
public struct JalaliMonth: Hashable, Sendable {
    public let year: Int
    public let month: Int

    public init(year: Int, month: Int) {
        self.year = year
        self.month = month
    }

    public init(containing moment: Date) {
        let parts = Self.calendar.dateComponents([.year, .month], from: moment)
        self.init(year: parts.year!, month: parts.month!)
    }

    /// Reads the server's `yyyymm`, for example 140510.
    public init?(yearMonth: Int) {
        guard (1...12).contains(yearMonth % 100) else { return nil }
        self.init(year: yearMonth / 100, month: yearMonth % 100)
    }

    public var yearMonth: Int { year * 100 + month }

    public var name: String { Self.names[month - 1] }

    private static let names = [
        "فروردین", "اردیبهشت", "خرداد", "تیر", "مرداد", "شهریور", "مهر", "آبان", "آذر", "دی", "بهمن", "اسفند",
    ]

    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .persian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tehran")!
        return calendar
    }()
}
