import Foundation

/// A month of the Iranian calendar. It begins at midnight in Tehran, wherever the watch is.
public struct JalaliMonth: Hashable, Sendable {
    let year: Int
    let month: Int

    init(year: Int, month: Int) {
        self.year = year
        self.month = month
    }

    init(containing moment: Date) {
        let parts = Self.calendar.dateComponents([.year, .month], from: moment)
        self.init(year: parts.year!, month: parts.month!)
    }

    /// The server's `yyyymm`, for example 140510.
    var yearMonth: Int { year * 100 + month }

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
