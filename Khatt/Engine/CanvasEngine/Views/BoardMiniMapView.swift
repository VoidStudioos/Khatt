import SwiftUI

/// Compact Mini-map preview matching the official Khatt Board wireframe (`iPad · Board.png`).
public struct BoardMiniMapView: View {
    let nodes: [CanvasNodeModel]
    let visibleWorldRect: CGRect
    let onTapCenter: (CGPoint) -> Void

    public init(
        nodes: [CanvasNodeModel],
        visibleWorldRect: CGRect,
        onTapCenter: @escaping (CGPoint) -> Void
    ) {
        self.nodes = nodes
        self.visibleWorldRect = visibleWorldRect
        self.onTapCenter = onTapCenter
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Mini-map")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color.khattTextSecondary)
                .padding(.horizontal, 10)
                .padding(.top, 8)

            Canvas { context, size in
                let bounds = computeWorldBounds()
                let scaleX = size.width / max(bounds.width, 1)
                let scaleY = size.height / max(bounds.height, 1)
                let scale = min(scaleX, scaleY)

                let offsetX = (size.width - bounds.width * scale) / 2.0 - bounds.minX * scale
                let offsetY = (size.height - bounds.height * scale) / 2.0 - bounds.minY * scale

                // Draw miniature node rects
                let nodeShading = GraphicsContext.Shading.color(Color.khattTextSecondary.opacity(0.35))
                let stickyShading = GraphicsContext.Shading.color(Color.khattAccent.opacity(0.45))

                for node in nodes {
                    let miniRect = CGRect(
                        x: node.x * scale + offsetX,
                        y: node.y * scale + offsetY,
                        width: max(4, node.width * scale),
                        height: max(4, node.height * scale)
                    )
                    context.fill(
                        Path(roundedRect: miniRect, cornerRadius: 1.5),
                        with: node.type == .sticky ? stickyShading : nodeShading
                    )
                }

                // Draw active viewport indicator
                let viewRect = CGRect(
                    x: visibleWorldRect.minX * scale + offsetX,
                    y: visibleWorldRect.minY * scale + offsetY,
                    width: max(8, visibleWorldRect.width * scale),
                    height: max(8, visibleWorldRect.height * scale)
                )
                context.stroke(
                    Path(roundedRect: viewRect, cornerRadius: 2),
                    with: GraphicsContext.Shading.color(Color.khattAccent),
                    lineWidth: 1.2
                )
            }
            .frame(width: 120, height: 68)
            .padding(.horizontal, 8)
            .padding(.bottom, 8)
        }
        .background(Color.khattElevated)
        .clipShape(RoundedRectangle(cornerRadius: KhattTheme.radiusCard))
        .overlay(
            RoundedRectangle(cornerRadius: KhattTheme.radiusCard)
                .stroke(Color.khattDivider, lineWidth: 1)
        )
    }

    private func computeWorldBounds() -> CGRect {
        var unionRect = visibleWorldRect
        for node in nodes {
            unionRect = unionRect.union(node.frame)
        }
        return unionRect.insetBy(dx: -120, dy: -120)
    }
}
