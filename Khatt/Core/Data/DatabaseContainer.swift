import Foundation
import SwiftData

/// Factory and provider for SwiftData ModelContainer.
public enum DatabaseContainer {
    public static let schema = Schema([
        Folder.self,
        Document.self
    ])

    public static func create(inMemory: Bool = false) -> ModelContainer {
        if !inMemory, let appSupportURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
            try? FileManager.default.createDirectory(at: appSupportURL, withIntermediateDirectories: true)
        }
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory,
            cloudKitDatabase: .none
        )
        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            return container
        } catch {
            fatalError("Failed to initialize SwiftData ModelContainer: \(error.localizedDescription)")
        }
    }

    /// Generates preview sample data for SwiftUI previews and UI testing.
    @MainActor
    public static func previewContainer() -> ModelContainer {
        let container = create(inMemory: true)
        let context = container.mainContext

        let workFolder = Folder(name: "Work & Projects", icon: "briefcase.fill")
        let personalFolder = Folder(name: "Personal & Ideas", icon: "sparkles")
        context.insert(workFolder)
        context.insert(personalFolder)

        let doc1 = Document(
            title: "Product Vision & Roadmap",
            type: .page,
            isFavorite: true,
            folder: workFolder
        )
        let doc2 = Document(
            title: "Meeting Notes & Sketches",
            type: .notebook,
            isFavorite: true,
            folder: workFolder
        )
        let doc3 = Document(
            title: "Architecture Infinite Board",
            type: .board,
            isFavorite: false,
            folder: workFolder
        )
        let doc4 = Document(
            title: "Daily Journal & Thoughts",
            type: .page,
            isFavorite: false,
            folder: personalFolder
        )

        context.insert(doc1)
        context.insert(doc2)
        context.insert(doc3)
        context.insert(doc4)

        try? context.save()
        return container
    }
}
