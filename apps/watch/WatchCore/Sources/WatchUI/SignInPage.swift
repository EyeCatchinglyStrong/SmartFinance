import SwiftUI
import WatchCore

/// W02: from a number to a session.
struct SignInPage: View {
    let flow: SignInFlow

    var body: some View {
        switch flow.step {
        case .welcome:
            Message(icon: .wallet, title: "خرج ماهت روی مچت", detail: "با همان شماره‌ای که در گوشی وارد شده‌ای") {
                Button("ورود با موبایل") { flow.start() }.buttonStyle(Pill(color: Theme.primary))
            }
        case .phone:
            VStack(spacing: 2) {
                number
                if flow.problem != nil { noteLine("به حسابچی وصل نشد") }
                Keypad(flow: flow)
            }
        case .code:
            VStack(spacing: 2) {
                codeBoxes
                codeNote
                Keypad(flow: flow)
            }
        case .expired:
            Message(icon: .symbol("clock"), title: "وقت کد تمام شد", detail: "کد تازه بگیر و دوباره وارد کن") {
                Button("کد تازه") { Task { await flow.sendCode() } }
                    .buttonStyle(Pill(color: Theme.primary)).disabled(flow.isBusy)
                if flow.problem != nil { noteLine("به حسابچی وصل نشد") }
            }
        case .wait(let until):
            TimelineView(.periodic(from: .now, by: 1)) { time in
                let minutes = Int((until.timeIntervalSince(time.date) / 60).rounded(.up))
                if minutes > 0 {
                    Message(
                        icon: .symbol("clock"), title: "کمی صبر کن",
                        detail: "تعداد درخواست‌ها زیاد بود. \(minutes) دقیقه دیگر دوباره امتحان کن.".persianDigits)
                } else {
                    Message(icon: .symbol("clock"), title: "حالا دوباره امتحان کن") {
                        Button("ادامه") { flow.start() }.buttonStyle(Pill(color: Theme.primary))
                    }
                }
            }
        case .done:
            ProgressView()
        }
    }

    /// The typed digits, and the rest of an example behind them.
    private var number: some View {
        let typed = Text(flow.digits.persianDigits)
        let rest = Text(String("09123456789".dropFirst(flow.digits.count)).persianDigits)
            .foregroundStyle(.white.opacity(0.3))
        return Text("\(typed)\(rest)")
            .font(Theme.font(19, bold: true)).monospacedDigit()
            .lineLimit(1).minimumScaleFactor(0.6)
            .frame(height: 30)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityLabel(flow.digits.isEmpty ? "شماره موبایل" : flow.digits.persianDigits)
    }

    private var codeBoxes: some View {
        let digits = Array(flow.digits.persianDigits)
        return HStack(spacing: 5) {
            ForEach(0..<5, id: \.self) { index in
                Text(index < digits.count ? String(digits[index]) : " ")
                    .font(Theme.font(16, bold: true))
                    .frame(width: 25, height: 29)
                    .background(Theme.tile, in: .rect(cornerRadius: 8))
                    .overlay {
                        RoundedRectangle(cornerRadius: 8).strokeBorder(
                            isWrong ? Theme.red : index == digits.count ? Theme.primaryLight : .clear, lineWidth: 1.5)
                    }
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(digits.count) رقم از ۵ رقم".persianDigits)
    }

    private var isWrong: Bool { if case .codeWrong = flow.problem { true } else { false } }

    @ViewBuilder private var codeNote: some View {
        switch flow.problem {
        case .codeWrong(let triesLeft): noteLine("کد نادرست است؛ \(triesLeft) بار دیگر".persianDigits)
        case .some: noteLine("به حسابچی وصل نشد")
        case nil:
            TimelineView(.periodic(from: .now, by: 1)) { time in
                let seconds = flow.secondsUntilResend(at: time.date)
                if seconds > 0 {
                    noteLine("ارسال دوباره تا \(seconds) ثانیه دیگر".persianDigits)
                } else {
                    Button { Task { await flow.sendCode() } } label: { noteLine("ارسال دوباره").underline() }
                        .buttonStyle(.plain)
                }
            }
        }
    }
}

private func noteLine(_ text: String) -> Text { Text(text).font(Theme.font(10.5)) }

/// Ten digits, delete and confirm. They keep the order of a phone in every language.
struct Keypad: View {
    let flow: SignInFlow

    var body: some View {
        VStack(spacing: 3) {
            ForEach([1, 4, 7], id: \.self) { first in
                HStack(spacing: 4) { ForEach(first..<first + 3, id: \.self, content: key) }
            }
            HStack(spacing: 4) {
                Button { flow.delete() } label: { Image(systemName: "delete.left") }
                    .accessibilityLabel("پاک‌کردن")
                key(0)
                Button { Task { await flow.confirm() } } label: {
                    if flow.isBusy { ProgressView() } else { Image(systemName: "checkmark") }
                }
                .buttonStyle(Key(color: flow.canConfirm ? Theme.primary : Theme.tile))
                .disabled(!flow.canConfirm)
                .opacity(flow.canConfirm ? 1 : 0.5)
                .accessibilityLabel("تأیید")
            }
        }
        .buttonStyle(Key())
        .environment(\.layoutDirection, .leftToRight)
    }

    private func key(_ digit: Int) -> some View {
        Button(String(digit).persianDigits) { Task { await flow.type(digit) } }
    }

    private struct Key: ButtonStyle {
        var color = Theme.tile

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .font(Theme.font(17, bold: true))
                .lineLimit(1).minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(color, in: .rect(cornerRadius: 10))
                .contentShape(.rect)
                .opacity(configuration.isPressed ? 0.6 : 1)
        }
    }
}
