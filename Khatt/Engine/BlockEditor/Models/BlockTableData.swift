import Foundation

/// Grid model for the Table block type.
public struct BlockTableData: Codable, Equatable, Sendable {
    public var headers: [String]
    public var rows: [[String]]

    public init(
        headers: [String] = ["Column 1", "Column 2", "Column 3"],
        rows: [[String]] = [["", "", ""], ["", "", ""]]
    ) {
        self.headers = headers
        self.rows = rows
    }

    public mutating func addRow() {
        let emptyRow = Array(repeating: "", count: headers.count)
        rows.append(emptyRow)
    }

    public mutating func deleteRow(at index: Int) {
        guard rows.indices.contains(index), rows.count > 1 else { return }
        rows.remove(at: index)
    }

    public mutating func addColumn() {
        headers.append("Column \(headers.count + 1)")
        for i in rows.indices {
            rows[i].append("")
        }
    }

    public mutating func deleteColumn(at index: Int) {
        guard headers.indices.contains(index), headers.count > 1 else { return }
        headers.remove(at: index)
        for i in rows.indices {
            if rows[i].indices.contains(index) {
                rows[i].remove(at: index)
            }
        }
    }

    public func serialized() -> String {
        guard let data = try? JSONEncoder().encode(self),
              let string = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return string
    }

    public static func deserialize(from jsonString: String) -> BlockTableData {
        guard let data = jsonString.data(using: .utf8),
              let parsed = try? JSONDecoder().decode(BlockTableData.self, from: data) else {
            return BlockTableData()
        }
        return parsed
    }
}
