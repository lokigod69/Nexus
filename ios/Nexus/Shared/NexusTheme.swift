import SwiftUI

/// Four curated non-basic worlds mirrored 1:1 from Nexus Web Studio v3.5 (`src/app/globals.css`):
///   1. prism     — Liquid Prism (color-expressionist pastel liquid pour + crystal glass)
///   2. velvet    — Velvet Pour (midnight `#05050A` oil-on-water pastel iridescence + smoked glass)
///   3. x         — X Signal (pure OLED `#000000` X.com timeline craft)
///   4. porcelain — Porcelain Glass (gallery alabaster micro-dot + optical sapphire)
public enum NexusSkin: String, CaseIterable, Identifiable, Codable {
    case prism
    case velvet
    case x
    case porcelain

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .prism: return "Liquid Prism"
        case .velvet: return "Velvet Pour"
        case .x: return "X Signal"
        case .porcelain: return "Porcelain Glass"
        }
    }

    public var shortName: String {
        switch self {
        case .prism: return "Prism"
        case .velvet: return "Velvet"
        case .x: return "X Signal"
        case .porcelain: return "Porcelain"
        }
    }

    public var tagline: String {
        switch self {
        case .prism: return "Pastel acrylic pour · crystal glass"
        case .velvet: return "Midnight oil ribbons · smoked glass"
        case .x: return "Pure OLED #000000 · X timeline"
        case .porcelain: return "Alabaster micro-dot · sapphire"
        }
    }

    public var isDark: Bool {
        self == .velvet || self == .x
    }

    public var isLiquid: Bool {
        self == .prism || self == .velvet
    }

    public var isFloatingGlass: Bool {
        self != .x
    }

    public var colorScheme: ColorScheme {
        isDark ? .dark : .light
    }

    // MARK: - Surface & Line Tokens (1:1 with globals.css)

    public var void: Color {
        switch self {
        case .prism: return Color(hex: 0xF5F4FB)
        case .velvet: return Color(hex: 0x05050A)
        case .x: return Color.black
        case .porcelain: return Color(hex: 0xF2F4F8)
        }
    }

    public var surface: Color {
        switch self {
        case .prism: return Color.white.opacity(0.58)
        case .velvet: return Color(hex: 0x10111D, alpha: 0.56)
        case .x: return Color.black
        case .porcelain: return Color.white.opacity(0.84)
        }
    }

    public var elevated: Color {
        switch self {
        case .prism: return Color.white.opacity(0.82)
        case .velvet: return Color(hex: 0x1A1C2E, alpha: 0.72)
        case .x: return Color(hex: 0x16181C)
        case .porcelain: return Color.white
        }
    }

    public var dusty: Color {
        switch self {
        case .prism: return Color(hex: 0xF4F0FC, alpha: 0.54)
        case .velvet: return Color(hex: 0x0E0F18, alpha: 0.46)
        case .x: return Color(hex: 0x08080A)
        case .porcelain: return Color(hex: 0xECF0F7, alpha: 0.88)
        }
    }

    public var line: Color {
        switch self {
        case .prism: return Color.white.opacity(0.76)
        case .velvet: return Color.white.opacity(0.16)
        case .x: return Color(hex: 0x2F3336)
        case .porcelain: return Color(hex: 0xDCE2EC)
        }
    }

    public var lineStrong: Color {
        switch self {
        case .prism: return Color.white.opacity(0.95)
        case .velvet: return Color.white.opacity(0.30)
        case .x: return Color(hex: 0x3E4144)
        case .porcelain: return Color(hex: 0xC2CCE0)
        }
    }

    public var notchBg: Color {
        switch self {
        case .prism: return Color.white.opacity(0.62)
        case .velvet: return Color.white.opacity(0.14)
        case .x: return Color(hex: 0x202327)
        case .porcelain: return Color(hex: 0xE4EAF3)
        }
    }

    // MARK: - Ink & Accent Tokens

    public var ink: Color {
        switch self {
        case .prism: return Color(hex: 0x0F1222)
        case .velvet: return Color(hex: 0xF7F8FC)
        case .x: return Color(hex: 0xE7E9EA)
        case .porcelain: return Color(hex: 0x131722)
        }
    }

    public var inkSecondary: Color {
        switch self {
        case .prism: return Color(hex: 0x3C425C)
        case .velvet: return Color(hex: 0xBCC2D8)
        case .x: return Color(hex: 0xA8AEB3)
        case .porcelain: return Color(hex: 0x566075)
        }
    }

    public var inkMuted: Color {
        switch self {
        case .prism: return Color(hex: 0x646C8A)
        case .velvet: return Color(hex: 0x848CA8)
        case .x: return Color(hex: 0x71767B)
        case .porcelain: return Color(hex: 0x828DA3)
        }
    }

    public var accent: Color {
        switch self {
        case .prism: return Color(hex: 0x7C3AED)
        case .velvet: return Color(hex: 0x7DF3FF)
        case .x: return Color(hex: 0x1D9BF0)
        case .porcelain: return Color(hex: 0x295CA8)
        }
    }

    public var accentStrong: Color {
        switch self {
        case .prism: return Color(hex: 0x6D28D9)
        case .velvet: return Color(hex: 0xA8F8FF)
        case .x: return Color(hex: 0x1A8CD8)
        case .porcelain: return Color(hex: 0x1E4B8F)
        }
    }

    public var accentInk: Color {
        switch self {
        case .velvet: return Color(hex: 0x07131A)
        default: return Color.white
        }
    }

    public var accentSoft: Color {
        switch self {
        case .prism: return Color(hex: 0x7C3AED, alpha: 0.13)
        case .velvet: return Color(hex: 0xE89BFF, alpha: 0.18)
        case .x: return Color(hex: 0x1D9BF0, alpha: 0.14)
        case .porcelain: return Color(hex: 0x295CA8, alpha: 0.11)
        }
    }

    public var accentGlow: Color {
        switch self {
        case .prism: return Color(hex: 0xA855F7, alpha: 0.24)
        case .velvet: return Color(hex: 0x7DF3FF, alpha: 0.24)
        case .x: return Color(hex: 0x1D9BF0, alpha: 0.22)
        case .porcelain: return Color(hex: 0x295CA8, alpha: 0.16)
        }
    }

    public var danger: Color {
        switch self {
        case .prism: return Color(hex: 0xE11D48)
        case .velvet: return Color(hex: 0xFB7185)
        case .x: return Color(hex: 0xF4212E)
        case .porcelain: return Color(hex: 0xC73E3A)
        }
    }

    public var cardRadius: CGFloat {
        switch self {
        case .prism, .velvet: return 20
        case .x: return 16
        case .porcelain: return 18
        }
    }

    public var ambientShadowColor: Color {
        switch self {
        case .prism: return Color(hex: 0x302060, alpha: 0.18)
        case .velvet: return Color.black.opacity(0.55)
        case .x: return Color.clear
        case .porcelain: return Color(hex: 0x131722, alpha: 0.09)
        }
    }

    /// Top-edge specular catchlight gradient simulating optical VisionOS glass bevels.
    public var specularStroke: LinearGradient {
        switch self {
        case .prism:
            return LinearGradient(
                stops: [
                    .init(color: Color.white.opacity(0.96), location: 0.0),
                    .init(color: Color.white.opacity(0.55), location: 0.45),
                    .init(color: Color(hex: 0x7C3AED, alpha: 0.18), location: 1.0),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .velvet:
            return LinearGradient(
                stops: [
                    .init(color: Color.white.opacity(0.34), location: 0.0),
                    .init(color: Color.white.opacity(0.11), location: 0.48),
                    .init(color: Color(hex: 0x7DF3FF, alpha: 0.22), location: 1.0),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .x:
            return LinearGradient(
                colors: [Color(hex: 0x2F3336), Color(hex: 0x2F3336)],
                startPoint: .top,
                endPoint: .bottom
            )
        case .porcelain:
            return LinearGradient(
                stops: [
                    .init(color: Color.white.opacity(0.96), location: 0.0),
                    .init(color: Color(hex: 0xDCE2EC), location: 0.55),
                    .init(color: Color(hex: 0xC2CCE0, alpha: 0.85), location: 1.0),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    public var swatchColor: Color {
        switch self {
        case .prism: return Color(hex: 0xD8B4FE)
        case .velvet: return Color(hex: 0x6FF7FF)
        case .x: return Color.black
        case .porcelain: return Color(hex: 0x295CA8)
        }
    }

    /// Multi-stop jewel swatch fill matching `src/stores/skinStore.ts`.
    public var swatchStyle: AnyShapeStyle {
        switch self {
        case .prism:
            return AnyShapeStyle(
                AngularGradient(
                    colors: [
                        Color(hex: 0x8CF0FF),
                        Color(hex: 0xD8B4FE),
                        Color(hex: 0xFF99D6),
                        Color(hex: 0xFFB5A7),
                        Color(hex: 0xA8F5E0),
                        Color(hex: 0x8CF0FF),
                    ],
                    center: .center
                )
            )
        case .velvet:
            return AnyShapeStyle(
                RadialGradient(
                    colors: [Color(hex: 0x6FF7FF), Color(hex: 0xC06CFF), Color(hex: 0x0A0A14)],
                    center: UnitPoint(x: 0.3, y: 0.3),
                    startRadius: 1,
                    endRadius: 22
                )
            )
        case .x:
            return AnyShapeStyle(Color.black)
        case .porcelain:
            return AnyShapeStyle(
                LinearGradient(
                    colors: [Color.white, Color(hex: 0xC8DBF6), Color(hex: 0x295CA8)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }
    }

    /// Living pearl emblem matching `StudioHeader.tsx`.
    @ViewBuilder
    public func brandOrb(size: CGFloat = 18) -> some View {
        switch self {
        case .prism:
            Circle()
                .fill(
                    RadialGradient(
                        stops: [
                            .init(color: .white, location: 0.0),
                            .init(color: Color(hex: 0x99F3FF), location: 0.34),
                            .init(color: Color(hex: 0xD8B4FE), location: 0.68),
                            .init(color: Color(hex: 0xFF99D6), location: 1.0),
                        ],
                        center: UnitPoint(x: 0.3, y: 0.28),
                        startRadius: 0,
                        endRadius: size * 0.72
                    )
                )
                .frame(width: size, height: size)
                .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: 0.8))
                .shadow(color: Color(hex: 0xA855F7, alpha: 0.42), radius: 6, y: 2)
        case .velvet:
            Circle()
                .fill(
                    RadialGradient(
                        stops: [
                            .init(color: .white, location: 0.0),
                            .init(color: Color(hex: 0x6FF7FF), location: 0.38),
                            .init(color: Color(hex: 0xC06CFF), location: 0.72),
                            .init(color: Color(hex: 0x24123A), location: 1.0),
                        ],
                        center: UnitPoint(x: 0.3, y: 0.28),
                        startRadius: 0,
                        endRadius: size * 0.72
                    )
                )
                .frame(width: size, height: size)
                .overlay(Circle().stroke(Color.white.opacity(0.45), lineWidth: 0.7))
                .shadow(color: Color(hex: 0x7DF3FF, alpha: 0.55), radius: 8, y: 0)
        case .x:
            Circle()
                .fill(Color.white)
                .frame(width: size * 0.85, height: size * 0.85)
        case .porcelain:
            Circle()
                .fill(Color(hex: 0x295CA8))
                .frame(width: size * 0.88, height: size * 0.88)
                .overlay(Circle().stroke(Color.white.opacity(0.65), lineWidth: 0.7))
                .shadow(color: Color(hex: 0x295CA8, alpha: 0.25), radius: 4, y: 1)
        }
    }

    public func displayFont(size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    /// Back-compatible backdrop entrypoint backed by the 120Hz Metal shader.
    @ViewBuilder
    public var backdropView: some View {
        LiquidPourBackdrop(skin: self)
    }
}

// MARK: - Optical Crystal Glass Card Modifier (Zero-Blur-Thrash 120Hz Compositing)

public struct CrystalSurfaceModifier: ViewModifier {
    let skin: NexusSkin
    let cornerRadius: CGFloat
    let elevated: Bool
    let isDusty: Bool
    let highlightAccent: Bool
    let liveBlur: Bool

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        let fillTint: Color = {
            if isDusty { return skin.dusty }
            if reduceTransparency {
                return skin.isDark ? Color(hex: 0x121320) : Color.white
            }
            switch skin {
            case .prism:
                return elevated ? Color.white.opacity(0.86) : Color.white.opacity(0.68)
            case .velvet:
                return elevated ? Color(hex: 0x181A2C, alpha: 0.80) : Color(hex: 0x111322, alpha: 0.68)
            case .x:
                return elevated ? skin.elevated : Color(hex: 0x06070A)
            case .porcelain:
                return elevated ? Color.white : Color.white.opacity(0.90)
            }
        }()

        content
            .background {
                if skin == .x {
                    shape.fill(fillTint)
                } else if liveBlur && !reduceTransparency {
                    shape
                        .fill(.ultraThinMaterial)
                        .overlay(shape.fill(fillTint.opacity(0.68)))
                } else {
                    // Single-pass GPU-composited translucent crystal glass with overhead gloss sheen
                    // (zero live CAFilter Gaussian blur thrash on scrolling cards -> locked 120Hz & cool phone)
                    ZStack {
                        shape.fill(fillTint)
                        if skin.isLiquid && !reduceTransparency {
                            shape.fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(skin.isDark ? 0.11 : 0.42),
                                        Color.clear,
                                        skin.accent.opacity(skin.isDark ? 0.04 : 0.025),
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        }
                    }
                }
            }
            .overlay {
                if highlightAccent {
                    shape.strokeBorder(skin.accent.opacity(0.78), lineWidth: 1.25)
                } else {
                    shape.strokeBorder(skin.specularStroke, lineWidth: skin == .x ? 0.9 : 1.0)
                }
            }
            .shadow(
                color: skin == .x ? .clear : skin.ambientShadowColor.opacity(0.75),
                radius: elevated ? 12 : 7,
                x: 0,
                y: elevated ? 6 : 3
            )
    }
}

public extension View {
    func crystalSurface(
        skin: NexusSkin,
        cornerRadius: CGFloat? = nil,
        elevated: Bool = false,
        isDusty: Bool = false,
        highlightAccent: Bool = false,
        liveBlur: Bool = false
    ) -> some View {
        modifier(
            CrystalSurfaceModifier(
                skin: skin,
                cornerRadius: cornerRadius ?? skin.cardRadius,
                elevated: elevated,
                isDusty: isDusty,
                highlightAccent: highlightAccent,
                liveBlur: liveBlur
            )
        )
    }
}

// MARK: - Zero-Latency Tactile Press Style (Apple Fluid Interfaces)

public struct TactilePressStyle: ButtonStyle {
    public var pressedScale: CGFloat = 0.97
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(pressedScale: CGFloat = 0.97) {
        self.pressedScale = pressedScale
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? pressedScale : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.easeOut(duration: 0.10), value: configuration.isPressed)
    }
}

// MARK: - Minimalist Source Glyphs (1:1 with SourceGlyph.tsx)

public struct SourceGlyphView: View {
    public enum Kind {
        case x
        case github
        case lexicon
        case web
        case note
    }

    public let kind: Kind
    public var size: CGFloat = 14
    public var color: Color

    public init(kind: Kind, size: CGFloat = 14, color: Color) {
        self.kind = kind
        self.size = size
        self.color = color
    }

    public init(capture: Capture, size: CGFloat = 14, color: Color) {
        self.size = size
        self.color = color
        switch capture.resolvedSourceType {
        case "x": self.kind = .x
        case "github": self.kind = .github
        case "lexicon": self.kind = .lexicon
        case "web": self.kind = .web
        default: self.kind = .note
        }
    }

    public var body: some View {
        switch kind {
        case .x:
            XLogoShape()
                .fill(color, style: FillStyle(eoFill: true))
                .frame(width: size, height: size)
        case .github:
            Image(systemName: "chevron.left.forwardslash.chevron.right")
                .font(.system(size: size * 0.82, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
                .frame(width: size, height: size)
        case .lexicon:
            Image(systemName: "book.pages")
                .font(.system(size: size * 0.88, weight: .medium))
                .foregroundStyle(color)
                .frame(width: size, height: size)
        case .web:
            Image(systemName: "globe")
                .font(.system(size: size * 0.88, weight: .medium))
                .foregroundStyle(color)
                .frame(width: size, height: size)
        case .note:
            Circle()
                .fill(color)
                .frame(width: size * 0.44, height: size * 0.44)
                .frame(width: size, height: size)
        }
    }
}

/// Crisp vector `𝕏` glyph matching `SourceGlyph.tsx` (`viewBox 0 0 16 16`).
private struct XLogoShape: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 16.0
        let sy = rect.height / 16.0
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }

        var path = Path()
        // Outer X silhouette (even-odd cut for inner diagonal stroke)
        path.move(to: pt(9.4, 6.8))
        path.addLine(to: pt(14.5, 1.0))
        path.addLine(to: pt(13.3, 1.0))
        path.addLine(to: pt(8.9, 6.0))
        path.addLine(to: pt(5.4, 1.0))
        path.addLine(to: pt(1.2, 1.0))
        path.addLine(to: pt(6.5, 8.7))
        path.addLine(to: pt(1.2, 15.0))
        path.addLine(to: pt(2.4, 15.0))
        path.addLine(to: pt(7.1, 9.6))
        path.addLine(to: pt(10.8, 15.0))
        path.addLine(to: pt(15.0, 15.0))
        path.closeSubpath()

        // Inner hollow diagonal ribbon
        path.move(to: pt(2.8, 1.9))
        path.addLine(to: pt(4.7, 1.9))
        path.addLine(to: pt(13.3, 14.1))
        path.addLine(to: pt(11.4, 14.1))
        path.closeSubpath()

        return path
    }
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }

    static func languageDotColor(_ language: String) -> Color {
        switch language {
        case "Rust": return Color(hex: 0xDEA584)
        case "TypeScript": return Color(hex: 0x3178C6)
        case "JavaScript": return Color(hex: 0xF1E05A)
        case "Swift": return Color(hex: 0xF05138)
        case "Python": return Color(hex: 0x3572A5)
        case "Go": return Color(hex: 0x00ADD8)
        case "GLSL", "Metal": return Color(hex: 0x5686A5)
        default: return Color(hex: 0x1D9BF0)
        }
    }
}
