import SwiftUI
@preconcurrency import SwiftData

public struct CreateFolderSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Folder.name) private var folders: [Folder]

    @State private var folderName: String = ""
    @State private var selectedIcon: String = "folder.fill"
    @State private var parentFolder: Folder?

    private let availableIcons = [
        "folder.fill", "briefcase.fill", "book.fill", "sparkles",
        "star.fill", "graduationcap.fill", "lightbulb.fill", "tray.fill",
        "archivebox.fill", "bookmark.fill", "tag.fill", "pencil"
    ]

    public init(preselectedParent: Folder? = nil) {
        _parentFolder = State(initialValue: preselectedParent)
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section("Folder Name") {
                    TextField("Name (e.g. Work, Ideas)", text: $folderName)
                }

                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 14) {
                        ForEach(availableIcons, id: \.self) { icon in
                            Image(systemName: icon)
                                .font(.system(size: 20))
                                .frame(width: 40, height: 40)
                                .foregroundStyle(selectedIcon == icon ? Color.accentColor : Color.secondary)
                                .background(selectedIcon == icon ? Color.accentColor.opacity(0.15) : Color.clear)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .onTapGesture {
                                    selectedIcon = icon
                                }
                        }
                    }
                    .padding(.vertical, 6)
                }

                if !folders.isEmpty {
                    Section("Parent Folder (Optional)") {
                        Picker("Parent", selection: $parentFolder) {
                            Text("None (Top Level)").tag(nil as Folder?)
                            ForEach(folders) { folder in
                                Text(folder.name).tag(folder as Folder?)
                            }
                        }
                    }
                }
            }
            .navigationTitle("New Folder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        createFolder()
                    }
                    .disabled(folderName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func createFolder() {
        let name = folderName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }

        let newFolder = Folder(
            name: name,
            icon: selectedIcon,
            parent: parentFolder
        )
        modelContext.insert(newFolder)
        try? modelContext.save()
        dismiss()
    }
}
