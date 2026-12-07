import SwiftUI
@preconcurrency import SwiftData

public struct CreateDocumentSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Folder.name) private var folders: [Folder]

    @State private var selectedType: DocumentType = .page
    @State private var title: String = ""
    @State private var selectedFolder: Folder?

    public init(preselectedFolder: Folder? = nil) {
        _selectedFolder = State(initialValue: preselectedFolder)
    }

    public var body: some View {
        NavigationStack {
            Form {
                // Section: Document Type Selector
                Section("Type") {
                    ForEach(DocumentType.allCases) { type in
                        HStack(spacing: 14) {
                            Image(systemName: type.iconName)
                                .font(.system(size: 20))
                                .foregroundStyle(type.systemColor)
                                .frame(width: 28)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(type.localizedTitle)
                                    .font(.headline)
                                Text(type.localizedDescription)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            if selectedType == type {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selectedType = type
                        }
                        .padding(.vertical, 4)
                    }
                }

                // Section: Title
                Section("Details") {
                    TextField("Document Title (e.g. Project Roadmap)", text: $title)
                }

                // Section: Folder Location
                if !folders.isEmpty {
                    Section("Location") {
                        Picker("Folder", selection: $selectedFolder) {
                            Text("Root (No Folder)").tag(nil as Folder?)
                            ForEach(folders) { folder in
                                Text(folder.name).tag(folder as Folder?)
                            }
                        }
                    }
                }
            }
            .navigationTitle("New Document")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        createDocument()
                    }
                }
            }
        }
    }

    private func createDocument() {
        let finalTitle = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Untitled \(selectedType.localizedTitle)"
            : title.trimmingCharacters(in: .whitespacesAndNewlines)

        let newDoc = Document(
            title: finalTitle,
            type: selectedType,
            folder: selectedFolder
        )
        modelContext.insert(newDoc)
        try? modelContext.save()
        dismiss()
    }
}
