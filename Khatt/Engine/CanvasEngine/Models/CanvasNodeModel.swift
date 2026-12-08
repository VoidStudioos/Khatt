import Foundation
import CoreGraphics

/// Represents an individual object placed on the infinite 2D canvas.
public struct CanvasNodeModel: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var type: CanvasNodeType
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double
    public var zIndex: Int
    public var text: String
    public var subtitle: String
    public var colorHex: String
    public var shapeKind: CanvasShapeKind
    public var assetID: String?
    public var urlString: String?

    public init(
        id: UUID = UUID(),
        type: CanvasNodeType,
        x: Double,
        y: Double,
        width: Double? = nil,
        height: Double? = nil,
        zIndex: Int = 0,
        text: String = "",
        subtitle: String = "",
        colorHex: String = "#3B5BDB",
        shapeKind: CanvasShapeKind = .roundedRectangle,
        assetID: String? = nil,
        urlString: String? = nil
    ) {
        let fallbackSize = type.defaultSize
        self.id = id
        self.type = type
        self.x = x
        self.y = y
        self.width = width ?? Double(fallbackSize.width)
        self.height = height ?? Double(fallbackSize.height)
        self.zIndex = zIndex
        self.text = text
        self.subtitle = subtitle
        self.colorHex = colorHex
        self.shapeKind = shapeKind
        self.assetID = assetID
        self.urlString = urlString
    }

    /// World-space bounding rectangle centered around `(x, y)` or top-left `(x, y)`.
    /// Uses top-left `(x, y)` convention for crisp grid alignment.
    public var frame: CGRect {
        CGRect(x: x, y: y, width: width, height: height)
    }

    public var center: CGPoint {
        CGPoint(x: x + width / 2.0, y: y + height / 2.0)
    }

    /// Best anchor point on node's perimeter facing another node's center.
    public func anchorPoint(toward targetCenter: CGPoint) -> CGPoint {
        let c = center
        let dx = targetCenter.x - c.x
        let dy = targetCenter.y - c.y

        if abs(dx) < 0.001 && abs(dy) < 0.001 {
            return c
        }

        let halfW = width / 2.0
        let halfH = height / 2.0

        if abs(dx) * halfH > abs(dy) * halfW {
            // Intersects left or right edge
            let signX: Double = dx >= 0 ? 1.0 : -1.0
            let scale = halfW / abs(dx)
            return CGPoint(x: c.x + signX * halfW, y: c.y + dy * scale)
        } else {
            // Intersects top or bottom edge
            let signY: Double = dy >= 0 ? 1.0 : -1.0
            let scale = halfH / abs(dy)
            return CGPoint(x: c.x + dx * scale, y: c.y + signY * halfH)
        }
    }
}
