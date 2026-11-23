import Foundation
import SwiftData

/// Unified document entity representing Pages, Notebooks, and Boards.
@Model
public final class Document {
    @Attribute(.unique) public var id: UUID
    public var title: String
    public var typeRaw: String
    public var isFavorite: Bool
    public var isPinned: Bool
    public var tags: [String]
    public var searchIndexText: String
    public var createdAt: Date
    public var updatedAt: Date
    public var lastOpenedAt: Date
    public var thumbnailPath: String?

    @Relationship
    public var folder: Folder?

    public var type: DocumentType {
        get { DocumentType(rawValue: typeRaw) ?? .page }
        set { typeRaw = newValue.rawValue }
    }

    public init(
        id: UUID = UUID(),
        title: String,
        type: DocumentType,
        isFavorite: Bool = false,
        isPinned: Bool = false,
        tags: [String] = [],
        searchIndexText: String = "",
        folder: Folder? = nil,
        thumbnailPath: String? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        lastOpenedAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.typeRaw = type.rawValue
        self.isFavorite = isFavorite
        self.isPinned = isPinned
        self.tags = tags
        self.searchIndexText = searchIndexText
        self.folder = folder
        self.thumbnailPath = thumbnailPath
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.lastOpenedAt = lastOpenedAt
    }
}
