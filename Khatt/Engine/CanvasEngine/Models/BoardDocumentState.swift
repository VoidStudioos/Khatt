import Foundation
import SwiftUI

/// Persistent snapshot payload stored in Document.searchIndexText (JSON) for Board documents.
public struct BoardSnapshot: Codable, Equatable, Sendable {
    public var nodes: [CanvasNodeModel]
    public var connectors: [CanvasConnectorModel]
    public var viewportOffsetX: Double
    public var viewportOffsetY: Double
    public var zoomScale: Double

    public init(
        nodes: [CanvasNodeModel] = [],
        connectors: [CanvasConnectorModel] = [],
        viewportOffsetX: Double = 0,
        viewportOffsetY: Double = 0,
        zoomScale: Double = 1.0
    ) {
        self.nodes = nodes
        self.connectors = connectors
        self.viewportOffsetX = viewportOffsetX
        self.viewportOffsetY = viewportOffsetY
        self.zoomScale = zoomScale
    }
}

/// MainActor observable state coordinating infinite canvas nodes, connectors, viewport pan/zoom, and spatial culling.
@MainActor
@Observable
public final class BoardDocumentState {
    public var documentID: UUID
    public var title: String
    public var nodes: [CanvasNodeModel] {
        didSet {
            rebuildSpatialIndexIfCountChanged(oldCount: oldValue.count)
        }
    }
    public var connectors: [CanvasConnectorModel]

    // Viewport Transform (Screen = World * zoomScale + offset)
    public var viewportOffset: CGSize
    public var zoomScale: CGFloat

    // Interaction State
    public var activeTool: BoardToolType = .select
    public var selectedNodeID: UUID?
    public var pendingConnectorSourceID: UUID?

    // Spatial Culling Index
    public private(set) var spatialIndex: SpatialGridIndex

    // Zoom Bounds
    public static let minZoom: CGFloat = 0.25
    public static let maxZoom: CGFloat = 3.0

    public init(
        documentID: UUID = UUID(),
        title: String = "Untitled Board",
        nodes: [CanvasNodeModel] = [],
        connectors: [CanvasConnectorModel] = [],
        viewportOffset: CGSize = .zero,
        zoomScale: CGFloat = 1.0
    ) {
        self.documentID = documentID
        self.title = title
        let initialNodes: [CanvasNodeModel]
        if nodes.isEmpty {
            let stickyID = UUID()
            let textID = UUID()
            initialNodes = [
                CanvasNodeModel(
                    id: stickyID,
                    type: .sticky,
                    x: 80,
                    y: 120,
                    zIndex: 0,
                    text: "Sticky"
                ),
                CanvasNodeModel(
                    id: textID,
                    type: .text,
                    x: 420,
                    y: 230,
                    zIndex: 1,
                    text: "Text card"
                )
            ]
            self.connectors = connectors.isEmpty
                ? [CanvasConnectorModel(sourceNodeID: stickyID, targetNodeID: textID)]
                : connectors
        } else {
            initialNodes = nodes
            self.connectors = connectors
        }
        self.nodes = initialNodes
        self.viewportOffset = viewportOffset
        self.zoomScale = min(max(zoomScale, Self.minZoom), Self.maxZoom)

        var index = SpatialGridIndex()
        index.rebuild(with: initialNodes)
        self.spatialIndex = index
    }

    // MARK: - Viewport & Culling Math

    /// Converts screen size into world-space visible rectangle with optional buffer margin.
    public func visibleWorldRect(viewportSize: CGSize, buffer: CGFloat = 140) -> CGRect {
        let safeZoom = max(zoomScale, Self.minZoom)
        let worldX = -viewportOffset.width / safeZoom
        let worldY = -viewportOffset.height / safeZoom
        let worldW = viewportSize.width / safeZoom
        let worldH = viewportSize.height / safeZoom
        return CGRect(x: worldX, y: worldY, width: worldW, height: worldH)
            .insetBy(dx: -buffer / safeZoom, dy: -buffer / safeZoom)
    }

    /// Returns only nodes visible within the given viewport, sorted by zIndex.
    public func visibleNodes(in viewportSize: CGSize) -> [CanvasNodeModel] {
        let rect = visibleWorldRect(viewportSize: viewportSize)
        let visibleIDs = spatialIndex.visibleNodeIDs(in: rect)
        return nodes
            .filter { visibleIDs.contains($0.id) }
            .sorted { $0.zIndex < $1.zIndex }
    }

    public func screenPoint(for worldPoint: CGPoint) -> CGPoint {
        CGPoint(
            x: worldPoint.x * zoomScale + viewportOffset.width,
            y: worldPoint.y * zoomScale + viewportOffset.height
        )
    }

    public func worldPoint(for screenPoint: CGPoint) -> CGPoint {
        let safeZoom = max(zoomScale, Self.minZoom)
        return CGPoint(
            x: (screenPoint.x - viewportOffset.width) / safeZoom,
            y: (screenPoint.y - viewportOffset.height) / safeZoom
        )
    }

    public func resetViewport() {
        viewportOffset = .zero
        zoomScale = 1.0
    }

    // MARK: - Node & Connector CRUD

    @discardableResult
    public func addNode(type: CanvasNodeType, at worldPoint: CGPoint) -> UUID {
        let size = type.defaultSize
        let nextZ = (nodes.map(\.zIndex).max() ?? 0) + 1
        let node = CanvasNodeModel(
            type: type,
            x: Double(worldPoint.x - size.width / 2.0),
            y: Double(worldPoint.y - size.height / 2.0),
            zIndex: nextZ,
            text: defaultText(for: type),
            assetID: type == .ink ? UUID().uuidString : nil
        )
        nodes.append(node)
        spatialIndex.insertOrUpdate(id: node.id, frame: node.frame)
        selectedNodeID = node.id
        activeTool = .select
        return node.id
    }

    public func moveNode(id: UUID, toX x: Double, toY y: Double) {
        guard let idx = nodes.firstIndex(where: { $0.id == id }) else { return }
        nodes[idx].x = x
        nodes[idx].y = y
        spatialIndex.insertOrUpdate(id: id, frame: nodes[idx].frame)
    }

    public func updateNodeText(id: UUID, text: String) {
        guard let idx = nodes.firstIndex(where: { $0.id == id }) else { return }
        nodes[idx].text = text
    }

    public func updateNodeAsset(id: UUID, assetID: String) {
        guard let idx = nodes.firstIndex(where: { $0.id == id }) else { return }
        nodes[idx].assetID = assetID
    }

    public func updateNodeURL(id: UUID, urlString: String) {
        guard let idx = nodes.firstIndex(where: { $0.id == id }) else { return }
        nodes[idx].urlString = urlString
    }

    public func updateNodeShape(id: UUID, shape: CanvasShapeKind) {
        guard let idx = nodes.firstIndex(where: { $0.id == id }) else { return }
        nodes[idx].shapeKind = shape
    }

    public func bringToFront(id: UUID) {
        guard let idx = nodes.firstIndex(where: { $0.id == id }) else { return }
        let nextZ = (nodes.map(\.zIndex).max() ?? 0) + 1
        nodes[idx].zIndex = nextZ
    }

    public func deleteNode(id: UUID) {
        nodes.removeAll { $0.id == id }
        connectors.removeAll { $0.sourceNodeID == id || $0.targetNodeID == id }
        spatialIndex.remove(id: id)
        if selectedNodeID == id {
            selectedNodeID = nil
        }
        if pendingConnectorSourceID == id {
            pendingConnectorSourceID = nil
        }
    }

    public func toggleConnector(from sourceID: UUID, to targetID: UUID) {
        guard sourceID != targetID else { return }
        if let existingIndex = connectors.firstIndex(where: {
            ($0.sourceNodeID == sourceID && $0.targetNodeID == targetID) ||
            ($0.sourceNodeID == targetID && $0.targetNodeID == sourceID)
        }) {
            connectors.remove(at: existingIndex)
        } else {
            connectors.append(CanvasConnectorModel(sourceNodeID: sourceID, targetNodeID: targetID))
        }
    }

    public func deleteConnector(id: UUID) {
        connectors.removeAll { $0.id == id }
    }

    // MARK: - Helpers & Serialization

    private func defaultText(for type: CanvasNodeType) -> String {
        switch type {
        case .sticky: return "Sticky note"
        case .text: return "Text card"
        case .image: return ""
        case .ink: return ""
        case .shape: return "Shape"
        case .link: return "Link"
        }
    }

    private func rebuildSpatialIndexIfCountChanged(oldCount: Int) {
        if nodes.count != oldCount {
            spatialIndex.rebuild(with: nodes)
        }
    }

    public func serialize() -> String {
        let snapshot = BoardSnapshot(
            nodes: nodes,
            connectors: connectors,
            viewportOffsetX: Double(viewportOffset.width),
            viewportOffsetY: Double(viewportOffset.height),
            zoomScale: Double(zoomScale)
        )
        guard let data = try? JSONEncoder().encode(snapshot),
              let json = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return json
    }

    public static func load(from json: String, documentID: UUID, title: String) -> BoardDocumentState {
        guard let data = json.data(using: .utf8),
              let snapshot = try? JSONDecoder().decode(BoardSnapshot.self, from: data) else {
            return BoardDocumentState(documentID: documentID, title: title)
        }
        return BoardDocumentState(
            documentID: documentID,
            title: title,
            nodes: snapshot.nodes,
            connectors: snapshot.connectors,
            viewportOffset: CGSize(width: snapshot.viewportOffsetX, height: snapshot.viewportOffsetY),
            zoomScale: CGFloat(snapshot.zoomScale)
        )
    }
}
