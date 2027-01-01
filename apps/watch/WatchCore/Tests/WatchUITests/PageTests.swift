import CoreText
import SwiftUI
import Testing

@testable import WatchCore
@testable import WatchUI

@MainActor struct PageTests {
    private struct Numbers: View {
        let onBuild: () -> Void
        var body: some View {
            let _ = onBuild()
            Text("۳۴٬۲۰۰٬۰۰۰")
        }
    }

    /// SC-005: what is hidden is not even built, so nothing of it can be seen.
    @Test(arguments: [(false, false), (true, false), (false, true), (true, true)])
    func buildsNumbersOnlyForTheirOwner(_ isCovered: Bool, _ isDimmed: Bool) {
        var wereBuilt = false
        let page = Guarded(isCovered: isCovered, uncover: {}) { Numbers { wereBuilt = true } }
            .environment(\.isLuminanceReduced, isDimmed)
        #expect(ImageRenderer(content: page).cgImage != nil)
        #expect(wereBuilt == (!isCovered && !isDimmed))
    }

    @Test(arguments: ["IBMPlexSansArabic-Regular", "IBMPlexSansArabic-Bold"])
    func bringsItsOwnFont(_ name: String) {
        _ = Theme.font(12)
        #expect(CTFontCopyPostScriptName(CTFontCreateWithName(name as CFString, 12, nil)) as String == name)
    }

    @Test(arguments: [
        ("2027-01-02T06:00:00Z", "عددهای ساعت ۹:۳۰"),
        ("2027-01-01T20:30:00Z", "عددهای ساعت ۰:۰۰"),
        ("2027-01-01T20:29:00Z", "عددهای دیروز، ساعت ۲۳:۵۹"),
        ("2027-01-01T15:05:00Z", "عددهای دیروز، ساعت ۱۸:۳۵"),
        ("2026-12-31T15:00:00Z", "عددهای ۲ روز پیش"),
        ("2026-12-22T15:00:00Z", "عددهای ۱۱ روز پیش"),
    ])
    func saysFromWhenTheNumbersAre(_ received: String, _ text: String) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Asia/Tehran"))
        let at: (String) throws -> Date = { try Date($0, strategy: .iso8601) }
        #expect(try ageNote(at(received), now: at("2027-01-02T09:00:00Z"), calendar: calendar) == text)
    }
}
