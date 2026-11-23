import SwiftUI
import UIKit

public struct CodeBlockView: View {
    let block: BlockItem
    let onContentChange: (String) -> Void
    let onLanguageChange: (String) -> Void

    @State private var isCopied = false

    private let supportedLanguages = ["swift", "python", "javascript", "json", "markdown", "sql"]

    public init(
        block: BlockItem,
        onContentChange: @escaping (String) -> Void,
        onLanguageChange: @escaping (String) -> Void
    ) {
        self.block = block
        self.onContentChange = onContentChange
        self.onLanguageChange = onLanguageChange
    }

    private var currentLanguage: String {
        block.properties["language"] ?? "swift"
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Code Header
            HStack {
                Menu {
                    ForEach(supportedLanguages, id: \.self) { lang in
                        Button(lang.capitalized) {
                            onLanguageChange(lang)
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(currentLanguage.capitalized)
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10))
                    }
                    .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    UIPasteboard.general.string = block.content
                    isCopied = true
                    Task {
                        try? await Task.sleep(nanoseconds: 1_500_000_000)
                        isCopied = false
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: isCopied ? "checkmark" : "doc.on.doc")
                        Text(isCopied ? "Copied" : "Copy")
                    }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(isCopied ? .green : .secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(uiColor: .tertiarySystemGroupedBackground))

            // Code Editor
            TextField(
                "// Enter code...",
                text: Binding(
                    get: { block.content },
                    set: { onContentChange($0) }
                ),
                axis: .vertical
            )
            .font(.system(size: 14, design: .monospaced))
            .padding(12)
            .background(Color(uiColor: .secondarySystemGroupedBackground))
        }
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.secondary.opacity(0.18), lineWidth: 1)
        )
        .padding(.vertical, 4)
    }
}
