import SwiftUI

/// Infinite 2D pan/zoom canvas with spatial culling, dot matrix grid, connectors, and node views.
public struct BoardCanvasSurface: View {
    @Bindable var boardState: BoardDocumentState
    let onViewportSizeChange: (CGSize) -> Void

    @State private var panGestureStartOffset: CGSize?
    @State private var zoomGestureStartScale: CGFloat?

    public init(
        boardState: BoardDocumentState,
        onViewportSizeChange: @escaping (CGSize) -> Void
    ) {
        self.boardState = boardState
        self.onViewportSizeChange = onViewportSizeChange
    }

    public var body: some View {
        GeometryReader { geometry in
            let visibleNodes = boardState.visibleNodes(in: geometry.size)

            ZStack(alignment: .topLeading) {
                // 1. Infinite Background Dot Grid + Connectors Layer
                Canvas { context, size in
                    drawBackgroundGrid(context: context, size: size)
                    drawConnectors(context: context)
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    boardState.selectedNodeID = nil
                    boardState.pendingConnectorSourceID = nil
                }

                // 2. Culled Visible Nodes Only (60fps even with 500+ total nodes)
                ForEach(visibleNodes) { node in
                    let screenOrigin = boardState.screenPoint(for: node.center)
                    CanvasNodeView(
                        node: node,
                        zoomScale: boardState.zoomScale,
                        isSelected: boardState.selectedNodeID == node.id,
                        isPendingConnectorSource: boardState.pendingConnectorSourceID == node.id,
                        onSelect: {
                            handleNodeTap(nodeID: node.id)
                        },
                        onMoveEnd: { newX, newY in
                            boardState.moveNode(id: node.id, toX: newX, toY: newY)
                        },
                        onTextChange: { text in
                            boardState.updateNodeText(id: node.id, text: text)
                        },
                        onURLChange: { url in
                            boardState.updateNodeURL(id: node.id, urlString: url)
                        },
                        onAssetSaved: { assetID in
                            boardState.updateNodeAsset(id: node.id, assetID: assetID)
                        },
                        onShapeChange: { kind in
                            boardState.updateNodeShape(id: node.id, shape: kind)
                        },
                        onStartConnect: {
                            boardState.pendingConnectorSourceID = node.id
                        },
                        onBringToFront: {
                            boardState.bringToFront(id: node.id)
                        },
                        onDelete: {
                            boardState.deleteNode(id: node.id)
                        }
                    )
                    .position(screenOrigin)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.khattBackground)
            .clipped()
            .gesture(panAndZoomGesture(viewportSize: geometry.size))
            .onAppear {
                onViewportSizeChange(geometry.size)
            }
            .onChange(of: geometry.size) { _, newSize in
                onViewportSizeChange(newSize)
            }
        }
    }

    // MARK: - Gestures (60fps Pan & Pinch-to-Zoom)

    private func panAndZoomGesture(viewportSize: CGSize) -> some Gesture {
        let drag = DragGesture(minimumDistance: 4)
            .onChanged { value in
                if panGestureStartOffset == nil {
                    panGestureStartOffset = boardState.viewportOffset
                }
                guard let base = panGestureStartOffset else { return }
                boardState.viewportOffset = CGSize(
                    width: base.width + value.translation.width,
                    height: base.height + value.translation.height
                )
            }
            .onEnded { _ in
                panGestureStartOffset = nil
            }

        let magnify = MagnifyGesture()
            .onChanged { value in
                if zoomGestureStartScale == nil {
                    zoomGestureStartScale = boardState.zoomScale
                }
                guard let baseScale = zoomGestureStartScale else { return }
                let clamped = min(
                    max(baseScale * value.magnification, BoardDocumentState.minZoom),
                    BoardDocumentState.maxZoom
                )
                boardState.zoomScale = clamped
            }
            .onEnded { _ in
                zoomGestureStartScale = nil
            }

        return SimultaneousGesture(drag, magnify)
    }

    // MARK: - Canvas Rendering Helpers

    private func drawBackgroundGrid(context: GraphicsContext, size: CGSize) {
        let baseSpacing: CGFloat = 28.0
        let scaledSpacing = max(12.0, baseSpacing * boardState.zoomScale)

        let offsetX = boardState.viewportOffset.width.truncatingRemainder(dividingBy: scaledSpacing)
        let offsetY = boardState.viewportOffset.height.truncatingRemainder(dividingBy: scaledSpacing)

        let startX = offsetX < 0 ? offsetX + scaledSpacing : offsetX
        let startY = offsetY < 0 ? offsetY + scaledSpacing : offsetY

        let dotShading = GraphicsContext.Shading.color(Color.khattDivider.opacity(0.65))
        let dotRadius: CGFloat = max(0.8, 1.1 * min(boardState.zoomScale, 1.2))

        var y = startY
        while y < size.height {
            var x = startX
            while x < size.width {
                let rect = CGRect(x: x - dotRadius, y: y - dotRadius, width: dotRadius * 2, height: dotRadius * 2)
                context.fill(Path(ellipseIn: rect), with: dotShading)
                x += scaledSpacing
            }
            y += scaledSpacing
        }
    }

    private func drawConnectors(context: GraphicsContext) {
        let nodeLookup = Dictionary(uniqueKeysWithValues: boardState.nodes.map { ($0.id, $0) })
        let lineShading = GraphicsContext.Shading.color(Color.khattAccent)

        for connector in boardState.connectors {
            guard let source = nodeLookup[connector.sourceNodeID],
                  let target = nodeLookup[connector.targetNodeID] else { continue }

            let worldStart = source.anchorPoint(toward: target.center)
            let worldEnd = target.anchorPoint(toward: source.center)

            let screenStart = boardState.screenPoint(for: worldStart)
            let screenEnd = boardState.screenPoint(for: worldEnd)

            var path = Path()
            path.move(to: screenStart)
            path.addLine(to: screenEnd)
            context.stroke(path, with: lineShading, lineWidth: max(1.5, 2.0 * boardState.zoomScale))

            if connector.isDirected {
                drawArrowhead(context: context, from: screenStart, to: screenEnd, shading: lineShading)
            }
        }
    }

    private func drawArrowhead(
        context: GraphicsContext,
        from start: CGPoint,
        to end: CGPoint,
        shading: GraphicsContext.Shading
    ) {
        let angle = atan2(end.y - start.y, end.x - start.x)
        let arrowLength: CGFloat = 10.0 * min(max(boardState.zoomScale, 0.7), 1.3)
        let arrowSpread: CGFloat = .pi / 6.0

        let p1 = CGPoint(
            x: end.x - arrowLength * cos(angle - arrowSpread),
            y: end.y - arrowLength * sin(angle - arrowSpread)
        )
        let p2 = CGPoint(
            x: end.x - arrowLength * cos(angle + arrowSpread),
            y: end.y - arrowLength * sin(angle + arrowSpread)
        )

        var arrowPath = Path()
        arrowPath.move(to: p1)
        arrowPath.addLine(to: end)
        arrowPath.addLine(to: p2)
        context.stroke(arrowPath, with: shading, lineWidth: max(1.5, 2.0 * boardState.zoomScale))
    }

    private func handleNodeTap(nodeID: UUID) {
        if let pendingSource = boardState.pendingConnectorSourceID {
            boardState.toggleConnector(from: pendingSource, to: nodeID)
            boardState.pendingConnectorSourceID = nil
            boardState.selectedNodeID = nodeID
        } else {
            boardState.selectedNodeID = nodeID
        }
    }
}
