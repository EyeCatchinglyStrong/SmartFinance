import SwiftUI
import WatchCore

/// W01, first page: how much, and on what.
struct MonthPage: View {
    let summary: MonthSummary
    /// Set when the numbers are not from just now.
    let note: String?
    let refresh: () -> Void

    var body: some View {
        if summary.spending.top.isEmpty {
            Message(icon: .wallet, detail: "در این ماه هزینه‌ای ثبت نشده است")
        } else {
            Fitting {
                VStack(alignment: .leading, spacing: 0) {
                    total
                    bar.padding(.vertical, 6)
                    legend
                    Rectangle().fill(Theme.tile).frame(height: 1).padding(.vertical, 5)
                    if let note { noteButton(note) } else { income }
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    private var total: some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            Text(summary.spending.total.tomanText).font(Theme.font(30, bold: true)).lineLimit(1).minimumScaleFactor(0.4)
                .padding(.vertical, -7)  // the font is tall, and the last line has to fit on a small watch
            Text("تومان").font(Theme.font(11)).opacity(0.7)
        }
        .accessibilityElement(children: .combine)
    }

    private var legend: some View {
        ForEach(Array(summary.spending.top.enumerated()), id: \.element.id) { index, share in
            HStack(spacing: 7) {
                Circle().fill(Theme.categories[index]).frame(width: 8, height: 8)
                Text(share.name)
                Spacer(minLength: 4)
                Text(share.percentText).bold()
            }
            .font(Theme.font(14))
            .accessibilityElement(children: .combine)
        }
    }

    private var bar: some View {
        GeometryReader { space in
            let shares = Array(summary.spending.top.enumerated()).filter { $0.element.percent > 0 }
            let width = max(0, space.size.width - 3 * CGFloat(shares.count - 1))
            HStack(spacing: 3) {
                ForEach(shares, id: \.element.id) { index, share in
                    Capsule().fill(Theme.categories[index]).frame(width: width * CGFloat(share.percent) / 100)
                }
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }

    private var income: some View {
        HStack {
            Text("درآمد").opacity(0.75)
            Spacer(minLength: 4)
            Text(summary.income.tomanText).bold().lineLimit(1).minimumScaleFactor(0.5)
        }
        .font(Theme.font(12.5))
        .accessibilityElement(children: .combine)
    }

    private func noteButton(_ note: String) -> some View {
        Button(action: refresh) {
            Label(note, systemImage: "clock").labelStyle(.titleAndIcon)
                .font(Theme.font(12)).foregroundStyle(Theme.amber).lineLimit(1).minimumScaleFactor(0.7)
        }
        .buttonStyle(.plain)
        .accessibilityHint("دوباره می‌پرسد")
    }
}

/// W01, second page: every main category with its amount.
struct CategoriesPage: View {
    let summary: MonthSummary

    var body: some View {
        Fitting {
            VStack(spacing: 5) {
                ForEach(summary.spending.all, content: tile)
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func tile(_ share: Breakdown.Share) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack {
                Text(share.name)
                Spacer(minLength: 4)
                Text(share.percentText)
            }
            .font(Theme.font(12)).opacity(0.85)
            Text(share.spent.tomanText).font(Theme.font(15, bold: true)).lineLimit(1).minimumScaleFactor(0.5)
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(Theme.tile, in: .rect(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }
}

extension Breakdown.Share {
    fileprivate var percentText: String { String(percent).persianDigits + "٪" }
}

/// Says from when the numbers are, in the time of the watch.
func ageNote(_ receivedAt: Date, now: Date, calendar: Calendar = .current) -> String {
    let days = calendar.dateComponents(
        [.day], from: calendar.startOfDay(for: receivedAt), to: calendar.startOfDay(for: now)
    ).day ?? 0
    if days > 1 { return "عددهای \(days) روز پیش".persianDigits }
    let time = calendar.dateComponents([.hour, .minute], from: receivedAt)
    let minute = time.minute ?? 0
    let clock = "\(time.hour ?? 0):\(minute < 10 ? "0" : "")\(minute)"
    return (days == 1 ? "عددهای دیروز، ساعت \(clock)" : "عددهای ساعت \(clock)").persianDigits
}
