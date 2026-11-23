import SwiftUI

public struct TableBlockView: View {
    let block: BlockItem
    let onTableDataChange: (String) -> Void

    @State private var tableData: BlockTableData

    public init(
        block: BlockItem,
        onTableDataChange: @escaping (String) -> Void
    ) {
        self.block = block
        self.onTableDataChange = onTableDataChange
        _tableData = State(initialValue: BlockTableData.deserialize(from: block.content))
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Table Controls Toolbar
            HStack(spacing: 12) {
                Button {
                    tableData.addRow()
                    saveData()
                } label: {
                    Label("Add Row", systemImage: "plus.rectangle")
                        .font(.system(size: 12))
                }

                Button {
                    tableData.addColumn()
                    saveData()
                } label: {
                    Label("Add Column", systemImage: "rectangle.badge.plus")
                        .font(.system(size: 12))
                }

                Spacer()
            }
            .foregroundStyle(Color.accentColor)

            // Table Grid
            ScrollView(.horizontal, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 1) {
                    // Header Row
                    HStack(spacing: 1) {
                        ForEach(tableData.headers.indices, id: \.self) { colIndex in
                            TextField("Header", text: $tableData.headers[colIndex])
                                .font(.system(size: 13, weight: .bold))
                                .padding(8)
                                .frame(minWidth: 100)
                                .background(Color(uiColor: .tertiarySystemGroupedBackground))
                                .onChange(of: tableData.headers[colIndex]) { _, _ in
                                    saveData()
                                }
                        }
                    }

                    // Content Rows
                    ForEach(tableData.rows.indices, id: \.self) { rowIndex in
                        HStack(spacing: 1) {
                            ForEach(tableData.rows[rowIndex].indices, id: \.self) { colIndex in
                                TextField("Cell", text: $tableData.rows[rowIndex][colIndex])
                                    .font(.system(size: 13))
                                    .padding(8)
                                    .frame(minWidth: 100)
                                    .background(Color(uiColor: .secondarySystemGroupedBackground))
                                    .onChange(of: tableData.rows[rowIndex][colIndex]) { _, _ in
                                        saveData()
                                    }
                            }
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.secondary.opacity(0.2), lineWidth: 1)
                )
            }
        }
        .padding(.vertical, 4)
    }

    private func saveData() {
        onTableDataChange(tableData.serialized())
    }
}
