import Foundation
import CloudKit
import SwiftData

/// Represents the current synchronization status with iCloud / CloudKit.
public enum CloudSyncStatus: Equatable, Sendable {
    case localOnly
    case idle
    case syncing
    case synced(Date)
    case error(String)

    public var displayLabel: String {
        switch self {
        case .localOnly:
            return "Local"
        case .idle:
            return "Ready"
        case .syncing:
            return "Syncing..."
        case .synced:
            return "Synced"
        case .error:
            return "Sync Paused"
        }
    }
}

/// Lightweight Sendable snapshot of a Document for CloudKit record transport.
public struct SyncDocumentDTO: Sendable {
    public let id: UUID
    public let title: String
    public let typeRaw: String
    public let isFavorite: Bool
    public let isPinned: Bool
    public let tags: [String]
    public let searchIndexText: String
    public let updatedAt: Date
    public let lastOpenedAt: Date
    public let folderID: UUID?
    public let assetIDs: [String]

    public init(
        id: UUID,
        title: String,
        typeRaw: String,
        isFavorite: Bool,
        isPinned: Bool,
        tags: [String],
        searchIndexText: String,
        updatedAt: Date,
        lastOpenedAt: Date,
        folderID: UUID?,
        assetIDs: [String]
    ) {
        self.id = id
        self.title = title
        self.typeRaw = typeRaw
        self.isFavorite = isFavorite
        self.isPinned = isPinned
        self.tags = tags
        self.searchIndexText = searchIndexText
        self.updatedAt = updatedAt
        self.lastOpenedAt = lastOpenedAt
        self.folderID = folderID
        self.assetIDs = assetIDs
    }
}

/// Protocol abstracting CloudKit transport so unit tests & unsigned Simulators never crash on missing entitlements.
public protocol CloudSyncTransport: Sendable {
    func isAvailable() async -> Bool
    func pushDocuments(_ documents: [SyncDocumentDTO]) async throws
    func purgePrivateRecords() async throws
}

/// Production CloudKit Private Database + CKAsset transport.
public final class CloudKitSyncTransport: CloudSyncTransport, Sendable {
    private let containerIdentifier: String

    public init(containerIdentifier: String = "iCloud.com.khatt.app") {
        self.containerIdentifier = containerIdentifier
    }

    public func isAvailable() async -> Bool {
        // Never instantiate CKContainer when running without an iCloud token or inside unentitled XCTest hosts
        guard FileManager.default.ubiquityIdentityToken != nil else {
            return false
        }
        let container = CKContainer(identifier: containerIdentifier)
        let status = try? await container.accountStatus()
        return status == .available
    }

    public func pushDocuments(_ documents: [SyncDocumentDTO]) async throws {
        guard await isAvailable() else { return }
        let database = CKContainer(identifier: containerIdentifier).privateCloudDatabase

        for doc in documents {
            let recordID = CKRecord.ID(recordName: doc.id.uuidString)
            let record = CKRecord(recordType: "KhattDocument", recordID: recordID)
            record["title"] = doc.title as CKRecordValue
            record["typeRaw"] = doc.typeRaw as CKRecordValue
            record["isFavorite"] = (doc.isFavorite ? 1 : 0) as CKRecordValue
            record["isPinned"] = (doc.isPinned ? 1 : 0) as CKRecordValue
            record["tags"] = doc.tags as CKRecordValue
            record["searchIndexText"] = doc.searchIndexText as CKRecordValue
            record["updatedAt"] = doc.updatedAt as CKRecordValue
            record["lastOpenedAt"] = doc.lastOpenedAt as CKRecordValue
            if let folderID = doc.folderID {
                record["folderID"] = folderID.uuidString as CKRecordValue
            }

            // Attach heavy PencilKit / image / PDF file via CKAsset if present locally
            if let primaryAssetID = doc.assetIDs.first,
               AssetStoreManager.shared.assetExists(id: primaryAssetID) {
                let assetURL = AssetStoreManager.shared.url(for: primaryAssetID)
                record["primaryAsset"] = CKAsset(fileURL: assetURL)
            }

            _ = try await database.save(record)
        }
    }

    public func purgePrivateRecords() async throws {
        guard await isAvailable() else { return }
        let database = CKContainer(identifier: containerIdentifier).privateCloudDatabase
        let query = CKQuery(recordType: "KhattDocument", predicate: NSPredicate(value: true))
        let (results, _) = try await database.records(matching: query)
        let recordIDs = results.map { $0.0 }
        for id in recordIDs {
            _ = try? await database.deleteRecord(withID: id)
        }
    }
}

/// Observable coordinator managing hybrid SwiftData + CloudKit CKAsset sync after first frame.
@MainActor
@Observable
public final class CloudSyncManager {
    public static let shared = CloudSyncManager()

    public private(set) var status: CloudSyncStatus = .localOnly
    public private(set) var lastSyncedAt: Date?

    private let transport: CloudSyncTransport

    public init(transport: CloudSyncTransport = CloudKitSyncTransport()) {
        self.transport = transport
    }

    /// Evaluates auth state and triggers non-blocking CloudKit sync when authenticated.
    public func syncIfEligible(authState: AuthState, modelContext: ModelContext) async {
        guard authState.isAuthenticated else {
            status = .localOnly
            return
        }

        status = .syncing
        let isCloudAvailable = await transport.isAvailable()
        guard isCloudAvailable else {
            // Gracefully stay operational offline / unentitled simulator without crashing
            status = .localOnly
            return
        }

        let descriptor = FetchDescriptor<Document>()
        let docs = (try? modelContext.fetch(descriptor)) ?? []
        let dtos = docs.map { doc in
            SyncDocumentDTO(
                id: doc.id,
                title: doc.title,
                typeRaw: doc.typeRaw,
                isFavorite: doc.isFavorite,
                isPinned: doc.isPinned,
                tags: doc.tags,
                searchIndexText: doc.searchIndexText,
                updatedAt: doc.updatedAt,
                lastOpenedAt: doc.lastOpenedAt,
                folderID: doc.folder?.id,
                assetIDs: Self.extractAssetIDs(from: doc)
            )
        }

        do {
            try await transport.pushDocuments(dtos)
            let now = Date.now
            lastSyncedAt = now
            status = .synced(now)
        } catch {
            status = .error(error.localizedDescription)
        }
    }

    /// Purges private CloudKit records during Account Deletion (Guideline 5.1.1(v)).
    public func purgeCloudData() async {
        try? await transport.purgePrivateRecords()
        lastSyncedAt = nil
        status = .localOnly
    }

    private static func extractAssetIDs(from doc: Document) -> [String] {
        guard let data = doc.searchIndexText.data(using: .utf8) else { return [] }
        switch doc.type {
        case .page:
            let blocks = (try? JSONDecoder().decode([BlockItem].self, from: data)) ?? []
            return blocks.compactMap { $0.properties["assetID"] }
        case .notebook:
            let pages = (try? JSONDecoder().decode([NotebookPageModel].self, from: data)) ?? []
            return pages.map(\.strokeAssetID)
        case .board:
            let snapshot = try? JSONDecoder().decode(BoardSnapshot.self, from: data)
            return snapshot?.nodes.compactMap(\.assetID) ?? []
        }
    }
}
