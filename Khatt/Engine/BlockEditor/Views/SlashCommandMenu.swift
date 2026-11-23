import SwiftUI

public struct SlashCommandMenu: View {
    let query: String
    let onSelect: (BlockType) -> Void
    let onDismiss: () -> Void

    private var filteredOptions: [BlockType] {
        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return BlockType.allCases
        }
        return BlockType.allCases.filter { type in
            let titleMatch = type.localizedTitle.lowercased().contains(query)
            let keywordMatch = type.commandKeywords.contains { $0.contains(query) }
            return titleMatch || keywordMatch
        }
    }

    public init(
        query: String,
        onSelect: @escaping (BlockType) -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.query = query
        self.onSelect = onSelect
        self.onDismiss = onDismiss
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("BASIC BLOCKS")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    onDismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Color(uiColor: .tertiarySystemGroupedBackground))

            ScrollView(.vertical, showsIndicators: true) {
                LazyVStack(spacing: 2) {
                    ForEach(filteredOptions) { type in
                        Button {
                            onSelect(type)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: type.iconName)
                                    .font(.system(size: 16))
                                    .foregroundStyle(Color.accentColor)
                                    .frame(width: 24)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(type.localizedTitle)
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundStyle(Color.primary)
                                    Text(type.placeholder)
                                        .font(.system(size: 11))
                                        .foregroundStyle(Color.secondary)
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }
            .frame(maxHeight: 260)
        }
        .frame(maxWidth: 320)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: Color.black.opacity(0.15), radius: 12, x: 0, y: 6)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
        )
    }
}
