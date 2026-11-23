import SwiftUI

public struct LinkBlockView: View {
    let block: BlockItem
    let onTitleChange: (String) -> Void
    let onURLChange: (String) -> Void

    @State private var isEditing = false

    public init(
        block: BlockItem,
        onTitleChange: @escaping (String) -> Void,
        onURLChange: @escaping (String) -> Void
    ) {
        self.block = block
        self.onTitleChange = onTitleChange
        self.onURLChange = onURLChange
    }

    private var urlString: String {
        block.properties["url"] ?? ""
    }

    private var validURL: URL? {
        guard let url = URL(string: urlString), url.scheme != nil else {
            return URL(string: "https://\(urlString)")
        }
        return url
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                Image(systemName: "link.circle.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(Color.accentColor)

                VStack(alignment: .leading, spacing: 2) {
                    TextField(
                        "Bookmark Title...",
                        text: Binding(
                            get: { block.content },
                            set: { onTitleChange($0) }
                        )
                    )
                    .font(.system(size: 15, weight: .semibold))

                    TextField(
                        "https://example.com",
                        text: Binding(
                            get: { urlString },
                            set: { onURLChange($0) }
                        )
                    )
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                }

                Spacer()

                if let validURL {
                    Link(destination: validURL) {
                        Image(systemName: "arrow.up.right.square")
                            .font(.system(size: 18))
                            .foregroundStyle(Color.accentColor)
                    }
                }
            }
            .padding(12)
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
            )
        }
        .padding(.vertical, 4)
    }
}
