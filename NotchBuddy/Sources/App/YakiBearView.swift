import SwiftUI

// MARK: - YakiBearView
// yAkI's own bear, drawn from scratch with plain SwiftUI shapes: round ears,
// a warm face, a smile, and dark Neo-style sunglasses with a soft green glint.
// It wears a Christmas hat in December (1–26). No images, no sounds.
// SwiftUI only: it compiles on its own (see scripts/render-yaki-card.sh).

struct YakiBearView: View {
    var size: CGFloat = 44
    /// Glint on the lenses breathes slowly. Off when the Mac asks to reduce motion.
    var animated: Bool = true
    var hat: Bool = YakiBearView.isHatSeason(Date())

    @State private var glow = false

    static func isHatSeason(_ date: Date, calendar: Calendar = .current) -> Bool {
        let c = calendar.dateComponents([.month, .day], from: date)
        return c.month == 12 && (c.day ?? 0) <= 26
    }

    // Palette (plain RGB so the view needs nothing else from the app)
    private static func rgb(_ r: Double, _ g: Double, _ b: Double) -> Color {
        Color(red: r / 255, green: g / 255, blue: b / 255)
    }
    private let fur       = rgb(176, 122, 74)
    private let furDark   = rgb(146, 98, 56)
    private let earInside = rgb(232, 191, 150)
    private let muzzle    = rgb(240, 214, 178)
    private let nose      = rgb(58, 38, 24)
    private let lensDark  = rgb(10, 15, 12)
    private let lensGreen = rgb(16, 46, 28)
    private let glint     = rgb(110, 231, 160)
    private let hatRed    = rgb(214, 58, 58)
    private let hatWhite  = rgb(248, 246, 240)

    var body: some View {
        let s = size
        let cx = s * 0.5, cy = s * 0.6
        ZStack {
            // Ears
            ForEach([-1.0, 1.0], id: \.self) { side in
                Circle().fill(furDark)
                    .frame(width: s * 0.24, height: s * 0.24)
                    .position(x: cx + side * s * 0.25, y: cy - s * 0.25)
                Circle().fill(earInside)
                    .frame(width: s * 0.12, height: s * 0.12)
                    .position(x: cx + side * s * 0.25, y: cy - s * 0.25)
            }

            // Head
            Circle().fill(fur)
                .frame(width: s * 0.64, height: s * 0.64)
                .position(x: cx, y: cy)

            // Christmas hat
            if hat {
                Path { p in
                    p.move(to: CGPoint(x: cx - s * 0.22, y: cy - s * 0.27))
                    p.addQuadCurve(to: CGPoint(x: cx + s * 0.30, y: cy - s * 0.50),
                                   control: CGPoint(x: cx - s * 0.04, y: cy - s * 0.58))
                    p.addQuadCurve(to: CGPoint(x: cx + s * 0.22, y: cy - s * 0.27),
                                   control: CGPoint(x: cx + s * 0.16, y: cy - s * 0.40))
                    p.closeSubpath()
                }
                .fill(hatRed)
                Capsule().fill(hatWhite)
                    .frame(width: s * 0.52, height: s * 0.11)
                    .position(x: cx, y: cy - s * 0.27)
                Circle().fill(hatWhite)
                    .frame(width: s * 0.12, height: s * 0.12)
                    .position(x: cx + s * 0.30, y: cy - s * 0.50)
            }

            // Muzzle, nose, smile
            Ellipse().fill(muzzle)
                .frame(width: s * 0.32, height: s * 0.23)
                .position(x: cx, y: cy + s * 0.14)
            Ellipse().fill(nose)
                .frame(width: s * 0.10, height: s * 0.07)
                .position(x: cx, y: cy + s * 0.08)
            Path { p in
                p.move(to: CGPoint(x: cx - s * 0.08, y: cy + s * 0.15))
                p.addQuadCurve(to: CGPoint(x: cx + s * 0.08, y: cy + s * 0.15),
                               control: CGPoint(x: cx, y: cy + s * 0.23))
            }
            .stroke(nose, style: StrokeStyle(lineWidth: max(1, s * 0.035), lineCap: .round))

            // Neo-style sunglasses: two dark lenses, a bridge, a soft green glint
            Capsule().fill(lensDark)
                .frame(width: s * 0.07, height: s * 0.025)
                .position(x: cx, y: cy - s * 0.08)
            ForEach([-1.0, 1.0], id: \.self) { side in
                RoundedRectangle(cornerRadius: s * 0.045, style: .continuous)
                    .fill(LinearGradient(colors: [lensDark, lensGreen],
                                         startPoint: .top, endPoint: .bottom))
                    .overlay(
                        RoundedRectangle(cornerRadius: s * 0.045, style: .continuous)
                            .stroke(glint.opacity(0.35), lineWidth: max(0.5, s * 0.012))
                    )
                    .frame(width: s * 0.23, height: s * 0.13)
                    .position(x: cx + side * s * 0.125, y: cy - s * 0.06)
                Capsule().fill(glint)
                    .frame(width: s * 0.09, height: s * 0.022)
                    .rotationEffect(.degrees(-18))
                    .opacity(animated ? (glow ? 0.8 : 0.35) : 0.6)
                    .position(x: cx + side * s * 0.125 - s * 0.03, y: cy - s * 0.085)
            }
        }
        .frame(width: s, height: s)
        .onAppear {
            guard animated else { return }
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { glow = true }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - YakiAvisoCard
// The bear plus the tower notice in three calm lines: title, subtitle, headline.
// With no usable notice (missing, broken, stale, too big) it says only
// "Hoy no tengo noticias". Light text on a dark background, 12 pt or more.

struct YakiAvisoCard: View {
    let aviso: YakiAviso?
    var bearSize: CGFloat = 40

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let textMain  = Color(red: 0.96, green: 0.965, blue: 0.97)
    private static let textSoft  = Color(red: 0.79, green: 0.80, blue: 0.83)
    private static let textGreen = Color(red: 0.56, green: 0.94, blue: 0.71)
    private static let cardFill  = Color(red: 0.055, green: 0.08, blue: 0.07)

    var body: some View {
        HStack(alignment: .center, spacing: bearSize < 36 ? 8 : 10) {
            YakiBearView(size: bearSize, animated: !reduceMotion)
            VStack(alignment: .leading, spacing: 2) {
                if let a = aviso {
                    Text(a.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Self.textMain)
                    Text(a.subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(Self.textSoft)
                    Text(a.headline)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Self.textGreen)
                } else {
                    Text(YakiAviso.fallbackText)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Self.textSoft)
                }
            }
            .lineLimit(1)
            .truncationMode(.tail)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, bearSize < 36 ? 8 : 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Self.cardFill)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Self.textGreen.opacity(0.22), lineWidth: 1)
                )
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(YakiAviso.accessibilityText(for: aviso))
    }
}
