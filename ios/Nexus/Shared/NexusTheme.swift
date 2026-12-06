import SwiftUI

/// Four curated non-basic worlds mirrored 1:1 from Nexus Web Studio v3.5:
///   1. prism     — Liquid Prism (color-expressionist pastel liquid pour + crystal glass)
///   2. velvet    — Velvet Pour (midnight oil-on-water pastel iridescence + smoked glass)
///   3. x         — X Signal (pure OLED #000000 X.com timeline craft)
///   4. porcelain — Porcelain Glass (gallery alabaster + optical sapphire)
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

    public var isDark: Bool {
        self == .velvet || self == .x
    }

    public var colorScheme: ColorScheme {
        isDark ? .dark : .light
    }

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
        case .prism: return Color.white.opacity(0.68)
        case .velvet: return Color(hex: 0x10111D, alpha: 0.62)
        case .x: return Color.black
        case .porcelain: return Color.white.opacity(0.86)
        }
    }

    public var elevated: Color {
        switch self {
        case .prism: return Color.white.opacity(0.86)
        case .velvet: return Color(hex: 0x1A1C2E, alpha: 0.78)
        case .x: return Color(hex: 0x16181C)
        case .porcelain: return Color.white
        }
    }

    public var line: Color {
        switch self {
        case .prism: return Color.white.opacity(0.85)
        case .velvet: return Color.white.opacity(0.16)
        case .x: return Color(hex: 0x2F3336)
        case .porcelain: return Color(hex: 0xDCE2EC)
        }
    }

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

    public var accentInk: Color {
        switch self {
        case .velvet: return Color(hex: 0x07131A)
        default: return Color.white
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

    /// Ambient liquid expressionist gradient behind crystal glass in SwiftUI
    @ViewBuilder
    public var backdropView: some View {
        switch self {
        case .prism:
            ZStack {
                Color(hex: 0xF7F6FC)
                RadialGradient(colors: [Color(hex: 0x8CF0FF, alpha: 0.65), .clear], center: .topLeading, startRadius: 10, endRadius: 360)
                RadialGradient(colors: [Color(hex: 0xD8B4FE, alpha: 0.65), .clear], center: .topTrailing, startRadius: 10, endRadius: 340)
                RadialGradient(colors: [Color(hex: 0xFFB5A7, alpha: 0.55), .clear], center: .bottomTrailing, startRadius: 10, endRadius: 360)
                RadialGradient(colors: [Color(hex: 0xFF99D6, alpha: 0.45), .clear], center: .bottomLeading, startRadius: 10, endRadius: 340)
            }
            .ignoresSafeArea()
        case .velvet:
            ZStack {
                Color(hex: 0x05050A)
                RadialGradient(colors: [Color(hex: 0x6FF7FF, alpha: 0.34), .clear], center: .topTrailing, startRadius: 10, endRadius: 320)
                RadialGradient(colors: [Color(hex: 0xE89BFF, alpha: 0.36), .clear], center: .topLeading, startRadius: 10, endRadius: 320)
                RadialGradient(colors: [Color(hex: 0xFFA48E, alpha: 0.24), .clear], center: .bottom, startRadius: 10, endRadius: 340)
            }
            .ignoresSafeArea()
        case .x:
            Color.black.ignoresSafeArea()
        case .porcelain:
            Color(hex: 0xF2F4F8).ignoresSafeArea()
        }
    }

    public func displayFont(size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
