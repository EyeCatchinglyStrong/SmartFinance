import CoreText
import SwiftUI

/// The tokens of Calm money v2 that the watch uses (`docs/design-system/screens/_v2.css`).
enum Theme {
    static let dark = Color(hex: 0x141826)
    static let primary = Color(hex: 0x4F46E5)
    static let primaryLight = Color(hex: 0x6D5BF0)
    static let red = Color(hex: 0xE5484D)
    static let amber = Color(hex: 0xF59E0B)
    static let tile = Color.white.opacity(0.14)
    /// Orange, teal, pink, slate: the three largest categories and the rest.
    static let categories = [0xF97316, 0x0E9AA7, 0xDB2777, 0x64748B].map(Color.init(hex:))

    /// Grows and shrinks with the text size that is set on the watch.
    static func font(_ size: CGFloat, bold: Bool = false) -> Font {
        _ = registerFonts
        return .custom(bold ? "IBMPlexSansArabic-Bold" : "IBMPlexSansArabic-Regular", size: size, relativeTo: .body)
    }

    private static let registerFonts: Void = {
        let fonts = Bundle.module.urls(forResourcesWithExtension: "ttf", subdirectory: "Fonts") ?? []
        for font in fonts { CTFontManagerRegisterFontsForURL(font as CFURL, .process, nil) }
    }()
}

extension Color {
    fileprivate init(hex: Int) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

/// The wide button of the mockups.
struct Pill: ButtonStyle {
    var color = Theme.tile

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.font(13, bold: true))
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(color, in: .capsule)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

/// The switch of the mockups.
struct Switch: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack {
                configuration.label
                Spacer(minLength: 4)
                Capsule().fill(configuration.isOn ? Theme.primary : Theme.tile).frame(width: 42, height: 24)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) { Circle().fill(.white).padding(3) }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}

/// The wallet of the mockups, on 24 x 24 points. SF Symbols has one from watchOS 11 only.
struct Wallet: Shape {
    var layoutDirectionBehavior: LayoutDirectionBehavior { .fixed }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        func move(_ x: Int, _ y: Int) { path.move(to: CGPoint(x: x, y: y)) }
        func line(_ x: Int, _ y: Int) { path.addLine(to: CGPoint(x: x, y: y)) }
        func corner(_ x: Int, _ y: Int, to endX: Int, _ endY: Int) {
            path.addArc(tangent1End: CGPoint(x: x, y: y), tangent2End: CGPoint(x: endX, y: endY), radius: 2)
        }
        move(20, 12); line(20, 8); line(6, 8); corner(4, 8, to: 4, 6); corner(4, 4, to: 6, 4); line(18, 4); line(18, 8)
        move(4, 6); line(4, 18); corner(4, 20, to: 6, 20); line(20, 20); line(20, 16)
        move(18, 12); corner(16, 12, to: 16, 14); corner(16, 16, to: 18, 16); line(22, 16); line(22, 12)
        path.closeSubpath()
        return path.applying(CGAffineTransform(scaleX: rect.width / 24, y: rect.height / 24))
    }
}

/// Scrolls only where the content does not fit: on a small watch, or with large text.
struct Fitting<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .vertical) {
            content.fixedSize(horizontal: false, vertical: true)
            ScrollView { content }
        }
    }
}

/// An icon, a sentence or two, and what can be done about it, in the middle of the screen.
struct Message<Actions: View>: View {
    enum Icon {
        case wallet
        case symbol(String)
    }

    var icon: Icon?
    var title: String?
    var detail: String?
    @ViewBuilder var actions: Actions

    var body: some View {
        Fitting {
            VStack(spacing: 7) {
                Group {
                    switch icon {
                    case .wallet: Wallet().stroke(style: StrokeStyle(lineWidth: 1.7, lineCap: .round, lineJoin: .round))
                    case .symbol(let name): Image(systemName: name).font(.system(size: 20))
                    case nil: EmptyView()
                    }
                }
                .frame(width: 22, height: 22)
                .accessibilityHidden(true)
                if let title { Text(title).font(Theme.font(15, bold: true)) }
                if let detail { Text(detail).font(Theme.font(12)).opacity(0.8) }
                actions
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

extension Message where Actions == EmptyView {
    init(icon: Icon? = nil, title: String? = nil, detail: String? = nil) {
        self.init(icon: icon, title: title, detail: detail) {}
    }
}
