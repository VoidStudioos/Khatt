import Foundation
import SwiftData

/// Represents a hierarchical folder in Khatt that can hold subfolders and documents of any type.
@Model
public final class Folder {
    @Attribute(.unique) public var id: UUID
    public var name: String
    public var icon: String
    public var colorHex: String?
    public var createdAt: Date
    public var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \Folder.parent)
    public var subfolders: [Folder] = []

    @Relationship
    public var parent: Folder?

    @Relationship(deleteRule: .cascade, inverse: \Document.folder)
    public var documents: [Document] = []

    public init(
        id: UUID = UUID(),
        name: String,
        icon: String = "folder.fill",
        colorHex: String? = nil,
        parent: Folder? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.colorHex = colorHex
        self.parent = parent
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.subfolders = []
        self.documents = []
    }
}
