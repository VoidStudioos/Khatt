import Foundation

/// The 8 core block types supported in Khatt's Notion-style editor.
public enum BlockType: String, CaseIterable, Codable, Identifiable, Sendable {
    case text = "text"
    case heading1 = "heading1"
    case heading2 = "heading2"
    case heading3 = "heading3"
    case todo = "todo"
    case table = "table"
    case code = "code"
    case image = "image"
    case toggle = "toggle"
    case link = "link"

    public var id: String { rawValue }

    public var iconName: String {
        switch self {
        case .text: return "paragraph"
        case .heading1: return "textformat.size.larger"
        case .heading2: return "textformat.size"
        case .heading3: return "textformat.size.smaller"
        case .todo: return "checkmark.square"
        case .table: return "tablecells"
        case .code: return "chevron.left.forwardslash.chevron.right"
        case .image: return "photo"
        case .toggle: return "chevron.right.circle"
        case .link: return "link"
        }
    }

    public var localizedTitle: String {
        switch self {
        case .text: return "Text"
        case .heading1: return "Heading 1"
        case .heading2: return "Heading 2"
        case .heading3: return "Heading 3"
        case .todo: return "To-do List"
        case .table: return "Table"
        case .code: return "Code Block"
        case .image: return "Image"
        case .toggle: return "Toggle List"
        case .link: return "Web / Note Link"
        }
    }

    public var placeholder: String {
        switch self {
        case .text: return "Type '/' for commands..."
        case .heading1: return "Heading 1..."
        case .heading2: return "Heading 2..."
        case .heading3: return "Heading 3..."
        case .todo: return "To-do item..."
        case .table: return "Table"
        case .code: return "// Enter code here..."
        case .image: return "Add image..."
        case .toggle: return "Toggle title..."
        case .link: return "Paste URL or link..."
        }
    }

    public var commandKeywords: [String] {
        switch self {
        case .text: return ["text", "p", "paragraph", "متن"]
        case .heading1: return ["h1", "heading1", "header1", "تیتر۱"]
        case .heading2: return ["h2", "heading2", "header2", "تیتر۲"]
        case .heading3: return ["h3", "heading3", "header3", "تیتر۳"]
        case .todo: return ["todo", "task", "check", "چک‌لیست", "وظیفه"]
        case .table: return ["table", "grid", "جدول"]
        case .code: return ["code", "snippet", "کد"]
        case .image: return ["image", "photo", "pic", "تصویر", "عکس"]
        case .toggle: return ["toggle", "collapse", "dropdown", "بازشونده"]
        case .link: return ["link", "url", "bookmark", "لینک"]
        }
    }
}
