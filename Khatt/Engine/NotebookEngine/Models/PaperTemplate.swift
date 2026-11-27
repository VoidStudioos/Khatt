import Foundation
import SwiftUI

/// Paper background templates supported across Khatt notebooks.
public enum PaperTemplate: String, CaseIterable, Codable, Identifiable, Sendable {
    case lined = "lined"   // Ruled horizontal lines
    case grid = "grid"     // Graph / square grid
    case dot = "dot"       // Bullet journal dot matrix
    case blank = "blank"   // Plain unlined paper

    public var id: String { rawValue }

    public var localizedTitle: String {
        switch self {
        case .lined: return "Lined / Ruled"
        case .grid: return "Grid / Graph"
        case .dot: return "Dot Matrix"
        case .blank: return "Blank / Plain"
        }
    }

    public var iconName: String {
        switch self {
        case .lined: return "line.3.horizontal"
        case .grid: return "squareshape.split.3x3"
        case .dot: return "circle.grid.3x3.fill"
        case .blank: return "square"
        }
    }

    public var lineSpacing: CGFloat {
        switch self {
        case .lined: return 28
        case .grid: return 24
        case .dot: return 24
        case .blank: return 0
        }
    }
}
