import SwiftUI

public struct DocumentCardView: View {
    let document: Document
    let onToggleFavorite: () -> Void
    let onDelete: () -> Void
    let onRename: (String) -> Void

    @State private var isShowingRenameAlert = false
    @State private var newTitle = ""

    public init(
        document: Document,
        onToggleFavorite: @escaping () -> Void,
        onDelete: @escaping () -> Void,
        onRename: @escaping (String) -> Void
    ) {
        self.document = document
        self.onToggleFavorite = onToggleFavorite
        self.onDelete = onDelete
        self.onRename = onRename
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header: Type badge & Favorite star
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: document.type.iconName)
                        .font(.system(size: 11, weight: .semibold))
                    Text(document.type.localizedTitle)
                        .font(.system(size: 11, weight: .semibold))
                }
                .foregroundStyle(document.type.systemColor)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(document.type.systemColor.opacity(0.12))
                .clipShape(Capsule())

                Spacer()

                if document.isFavorite {
                    Image(systemName: "star.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(.yellow)
                }
            }

            // Title
            Text(document.title.isEmpty ? "Untitled \(document.type.localizedTitle)" : document.title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.primary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 4)

            // Footer: Folder tag & Last updated date
            HStack {
                if let folderName = document.folder?.name {
                    HStack(spacing: 3) {
                        Image(systemName: "folder")
                            .font(.system(size: 10))
                        Text(folderName)
                            .font(.system(size: 10))
                            .lineLimit(1)
                    }
                    .foregroundStyle(.secondary)
                }

                Spacer()

                Text(document.updatedAt, format: .dateTime.month(.abbreviated).day())
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(minHeight: 120)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.secondary.opacity(0.12), lineWidth: 1)
        )
        .contextMenu {
            Button {
                onToggleFavorite()
            } label: {
                Label(document.isFavorite ? "Unfavorite" : "Favorite", systemImage: document.isFavorite ? "star.slash" : "star")
            }

            Button {
                newTitle = document.title
                isShowingRenameAlert = true
            } label: {
                Label("Rename", systemImage: "pencil")
            }

            Divider()

            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .alert("Rename Document", isPresented: $isShowingRenameAlert) {
            TextField("Document Title", text: $newTitle)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                if !newTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    onRename(newTitle)
                }
            }
        }
    }
}
