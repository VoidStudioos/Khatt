import SwiftUI

/// Defines the canonical Paper (Light) and Ink (Dark) visual design system for Khatt.
public enum KhattTheme {
    // MARK: - Radius Constants
    public static let radiusSmall: CGFloat = 8
    public static let radiusCard: CGFloat = 14
    public static let radiusElevated: CGFloat = 22

    // MARK: - Pen Colors (Exclusively for Apple Pencil & Ink Palettes)
    public enum PenColor: String, CaseIterable, Identifiable, Sendable {
        case black = "black"
        case inkBlue = "inkBlue"
        case red = "red"
        case green = "green"
        case highlighter = "highlighter"

        public var id: String { rawValue }

        public var color: Color {
            switch self {
            case .black: return Color(hex: "#14161A")
            case .inkBlue: return Color(hex: "#3B5BDB")
            case .red: return Color(hex: "#D6453D")
            case .green: return Color(hex: "#2F9E44")
            case .highlighter: return Color(hex: "#FFD43B")
            }
        }

        public var uiColor: UIColor {
            UIColor(color)
        }
    }
}

// MARK: - Dynamic Semantic Color Extensions
public extension Color {
    static func khattDynamic(lightHex: String, darkHex: String) -> Color {
        Color(uiColor: UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark
                ? UIColor(hex: darkHex)
                : UIColor(hex: lightHex)
        })
    }

    static var khattBackground: Color {
        khattDynamic(lightHex: "#FBFAF7", darkHex: "#0E1013")
    }

    static var khattSurface: Color {
        khattDynamic(lightHex: "#F3F1EC", darkHex: "#16191E")
    }

    static var khattElevated: Color {
        khattDynamic(lightHex: "#FFFFFF", darkHex: "#1D2128")
    }

    static var khattTextPrimary: Color {
        khattDynamic(lightHex: "#14161A", darkHex: "#ECEEF2")
    }

    static var khattTextSecondary: Color {
        khattDynamic(lightHex: "#5F6673", darkHex: "#9AA1AD")
    }

    static var khattDivider: Color {
        khattDynamic(lightHex: "#E4E1DA", darkHex: "#262B33")
    }

    static var khattAccent: Color {
        khattDynamic(lightHex: "#3B5BDB", darkHex: "#7C93FF")
    }

    static var khattError: Color {
        khattDynamic(lightHex: "#D6453D", darkHex: "#FF7A70")
    }
}

// MARK: - Hex Color Helper
public extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

public extension UIColor {
    convenience init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }

        self.init(
            red: CGFloat(r) / 255,
            green: CGFloat(g) / 255,
            blue: CGFloat(b) / 255,
            alpha: CGFloat(a) / 255
        )
    }
}
