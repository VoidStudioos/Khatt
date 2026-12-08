import Foundation
import CoreGraphics

/// 2D Spatial Hash Grid for O(1)-average off-screen culling across 500+ canvas objects.
public struct SpatialGridIndex: Sendable {
    private struct CellKey: Hashable, Sendable {
        let gx: Int
        let gy: Int
    }

    public let cellSize: Double
    private var cells: [CellKey: Set<UUID>] = [:]
    private var nodeFrames: [UUID: CGRect] = [:]

    public init(cellSize: Double = 400.0) {
        self.cellSize = max(64.0, cellSize)
    }

    public var count: Int {
        nodeFrames.count
    }

    /// Rebuilds the entire index from a list of nodes.
    public mutating func rebuild(with nodes: [CanvasNodeModel]) {
        cells.removeAll(keepingCapacity: true)
        nodeFrames.removeAll(keepingCapacity: true)
        for node in nodes {
            insertOrUpdate(id: node.id, frame: node.frame)
        }
    }

    /// Inserts or updates a single node's bounding box in the spatial grid.
    public mutating func insertOrUpdate(id: UUID, frame: CGRect) {
        if let oldFrame = nodeFrames[id] {
            for key in cellKeys(for: oldFrame) {
                cells[key]?.remove(id)
                if cells[key]?.isEmpty == true {
                    cells.removeValue(forKey: key)
                }
            }
        }

        nodeFrames[id] = frame
        for key in cellKeys(for: frame) {
            cells[key, default: []].insert(id)
        }
    }

    /// Removes a node from the spatial grid.
    public mutating func remove(id: UUID) {
        guard let oldFrame = nodeFrames.removeValue(forKey: id) else { return }
        for key in cellKeys(for: oldFrame) {
            cells[key]?.remove(id)
            if cells[key]?.isEmpty == true {
                cells.removeValue(forKey: key)
            }
        }
    }

    /// Returns IDs of all nodes whose bounding frames intersect the given world-space rect.
    public func visibleNodeIDs(in rect: CGRect) -> Set<UUID> {
        guard !rect.isNull, !rect.isEmpty else { return [] }

        var candidates: Set<UUID> = []
        for key in cellKeys(for: rect) {
            if let bucket = cells[key] {
                for id in bucket {
                    if let frame = nodeFrames[id], frame.intersects(rect) {
                        candidates.insert(id)
                    }
                }
            }
        }
        return candidates
    }

    private func cellKeys(for rect: CGRect) -> [CellKey] {
        let minX = Int(floor(rect.minX / cellSize))
        let maxX = Int(floor(rect.maxX / cellSize))
        let minY = Int(floor(rect.minY / cellSize))
        let maxY = Int(floor(rect.maxY / cellSize))

        var keys: [CellKey] = []
        keys.reserveCapacity(max(1, (maxX - minX + 1) * (maxY - minY + 1)))
        for gx in minX...maxX {
            for gy in minY...maxY {
                keys.append(CellKey(gx: gx, gy: gy))
            }
        }
        return keys
    }
}
