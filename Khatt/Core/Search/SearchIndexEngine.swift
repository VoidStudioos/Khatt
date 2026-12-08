import Foundation
import SQLite3

/// Represents a single ranked search hit across typed notes, handwriting OCR, and canvas nodes.
public struct SearchResultItem: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let title: String
    public let documentType: DocumentType
    public let snippet: String
    public let matchedInHandwriting: Bool
    public let rankScore: Double

    public init(
        id: UUID,
        title: String,
        documentType: DocumentType,
        snippet: String,
        matchedInHandwriting: Bool,
        rankScore: Double
    ) {
        self.id = id
        self.title = title
        self.documentType = documentType
        self.snippet = snippet
        self.matchedInHandwriting = matchedInHandwriting
        self.rankScore = rankScore
    }
}

/// Extracted plaintext snapshot ready for background indexing.
public struct SearchableDocumentPayload: Sendable {
    public let id: UUID
    public let title: String
    public let documentType: DocumentType
    public let bodyText: String
    public let ocrText: String
    public let tagsText: String

    public init(
        id: UUID,
        title: String,
        documentType: DocumentType,
        rawSerializedContent: String,
        tags: [String]
    ) {
        self.id = id
        self.title = title
        self.documentType = documentType
        self.tagsText = tags.joined(separator: " ")

        let extracted = Self.extractText(from: rawSerializedContent, type: documentType)
        self.bodyText = extracted.body
        self.ocrText = extracted.ocr
    }

    private static func extractText(from raw: String, type: DocumentType) -> (body: String, ocr: String) {
        guard let data = raw.data(using: .utf8), !raw.isEmpty else {
            return ("", "")
        }

        switch type {
        case .page:
            if let blocks = try? JSONDecoder().decode([BlockItem].self, from: data) {
                let parts = blocks.flatMap { block -> [String] in
                    var items = [block.content]
                    if let subtext = block.properties["subtext"], !subtext.isEmpty {
                        items.append(subtext)
                    }
                    if let caption = block.properties["caption"], !caption.isEmpty {
                        items.append(caption)
                    }
                    if block.type == .table {
                        let table = BlockTableData.deserialize(from: block.content)
                        items = table.headers + table.rows.flatMap { $0 }
                    }
                    return items
                }
                return (parts.filter { !$0.isEmpty }.joined(separator: " "), "")
            }
            return (raw, "")

        case .notebook:
            if let pages = try? JSONDecoder().decode([NotebookPageModel].self, from: data) {
                let ocr = pages.map(\.ocrText).filter { !$0.isEmpty }.joined(separator: " ")
                return ("", ocr)
            }
            return ("", raw)

        case .board:
            if let snapshot = try? JSONDecoder().decode(BoardSnapshot.self, from: data) {
                let nodeText = snapshot.nodes.flatMap { [$0.text, $0.subtitle, $0.urlString ?? ""] }
                    .filter { !$0.isEmpty }
                    .joined(separator: " ")
                let connText = snapshot.connectors.map(\.label).filter { !$0.isEmpty }.joined(separator: " ")
                return ([nodeText, connText].filter { !$0.isEmpty }.joined(separator: " "), "")
            }
            return (raw, "")
        }
    }
}

/// Sendable wrapper owning the SQLite3 C handle so `deinit` closes cleanly without actor-isolation warnings.
private final class SQLiteHandle: @unchecked Sendable {
    var pointer: OpaquePointer?

    init(url: URL) {
        let dir = url.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
        guard sqlite3_open_v2(url.path, &pointer, flags, nil) == SQLITE_OK, let handle = pointer else {
            return
        }

        let createTableSQL = """
        CREATE VIRTUAL TABLE IF NOT EXISTS doc_search USING fts5(
            doc_id UNINDEXED,
            title,
            body_text,
            ocr_text,
            tags,
            doc_type UNINDEXED,
            tokenize='unicode61'
        );
        """
        sqlite3_exec(handle, createTableSQL, nil, nil, nil)
    }

    deinit {
        if let pointer {
            sqlite3_close(pointer)
        }
    }
}

/// High-speed local SQLite FTS5 full-text search engine (<100ms query budget across 1,000+ documents).
public actor SearchIndexEngine {
    public static let shared = SearchIndexEngine()

    private let handle: SQLiteHandle
    private var db: OpaquePointer? { handle.pointer }
    private let databaseURL: URL
    private let sqliteTransient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    public init(databaseURL: URL? = nil) {
        if let databaseURL {
            self.databaseURL = databaseURL
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            let dir = appSupport.appendingPathComponent("Khatt", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            self.databaseURL = dir.appendingPathComponent("khatt_fts5.sqlite")
        }
        self.handle = SQLiteHandle(url: self.databaseURL)
    }

    /// Upserts a document's text and handwriting OCR into the FTS5 index.
    public func indexDocument(_ payload: SearchableDocumentPayload) {
        guard let db else { return }
        let docIDString = payload.id.uuidString

        // Remove any prior row for this doc_id
        deleteRow(docIDString: docIDString, db: db)

        let insertSQL = """
        INSERT INTO doc_search (doc_id, title, body_text, ocr_text, tags, doc_type)
        VALUES (?, ?, ?, ?, ?, ?);
        """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, insertSQL, -1, &stmt, nil) == SQLITE_OK, let stmt else { return }
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_text(stmt, 1, docIDString, -1, sqliteTransient)
        sqlite3_bind_text(stmt, 2, payload.title, -1, sqliteTransient)
        sqlite3_bind_text(stmt, 3, payload.bodyText, -1, sqliteTransient)
        sqlite3_bind_text(stmt, 4, payload.ocrText, -1, sqliteTransient)
        sqlite3_bind_text(stmt, 5, payload.tagsText, -1, sqliteTransient)
        sqlite3_bind_text(stmt, 6, payload.documentType.rawValue, -1, sqliteTransient)
        sqlite3_step(stmt)
    }

    /// Batch indexes multiple documents inside a single SQLite transaction.
    public func indexBatch(_ payloads: [SearchableDocumentPayload]) {
        guard let db, !payloads.isEmpty else { return }
        sqlite3_exec(db, "BEGIN TRANSACTION;", nil, nil, nil)
        for payload in payloads {
            indexDocument(payload)
        }
        sqlite3_exec(db, "COMMIT;", nil, nil, nil)
    }

    public func removeDocument(id: UUID) {
        guard let db else { return }
        deleteRow(docIDString: id.uuidString, db: db)
    }

    public func purgeAll() {
        guard let db else { return }
        sqlite3_exec(db, "DELETE FROM doc_search;", nil, nil, nil)
    }

    /// Searches titles, block text, canvas nodes, tags, and handwriting OCR in <100ms.
    public func search(query rawQuery: String, limit: Int = 40) -> [SearchResultItem] {
        guard let db else { return [] }
        let ftsQuery = buildFTSQuery(from: rawQuery)
        guard !ftsQuery.isEmpty else { return [] }

        let searchSQL = """
        SELECT doc_id, title, doc_type, body_text, ocr_text, bm25(doc_search) AS score
        FROM doc_search
        WHERE doc_search MATCH ?
        ORDER BY score ASC
        LIMIT ?;
        """

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, searchSQL, -1, &stmt, nil) == SQLITE_OK, let stmt else { return [] }
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_text(stmt, 1, ftsQuery, -1, sqliteTransient)
        sqlite3_bind_int(stmt, 2, Int32(limit))

        var results: [SearchResultItem] = []
        let normalizedQuery = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        while sqlite3_step(stmt) == SQLITE_ROW {
            guard let idC = sqlite3_column_text(stmt, 0),
                  let uuid = UUID(uuidString: String(cString: idC)) else { continue }

            let title = sqlite3_column_text(stmt, 1).map { String(cString: $0) } ?? ""
            let typeRaw = sqlite3_column_text(stmt, 2).map { String(cString: $0) } ?? "page"
            let bodyText = sqlite3_column_text(stmt, 3).map { String(cString: $0) } ?? ""
            let ocrText = sqlite3_column_text(stmt, 4).map { String(cString: $0) } ?? ""
            let score = sqlite3_column_double(stmt, 5)

            let matchedOCR = !ocrText.isEmpty && ocrText.lowercased().contains(normalizedQuery)
            let snippet = makeSnippet(
                query: normalizedQuery,
                ocrText: ocrText,
                bodyText: bodyText,
                matchedOCR: matchedOCR
            )

            results.append(SearchResultItem(
                id: uuid,
                title: title,
                documentType: DocumentType(rawValue: typeRaw) ?? .page,
                snippet: snippet,
                matchedInHandwriting: matchedOCR,
                rankScore: score
            ))
        }

        return results
    }

    private func deleteRow(docIDString: String, db: OpaquePointer) {
        let deleteSQL = "DELETE FROM doc_search WHERE doc_id = ?;"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, deleteSQL, -1, &stmt, nil) == SQLITE_OK, let stmt else { return }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, docIDString, -1, sqliteTransient)
        sqlite3_step(stmt)
    }

    private func buildFTSQuery(from raw: String) -> String {
        let tokens = raw
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !tokens.isEmpty else { return "" }
        return tokens.map { "\"\($0)\"*" }.joined(separator: " AND ")
    }

    private func makeSnippet(query: String, ocrText: String, bodyText: String, matchedOCR: Bool) -> String {
        let source = matchedOCR ? ocrText : bodyText
        guard !source.isEmpty else { return "" }
        if source.count <= 90 { return source }
        if let range = source.range(of: query, options: .caseInsensitive) {
            let start = source.index(range.lowerBound, offsetBy: -24, limitedBy: source.startIndex) ?? source.startIndex
            let end = source.index(range.upperBound, offsetBy: 48, limitedBy: source.endIndex) ?? source.endIndex
            let prefix = start > source.startIndex ? "..." : ""
            let suffix = end < source.endIndex ? "..." : ""
            return "\(prefix)\(source[start..<end])\(suffix)"
        }
        return String(source.prefix(90)) + "..."
    }
}
