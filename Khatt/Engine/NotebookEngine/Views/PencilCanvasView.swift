import SwiftUI
import PencilKit

public enum NotebookToolType: String, CaseIterable, Identifiable, Sendable {
    case pen = "Pen"
    case marker = "Marker"
    case eraser = "Eraser"
    case lasso = "Lasso"
    case shape = "Shape"

    public var id: String { rawValue }

    public var iconName: String {
        switch self {
        case .pen: return "pencil.tip"
        case .marker: return "highlighter"
        case .eraser: return "eraser"
        case .lasso: return "lasso"
        case .shape: return "rectangle.dashed"
        }
    }
}

public struct PencilCanvasView: UIViewRepresentable {
    let strokeAssetID: String
    let selectedTool: NotebookToolType
    let selectedColor: KhattTheme.PenColor
    let onDrawingChanged: (PKDrawing) -> Void

    public init(
        strokeAssetID: String,
        selectedTool: NotebookToolType,
        selectedColor: KhattTheme.PenColor,
        onDrawingChanged: @escaping (PKDrawing) -> Void
    ) {
        self.strokeAssetID = strokeAssetID
        self.selectedTool = selectedTool
        self.selectedColor = selectedColor
        self.onDrawingChanged = onDrawingChanged
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    public func makeUIView(context: Context) -> PKCanvasView {
        let canvasView = PKCanvasView()
        canvasView.backgroundColor = .clear
        canvasView.isOpaque = false
        canvasView.drawingPolicy = .anyInput // Supports Apple Pencil and Finger
        canvasView.delegate = context.coordinator

        context.coordinator.loadDrawing(into: canvasView, assetID: strokeAssetID)
        updateTool(for: canvasView)
        return canvasView
    }

    public func updateUIView(_ uiView: PKCanvasView, context: Context) {
        context.coordinator.parent = self
        if context.coordinator.loadedAssetID != strokeAssetID {
            context.coordinator.loadDrawing(into: uiView, assetID: strokeAssetID)
        }
        updateTool(for: uiView)
    }

    private func updateTool(for canvasView: PKCanvasView) {
        switch selectedTool {
        case .pen:
            canvasView.tool = PKInkingTool(.pen, color: selectedColor.uiColor, width: 2.5)
            canvasView.isRulerActive = false
        case .marker:
            canvasView.tool = PKInkingTool(.marker, color: selectedColor.uiColor.withAlphaComponent(0.6), width: 14.0)
            canvasView.isRulerActive = false
        case .eraser:
            canvasView.tool = PKEraserTool(.vector)
            canvasView.isRulerActive = false
        case .lasso:
            canvasView.tool = PKLassoTool()
            canvasView.isRulerActive = false
        case .shape:
            canvasView.tool = PKInkingTool(.pen, color: selectedColor.uiColor, width: 2.5)
            canvasView.isRulerActive = true
        }
    }

    @MainActor
    public final class Coordinator: NSObject, PKCanvasViewDelegate {
        var parent: PencilCanvasView
        var loadedAssetID: String?
        private var saveTask: Task<Void, Never>?
        private var loadTask: Task<Void, Never>?

        init(_ parent: PencilCanvasView) {
            self.parent = parent
        }

        func loadDrawing(into canvasView: PKCanvasView, assetID: String) {
            loadedAssetID = assetID
            loadTask?.cancel()
            canvasView.drawing = PKDrawing()
            loadTask = Task { @MainActor in
                if let data = await AssetStoreManager.shared.loadAsset(id: assetID),
                   !Task.isCancelled,
                   let drawing = try? PKDrawing(data: data) {
                    canvasView.drawing = drawing
                }
            }
        }

        public func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            let drawing = canvasView.drawing
            let assetID = parent.strokeAssetID
            let drawingData = drawing.dataRepresentation()
            parent.onDrawingChanged(drawing)

            // Debounced background disk persistence
            saveTask?.cancel()
            saveTask = Task.detached(priority: .utility) {
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard !Task.isCancelled else { return }
                _ = try? await AssetStoreManager.shared.saveAsset(id: assetID, data: drawingData)
            }
        }
    }
}
