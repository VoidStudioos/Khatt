import Foundation

/// Directed or undirected connector line linking two nodes on the infinite canvas.
public struct CanvasConnectorModel: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var sourceNodeID: UUID
    public var targetNodeID: UUID
    public var colorHex: String
    public var isDirected: Bool
    public var label: String

    public init(
        id: UUID = UUID(),
        sourceNodeID: UUID,
        targetNodeID: UUID,
        colorHex: String = "#3B5BDB",
        isDirected: Bool = true,
        label: String = ""
    ) {
        self.id = id
        self.sourceNodeID = sourceNodeID
        self.targetNodeID = targetNodeID
        self.colorHex = colorHex
        self.isDirected = isDirected
        self.label = label
    }
}
