import Foundation
import SwiftUI

/// Element types supported on Khatt's Freeform-style infinite canvas board.
public enum CanvasNodeType: String, CaseIterable, Codable, Identifiable, Sendable {
    case sticky = "sticky"
    case text = "text"
    case image = "image"
    case ink = "ink"
    case shape = "shape"
    case link = "link"

    public var id: String { rawValue }

    public var localizedTitle: String {
        switch self {
        case .sticky: return "Sticky"
        case .text: return "Text"
        case .image: return "Image"
        case .ink: return "Pen"
        case .shape: return "Shape"
        case .link: return "Link"
        }
    }

    public var iconName: String {
        switch self {
        case .sticky: return "note.text"
        case .text: return "textformat"
        case .image: return "photo"
        case .ink: return "pencil.tip"
        case .shape: return "square.on.circle"
        case .link: return "link"
        }
    }

    public var defaultSize: CGSize {
        switch self {
        case .sticky: return CGSize(width: 210, height: 190)
        case .text: return CGSize(width: 240, height: 160)
        case .image: return CGSize(width: 260, height: 220)
        case .ink: return CGSize(width: 300, height: 220)
        case .shape: return CGSize(width: 170, height: 140)
        case .link: return CGSize(width: 250, height: 110)
        }
    }
}

/// Geometric shape variants for `.shape` nodes.
public enum CanvasShapeKind: String, CaseIterable, Codable, Identifiable, Sendable {
    case roundedRectangle = "roundedRectangle"
    case rectangle = "rectangle"
    case circle = "circle"
    case diamond = "diamond"

    public var id: String { rawValue }

    public var localizedTitle: String {
        switch self {
        case .roundedRectangle: return "Rounded Box"
        case .rectangle: return "Rectangle"
        case .circle: return "Circle"
        case .diamond: return "Diamond"
        }
    }
}

/// Active interaction tool in the bottom floating board palette.
public enum BoardToolType: String, CaseIterable, Identifiable, Sendable {
    case select = "Select"
    case sticky = "Sticky"
    case text = "Text"
    case image = "Image"
    case pen = "Pen"
    case shape = "Shape"
    case link = "Link"

    public var id: String { rawValue }

    public var nodeType: CanvasNodeType? {
        switch self {
        case .select: return nil
        case .sticky: return .sticky
        case .text: return .text
        case .image: return .image
        case .pen: return .ink
        case .shape: return .shape
        case .link: return .link
        }
    }
}
