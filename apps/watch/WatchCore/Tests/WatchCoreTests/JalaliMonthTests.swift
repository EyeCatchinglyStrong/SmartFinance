import Foundation
import Testing

@testable import WatchCore

struct JalaliMonthTests {
    struct Case: Decodable {
        let utc: String
        let year: Int
        let month: Int
    }

    @Test func agreesWithEveryOtherClient() throws {
        let cases: [Case] = try SharedCases.load("testdata/jalali-vectors.json")
        #expect(cases.count >= 30)
        for one in cases {
            #expect(JalaliMonth(containing: date(one.utc)) == JalaliMonth(year: one.year, month: one.month), "\(one.utc)")
        }
    }

    /// Nowruz by the Iranian calendar. 1403 and 1408 are leap years, which the 2,820-year
    /// rule that some calendars use gets wrong.
    @Test(arguments: [
        (1400, "2021-03-21"), (1403, "2024-03-20"), (1404, "2025-03-21"), (1405, "2026-03-21"),
        (1406, "2027-03-21"), (1408, "2029-03-20"), (1409, "2030-03-21"), (1412, "2033-03-20"),
        (1413, "2034-03-21"), (1420, "2041-03-20"),
    ])
    func startsTheYearOnNowruz(_ year: Int, _ day: String) {
        // 20:30 UTC is midnight in Tehran, which has had no summer time since 2022.
        let noon = date("\(day)T08:30:00Z")
        #expect(JalaliMonth(containing: noon) == JalaliMonth(year: year, month: 1))
        #expect(JalaliMonth(containing: noon.addingTimeInterval(-86_400)) == JalaliMonth(year: year - 1, month: 12))
    }

    @Test func changesAtMidnightInTehran() {
        // 1 Bahman 1405 is 21 January 2027.
        #expect(JalaliMonth(containing: date("2027-01-20T20:29:59Z")) == JalaliMonth(year: 1405, month: 10))
        #expect(JalaliMonth(containing: date("2027-01-20T20:30:00Z")) == JalaliMonth(year: 1405, month: 11))
    }

    @Test func isWrittenTheWayTheServerWantsIt() {
        let dey = JalaliMonth(year: 1405, month: 10)
        #expect(dey.yearMonth == 140510)
        #expect(JalaliMonth(yearMonth: 140510) == dey)
        #expect(JalaliMonth(year: 1405, month: 3).yearMonth == 140503)
        #expect(JalaliMonth(yearMonth: 140513) == nil)
        #expect(JalaliMonth(yearMonth: 140500) == nil)
        #expect(dey.name == "دی")
    }
}
