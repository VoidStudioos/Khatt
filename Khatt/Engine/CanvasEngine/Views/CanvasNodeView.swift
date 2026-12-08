import SwiftUI
import PhotosUI

/// Interactive view rendering an individual node on the infinite canvas.
public struct CanvasNodeView: View {
    let node: CanvasNodeModel
    let zoomScale: CGFloat
    let isSelected: Bool
    let isPendingConnectorSource: Bool
    let onSelect: () -> Void
    let onMoveEnd: (Double, Double) -> Void
    let onTextChange: (String) -> Void
    let onURLChange: (String) -> Void
    let onAssetSaved: (String) -> Void
    let onShapeChange: (CanvasShapeKind) -> Void
    let onStartConnect: () -> Void
    let onBringToFront: () -> Void
    let onDelete: () -> Void

    @State private var dragDelta: CGSize = .zero
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var loadedImage: UIImage?
    @State private var inkTool: NotebookToolType = .pen

    public init(
        node: CanvasNodeModel,
        zoomScale: CGFloat,
        isSelected: Bool,
        isPendingConnectorSource: Bool,
        onSelect: @escaping () -> Void,
        onMoveEnd: @escaping (Double, Double) -> Void,
        onTextChange: @escaping (String) -> Void,
        onURLChange: @escaping (String) -> Void,
        onAssetSaved: @escaping (String) -> Void,
        onShapeChange: @escaping (CanvasShapeKind) -> Void,
        onStartConnect: @escaping () -> Void,
        onBringToFront: @escaping () -> Void,
        onDelete: @escaping () -> Void
    ) {
        self.node = node
        self.zoomScale = zoomScale
        self.isSelected = isSelected
        self.isPendingConnectorSource = isPendingConnectorSource
        self.onSelect = onSelect
        self.onMoveEnd = onMoveEnd
        self.onTextChange = onTextChange
        self.onURLChange = onURLChange
        self.onAssetSaved = onAssetSaved
        self.onShapeChange = onShapeChange
        self.onStartConnect = onStartConnect
        self.onBringToFront = onBringToFront
        self.onDelete = onDelete
    }

    public var body: some View {
        nodeContent
            .frame(width: CGFloat(node.width), height: CGFloat(node.height))
            .overlay(selectionOverlay)
            .scaleEffect(zoomScale)
            .offset(dragDelta)
            .gesture(
                DragGesture(minimumDistance: 3)
                    .onChanged { value in
                        dragDelta = value.translation
                    }
                    .onEnded { value in
                        let safeZoom = max(zoomScale, BoardDocumentState.minZoom)
                        let newX = node.x + Double(value.translation.width / safeZoom)
                        let newY = node.y + Double(value.translation.height / safeZoom)
                        dragDelta = .zero
                        onMoveEnd(newX, newY)
                    }
            )
            .onTapGesture {
                onSelect()
            }
            .contextMenu {
                Button {
                    onStartConnect()
                } label: {
                    Label("Connect to Node", systemImage: "arrow.triangle.branch")
                }

                if node.type == .shape {
                    Menu("Shape Style") {
                        ForEach(CanvasShapeKind.allCases) { kind in
                            Button(kind.localizedTitle) {
                                onShapeChange(kind)
                            }
                        }
                    }
                }

                Button {
                    onBringToFront()
                } label: {
                    Label("Bring to Front", systemImage: "square.2.layers.3d.top.filled")
                }

                Divider()

                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Label("Delete", systemImage: "trash")
                }
            }
    }

    @ViewBuilder
    private var nodeContent: some View {
        switch node.type {
        case .sticky:
            VStack(alignment: .leading, spacing: 6) {
                TextField(
                    "Sticky",
                    text: Binding(
                        get: { node.text },
                        set: { onTextChange($0) }
                    ),
                    axis: .vertical
                )
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Color.khattTextPrimary)
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(Color.khattAccent.opacity(0.11))
            .clipShape(RoundedRectangle(cornerRadius: KhattTheme.radiusCard))
            .overlay(
                RoundedRectangle(cornerRadius: KhattTheme.radiusCard)
                    .stroke(Color.khattAccent.opacity(0.65), lineWidth: 1.2)
            )

        case .text:
            VStack(alignment: .leading, spacing: 6) {
                TextField(
                    "Text card",
                    text: Binding(
                        get: { node.text },
                        set: { onTextChange($0) }
                    ),
                    axis: .vertical
                )
                .font(.system(size: 16))
                .foregroundStyle(Color.khattTextPrimary)
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(Color.khattElevated)
            .clipShape(RoundedRectangle(cornerRadius: KhattTheme.radiusCard))
            .overlay(
                RoundedRectangle(cornerRadius: KhattTheme.radiusCard)
                    .stroke(Color.khattDivider, lineWidth: 1)
            )

        case .image:
            imageNodeBody

        case .shape:
            shapeNodeBody

        case .ink:
            inkNodeBody

        case .link:
            linkNodeBody
        }
    }

    private var imageNodeBody: some View {
        Group {
            if let image = loadedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: CGFloat(node.width), height: CGFloat(node.height))
                    .clipShape(RoundedRectangle(cornerRadius: KhattTheme.radiusCard))
            } else {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    VStack(spacing: 8) {
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 26))
                            .foregroundStyle(Color.khattAccent)
                        Text("Tap to choose image")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.khattTextSecondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.khattElevated)
                    .clipShape(RoundedRectangle(cornerRadius: KhattTheme.radiusCard))
                    .overlay(
                        RoundedRectangle(cornerRadius: KhattTheme.radiusCard)
                            .stroke(Color.khattDivider, lineWidth: 1)
                    )
                }
            }
        }
        .task(id: node.assetID) {
            guard let id = node.assetID, loadedImage == nil else { return }
            if let data = await AssetStoreManager.shared.loadAsset(id: id),
               let img = UIImage(data: data) {
                loadedImage = img
            }
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            Task {
                guard let newItem,
                      let data = try? await newItem.loadTransferable(type: Data.self),
                      let img = UIImage(data: data) else { return }
                let id = UUID().uuidString
                _ = try? await AssetStoreManager.shared.saveAsset(id: id, data: data)
                loadedImage = img
                onAssetSaved(id)
            }
        }
    }

    private var shapeNodeBody: some View {
        ZStack {
            Group {
                switch node.shapeKind {
                case .roundedRectangle:
                    RoundedRectangle(cornerRadius: KhattTheme.radiusCard)
                        .fill(Color.khattSurface)
                        .overlay(RoundedRectangle(cornerRadius: KhattTheme.radiusCard).stroke(Color.khattAccent, lineWidth: 1.5))
                case .rectangle:
                    Rectangle()
                        .fill(Color.khattSurface)
                        .overlay(Rectangle().stroke(Color.khattAccent, lineWidth: 1.5))
                case .circle:
                    Ellipse()
                        .fill(Color.khattSurface)
                        .overlay(Ellipse().stroke(Color.khattAccent, lineWidth: 1.5))
                case .diamond:
                    DiamondShape()
                        .fill(Color.khattSurface)
                        .overlay(DiamondShape().stroke(Color.khattAccent, lineWidth: 1.5))
                }
            }

            TextField(
                "Label",
                text: Binding(
                    get: { node.text },
                    set: { onTextChange($0) }
                )
            )
            .font(.system(size: 14, weight: .medium))
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.khattTextPrimary)
            .padding(.horizontal, 12)
        }
    }

    private var inkNodeBody: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Ink Sketch")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.khattTextSecondary)
                Spacer()
                Button {
                    inkTool = (inkTool == .pen) ? .eraser : .pen
                } label: {
                    Image(systemName: inkTool == .pen ? "eraser" : "pencil.tip")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.khattAccent)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.khattSurface)

            if let assetID = node.assetID {
                PencilCanvasView(
                    strokeAssetID: assetID,
                    selectedTool: inkTool,
                    selectedColor: .inkBlue,
                    onDrawingChanged: { _ in }
                )
            }
        }
        .background(Color.khattElevated)
        .clipShape(RoundedRectangle(cornerRadius: KhattTheme.radiusCard))
        .overlay(
            RoundedRectangle(cornerRadius: KhattTheme.radiusCard)
                .stroke(Color.khattDivider, lineWidth: 1)
        )
    }

    private var linkNodeBody: some View {
        HStack(spacing: 10) {
            Image(systemName: "link.circle.fill")
                .font(.system(size: 24))
                .foregroundStyle(Color.khattAccent)

            VStack(alignment: .leading, spacing: 3) {
                TextField(
                    "Link title",
                    text: Binding(
                        get: { node.text },
                        set: { onTextChange($0) }
                    )
                )
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color.khattTextPrimary)

                TextField(
                    "https://",
                    text: Binding(
                        get: { node.urlString ?? "" },
                        set: { onURLChange($0) }
                    )
                )
                .font(.system(size: 12))
                .foregroundStyle(Color.khattTextSecondary)
            }

            if let raw = node.urlString,
               !raw.isEmpty,
               let url = URL(string: raw.contains("://") ? raw : "https://\(raw)") {
                Link(destination: url) {
                    Image(systemName: "arrow.up.right.square")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.khattAccent)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.khattElevated)
        .clipShape(RoundedRectangle(cornerRadius: KhattTheme.radiusCard))
        .overlay(
            RoundedRectangle(cornerRadius: KhattTheme.radiusCard)
                .stroke(Color.khattDivider, lineWidth: 1)
        )
    }

    @ViewBuilder
    private var selectionOverlay: some View {
        if isPendingConnectorSource {
            RoundedRectangle(cornerRadius: KhattTheme.radiusCard)
                .stroke(Color.khattAccent, style: StrokeStyle(lineWidth: 2, dash: [5]))
                .padding(-3)
        } else if isSelected {
            RoundedRectangle(cornerRadius: KhattTheme.radiusCard)
                .stroke(Color.khattAccent, lineWidth: 2)
                .padding(-2)
        }
    }
}

private struct DiamondShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        path.closeSubpath()
        return path
    }
}
