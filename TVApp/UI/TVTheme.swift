import SwiftUI
import KickUnblockCore

extension Color {
    init(hex: String) {
        let c = HexColor.rgb(hex) ?? (0, 0, 0)
        self.init(.sRGB, red: c.r, green: c.g, blue: c.b, opacity: 1)
    }
}

extension ShapeStyle where Self == Color {
    static var kuPrimary: Color { Color(hex: TextToken.primary.hex) }
    static var kuSecondary: Color { Color(hex: TextToken.secondary.hex) }
    static var kuTertiary: Color { Color(hex: TextToken.tertiary.hex) }
    static var kuAccent: Color { Color(hex: BrandMark.green) }
    static var kuBackground: Color { Color(hex: BrandMark.carbonBottom) }
}

func readableNameColor(_ hex: String?) -> Color? {
    hex.map { Color(hex: Contrast.readableOnDark($0)) }
}

struct LiveBadge: View {
    var viewers: Int?
    var body: some View {
        HStack(spacing: 8) {
            Text("LIVE").font(.caption2.weight(.heavy)).foregroundStyle(.black)
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background(Color.kuAccent, in: RoundedRectangle(cornerRadius: 6))
            if let viewers {
                Text(DisplayFormat.compactCount(viewers)).font(.caption2.weight(.semibold))
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 6))
            }
        }
    }
}

struct RemoteImage: View {
    let url: URL?
    var placeholder = "play.rectangle"
    var body: some View {
        AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.2))) { phase in
            switch phase {
            case .success(let image): image.resizable().scaledToFill()
            default:
                ZStack {
                    Color.white.opacity(0.06)
                    Image(systemName: placeholder).font(.largeTitle).foregroundStyle(.kuTertiary)
                }
            }
        }
    }
}

struct Avatar: View {
    let url: URL?
    var size: CGFloat = 60
    var body: some View {
        RemoteImage(url: url, placeholder: "person.fill")
            .frame(width: size, height: size)
            .clipShape(Circle())
    }
}

struct StatusMessage: View {
    let systemImage: String
    let text: String
    var retry: (() -> Void)?
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: systemImage).font(.system(size: 64)).foregroundStyle(.kuSecondary)
            Text(text).font(.headline).multilineTextAlignment(.center).foregroundStyle(.kuSecondary)
            if let retry { Button("Try again", action: retry) }
        }
        .frame(maxWidth: 900)
        .padding(60)
        .frame(maxWidth: .infinity)
    }
}

enum TVFormat {
    static func clock(_ seconds: Double) -> String {
        let s = max(0, Int(seconds.rounded()))
        let h = s / 3600, m = s / 60 % 60, sec = s % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%d:%02d", m, sec)
    }
}
