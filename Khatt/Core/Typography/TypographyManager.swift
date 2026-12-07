import Foundation
import SwiftUI

/// Supported font families in Khatt, supporting both Latin (SF Pro) and Persian (SF Arabic, Vazirmatn, Shabnam).
public enum AppFontFamily: String, CaseIterable, Identifiable, Codable, Sendable {
    case system = "system"
    case vazirmatn = "vazirmatn"
    case shabnam = "shabnam"

    public var id: String { rawValue }

    public var localizedName: String {
        switch self {
        case .system:
            return "System (SF Arabic / SF Pro)"
        case .vazirmatn:
            return "Vazirmatn (وزیرمتن)"
        case .shabnam:
            return "Shabnam (شبنم)"
        }
    }

    public var postScriptNamePrefix: String? {
        switch self {
        case .system:
            return nil
        case .vazirmatn:
            return "Vazirmatn"
        case .shabnam:
            return "Shabnam"
        }
    }
}

/// Observable manager for dynamic typography and font family selection.
@MainActor
@Observable
public final class TypographyManager {
    public static let shared = TypographyManager()

    public var currentFontFamily: AppFontFamily {
        didSet {
            UserDefaults.standard.set(currentFontFamily.rawValue, forKey: Keys.selectedFontFamily)
        }
    }

    private enum Keys {
        static let selectedFontFamily = "khatt_selected_font_family"
    }

    public init() {
        if let saved = UserDefaults.standard.string(forKey: Keys.selectedFontFamily),
           let family = AppFontFamily(rawValue: saved) {
            self.currentFontFamily = family
        } else {
            self.currentFontFamily = .system
        }
    }

    /// Resolves dynamic font with scaling support.
    public func dynamicFont(
        for style: Font.TextStyle,
        weight: Font.Weight = .regular,
        overrideFamily: AppFontFamily? = nil
    ) -> Font {
        let family = overrideFamily ?? currentFontFamily

        switch family {
        case .system:
            return .system(style, design: .default).weight(weight)
        case .vazirmatn, .shabnam:
            let fontName = resolveCustomFontName(family: family, weight: weight)
            let baseSize = defaultPointSize(for: style)
            // Use custom with relativeTo style to ensure full Dynamic Type accessibility compliance
            return .custom(fontName, size: baseSize, relativeTo: style).weight(weight)
        }
    }

    private func resolveCustomFontName(family: AppFontFamily, weight: Font.Weight) -> String {
        guard let prefix = family.postScriptNamePrefix else {
            return "SFPro"
        }
        let weightSuffix: String
        switch weight {
        case .bold, .heavy, .black:
            weightSuffix = "-Bold"
        case .medium, .semibold:
            weightSuffix = "-Medium"
        case .light, .ultraLight, .thin:
            weightSuffix = "-Light"
        default:
            weightSuffix = "-Regular"
        }
        return "\(prefix)\(weightSuffix)"
    }

    private func defaultPointSize(for style: Font.TextStyle) -> CGFloat {
        switch style {
        case .largeTitle: return 34
        case .title: return 28
        case .title2: return 22
        case .title3: return 20
        case .headline: return 17
        case .body: return 17
        case .callout: return 16
        case .subheadline: return 15
        case .footnote: return 13
        case .caption: return 12
        case .caption2: return 11
        @unknown default: return 17
        }
    }
}

// MARK: - SwiftUI View Helpers
public extension View {
    @MainActor
    func khattFont(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> some View {
        self.font(TypographyManager.shared.dynamicFont(for: style, weight: weight))
    }
}
