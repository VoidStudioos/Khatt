import Foundation
import SwiftUI

/// Defines the three primary document categories unified inside Khatt.
public enum DocumentType: String, CaseIterable, Codable, Identifiable, Sendable {
    case page = "page"         // Notion-style block editor
    case notebook = "notebook" // GoodNotes-style PencilKit notebook & PDF
    case board = "board"       // Freeform-style infinite canvas board

    public var id: String { rawValue }

    public var iconName: String {
        switch self {
        case .page:
            return "doc.text.fill"
        case .notebook:
            return "pencil.and.outline"
        case .board:
            return "square.grid.3x3.topleft.filled"
        }
    }

    public var localizedTitle: String {
        switch self {
        case .page:
            return "Page"
        case .notebook:
            return "Notebook"
        case .board:
            return "Board"
        }
    }

    public var localizedDescription: String {
        switch self {
        case .page:
            return "Block-based document with rich text, to-dos, code, and tables"
        case .notebook:
            return "Handwritten Apple Pencil notebook with templates and PDF annotation"
        case .board:
            return "Infinite 2D canvas with sticky notes, connectors, and drawings"
        }
    }

    public var systemColor: Color {
        switch self {
        case .page:
            return .blue
        case .notebook:
            return .orange
        case .board:
            return .purple
        }
    }
}
