import SwiftUI

/// W03: hiding the amounts, and signing out.
struct SettingsPage: View {
    let maskedPhone: String?
    @Binding var coversAmounts: Bool
    @Binding var isLeaving: Bool
    let signOut: () -> Void

    var body: some View {
        if isLeaving {
            Message(title: "از حساب خارج می‌شوی؟", detail: "عددهای ذخیره‌شده روی ساعت هم پاک می‌شوند.") {
                Button("خروج", action: signOut).buttonStyle(Pill(color: Theme.red))
                Button("انصراف") { isLeaving = false }.buttonStyle(Pill())
            }
        } else {
            Fitting {
                VStack(spacing: 6) {
                    Toggle("پنهان‌کردن مبلغ‌ها", isOn: $coversAmounts).toggleStyle(Switch()).modifier(Row())
                    if let maskedPhone { account(maskedPhone) }
                    Button("خروج از حساب") { isLeaving = true }.buttonStyle(Pill()).padding(.top, 4)
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    private func account(_ maskedPhone: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("حساب").font(Theme.font(11)).opacity(0.7)
            // Without the two marks, the stars would turn the halves of the number around.
            Text(verbatim: "\u{2066}\(maskedPhone.persianDigits)\u{2069}")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(Row())
        .accessibilityElement(children: .combine)
    }

    private struct Row: ViewModifier {
        func body(content: Content) -> some View {
            content
                .font(Theme.font(13))
                .padding(.horizontal, 10).padding(.vertical, 8)
                .background(Theme.tile, in: .rect(cornerRadius: 12))
        }
    }
}
