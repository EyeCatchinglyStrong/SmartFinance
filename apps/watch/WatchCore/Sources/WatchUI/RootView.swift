import SwiftUI
import WatchCore

/// The whole app: the sign-in, or three pages.
public struct RootView: View {
    private let session: Session
    private let store: MonthStore
    @Environment(\.scenePhase) private var phase

    public init(session: Session, store: MonthStore) {
        self.session = session
        self.store = store
    }

    public var body: some View {
        Group {
            if store.screen == .signIn {
                SignIn(session: session) { await store.refresh() }
            } else {
                Pages(store: store)
            }
        }
        .foregroundStyle(.white)
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.locale, Locale(identifier: "fa"))
        .onChange(of: phase, initial: true) {
            if phase == .active { Task { await store.refresh() } }
        }
    }
}

/// Starts over every time it appears.
private struct SignIn: View {
    @State private var flow: SignInFlow
    let onSignedIn: () async -> Void

    init(session: Session, onSignedIn: @escaping () async -> Void) {
        _flow = State(initialValue: SignInFlow(session: session))
        self.onSignedIn = onSignedIn
    }

    var body: some View {
        NavigationStack {
            SignInPage(flow: flow)
                .navigationTitle(title)
                .pageBackground()
        }
        .onChange(of: flow.step) {
            if flow.step == .done { Task { await onSignedIn() } }
        }
    }

    private var title: String {
        switch flow.step {
        case .phone: "شماره موبایل"
        case .code, .expired: "کد پیامک"
        case .welcome, .wait, .done: "حسابچی"
        }
    }
}

private struct Pages: View {
    let store: MonthStore
    @AppStorage("coversAmounts") private var coversAmounts = false
    @State private var isUncovered = false
    @State private var isLeaving = false
    @Environment(\.scenePhase) private var phase

    var body: some View {
        NavigationStack {
            TabView {
                if case .month(let summary, let receivedAt, let isOld) = store.screen {
                    guarded {
                        MonthPage(summary: summary, note: isOld ? ageNote(receivedAt, now: Date()) : nil, refresh: refresh)
                    }
                    .navigationTitle("خرج‌های \(summary.month.name)")
                    .pageBackground()
                    if !summary.spending.all.isEmpty {
                        guarded { CategoriesPage(summary: summary) }
                            .navigationTitle("دسته‌ها")
                            .pageBackground()
                    }
                } else {
                    NothingToShow(screen: store.screen, retry: refresh)
                        .navigationTitle("حسابچی")
                        .pageBackground()
                }
                Guarded(isCovered: false, uncover: {}) {
                    SettingsPage(maskedPhone: store.maskedPhone, coversAmounts: $coversAmounts, isLeaving: $isLeaving) {
                        Task { await store.signOut() }
                    }
                }
                .navigationTitle(isLeaving ? "خروج" : "تنظیمات")
                .pageBackground()
            }
            .verticalPages()
        }
        .onChange(of: phase) {
            if phase != .active {
                isUncovered = false
                isLeaving = false
            }
        }
    }

    private func guarded<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        Guarded(isCovered: coversAmounts && !isUncovered, uncover: { isUncovered = true }, content: content)
    }

    private func refresh() { Task { await store.refresh(force: true) } }
}

/// Takes the numbers off the screen while the wrist is down, and until a tap if they are to be
/// covered. What is hidden is not drawn at all.
struct Guarded<Content: View>: View {
    let isCovered: Bool
    let uncover: () -> Void
    @ViewBuilder let content: Content
    @Environment(\.isLuminanceReduced) private var isDimmed

    var body: some View {
        if isDimmed {
            Message(icon: .wallet, title: "حسابچی").opacity(0.5)
        } else if isCovered {
            Button(action: uncover) {
                Message(icon: .symbol("eye.slash"), title: "مبلغ‌ها پنهان است", detail: "برای دیدن، روی صفحه بزن").contentShape(.rect)
            }
            .buttonStyle(.plain)
        } else {
            content
        }
    }
}

/// W03: why there is no month, and what helps.
struct NothingToShow: View {
    let screen: MonthStore.Screen
    let retry: () -> Void

    var body: some View {
        switch screen {
        case .problem(.noData):
            Message(icon: .symbol("icloud.and.arrow.up"), title: "هنوز عددی نرسیده", detail: "در گوشی، از تنظیمات، «همگام‌سازی ابری» را روشن کن.") {
                Button("دوباره ببین", action: retry).buttonStyle(Pill())
            }
        case .problem(let problem):
            Message(
                icon: .symbol("wifi.slash"), title: "به حسابچی وصل نشد",
                detail: problem == .offline ? "اتصال اینترنت ساعت را بررسی کن." : "کمی بعد دوباره امتحان کن."
            ) {
                Button("تلاش دوباره", action: retry).buttonStyle(Pill(color: Theme.primary))
            }
        case .signIn, .loading, .month:
            ProgressView()
        }
    }
}

extension View {
    fileprivate func pageBackground() -> some View {
        #if os(watchOS)
        containerBackground(Theme.dark, for: .tabView).containerBackground(Theme.dark, for: .navigation)
        #else
        background(Theme.dark)
        #endif
    }

    fileprivate func verticalPages() -> some View {
        #if os(watchOS)
        tabViewStyle(.verticalPage)
        #else
        self
        #endif
    }
}
