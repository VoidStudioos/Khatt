import SwiftUI
import PhotosUI

public struct ImageBlockView: View {
    let block: BlockItem
    let onAssetSaved: (String) -> Void
    let onCaptionChange: (String) -> Void

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var loadedImage: UIImage?
    @State private var isLoading = false

    public init(
        block: BlockItem,
        onAssetSaved: @escaping (String) -> Void,
        onCaptionChange: @escaping (String) -> Void
    ) {
        self.block = block
        self.onAssetSaved = onAssetSaved
        self.onCaptionChange = onCaptionChange
    }

    private var caption: String {
        block.properties["caption"] ?? ""
    }

    private var assetID: String? {
        block.properties["assetID"]
    }

    public var body: some View {
        VStack(spacing: 8) {
            if let image = loadedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 320)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else if isLoading {
                ProgressView("Importing image...")
                    .frame(height: 120)
            } else {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    VStack(spacing: 8) {
                        Image(systemName: "photo.badge.plus")
                            .font(.system(size: 28))
                            .foregroundStyle(Color.accentColor)
                        Text("Add an image")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 120)
                    .background(Color(uiColor: .secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [6]))
                            .foregroundStyle(Color.secondary.opacity(0.3))
                    )
                }
            }

            // Caption Field
            TextField(
                "Write a caption...",
                text: Binding(
                    get: { caption },
                    set: { onCaptionChange($0) }
                )
            )
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }
        .padding(.vertical, 4)
        .task(id: assetID) {
            await loadExistingAsset()
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            Task {
                await handlePhotoSelected(item: newItem)
            }
        }
    }

    private func loadExistingAsset() async {
        guard let id = assetID, loadedImage == nil else { return }
        if let data = await AssetStoreManager.shared.loadAsset(id: id),
           let uiImage = UIImage(data: data) {
            loadedImage = uiImage
        }
    }

    private func handlePhotoSelected(item: PhotosPickerItem?) async {
        guard let item else { return }
        isLoading = true
        defer { isLoading = false }

        if let data = try? await item.loadTransferable(type: Data.self),
           let uiImage = UIImage(data: data) {
            let id = UUID().uuidString
            // Save downsampled display asset
            _ = try? await AssetStoreManager.shared.saveAsset(id: id, data: data)
            loadedImage = uiImage
            onAssetSaved(id)
        }
    }
}
