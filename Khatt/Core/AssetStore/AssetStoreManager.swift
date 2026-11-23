import Foundation

/// Thread-safe manager for handling heavy off-database files (PencilKit strokes, PDFs, thumbnails).
public final class AssetStoreManager: Sendable {
    public static let shared = AssetStoreManager()

    private let fileManager = FileManager.default
    private let baseDirectoryURL: URL

    public init(customDirectory: URL? = nil) {
        if let customDirectory {
            self.baseDirectoryURL = customDirectory
        } else {
            let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            self.baseDirectoryURL = appSupport.appendingPathComponent("Khatt/Assets", isDirectory: true)
        }

        try? fileManager.createDirectory(at: baseDirectoryURL, withIntermediateDirectories: true)
    }

    /// URL for a specific asset ID.
    public func url(for assetID: String) -> URL {
        baseDirectoryURL.appendingPathComponent("\(assetID).bin")
    }

    /// Checks if the asset already exists on disk.
    public func assetExists(id: String) -> Bool {
        fileManager.fileExists(atPath: url(for: id).path)
    }

    /// Saves binary data to the asset store asynchronously.
    @discardableResult
    public func saveAsset(id: String, data: Data) async throws -> URL {
        let destination = url(for: id)
        try data.write(to: destination, options: .atomic)
        return destination
    }

    /// Loads binary data from disk asynchronously.
    public func loadAsset(id: String) async -> Data? {
        let fileURL = url(for: id)
        guard fileManager.fileExists(atPath: fileURL.path) else { return nil }
        return try? Data(contentsOf: fileURL)
    }

    /// Deletes an asset from disk.
    public func deleteAsset(id: String) async {
        let fileURL = url(for: id)
        try? fileManager.removeItem(at: fileURL)
    }

    /// Clears all stored assets (Used during Account Deletion to comply with Guideline 5.1.1(v)).
    public func purgeAllAssets() async {
        try? fileManager.removeItem(at: baseDirectoryURL)
        try? fileManager.createDirectory(at: baseDirectoryURL, withIntermediateDirectories: true)
    }

    /// Returns the total disk footprint of the asset directory in bytes.
    public func totalDiskUsage() -> Int64 {
        guard let files = try? fileManager.contentsOfDirectory(at: baseDirectoryURL, includingPropertiesForKeys: [.fileSizeKey]) else {
            return 0
        }
        var total: Int64 = 0
        for file in files {
            if let resourceValues = try? file.resourceValues(forKeys: [.fileSizeKey]),
               let size = resourceValues.fileSize {
                total += Int64(size)
            }
        }
        return total
    }
}
