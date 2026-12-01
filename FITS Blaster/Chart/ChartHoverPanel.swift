//
//  ChartHoverPanel.swift
//  FITS Blaster
//

import SwiftUI

/// The hover panel: frame number and file name, filter and state, and the measurements.
struct ChartHoverPanel: View {
    let info: ChartHoverInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text("#\(info.frameNumber)")
                    .scaledFont(size: 10, weight: .semibold, monospaced: true)
                Text(info.fileName)
                    .scaledFont(size: 10, weight: .semibold)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .frame(maxWidth: 300, alignment: .leading)
            Text(info.statusLine)
                .scaledFont(size: 10)
                .foregroundStyle(.secondary)
            if info.rows.isEmpty {
                Text(info.emptyMessage)
                    .scaledFont(size: 10)
                    .foregroundStyle(.secondary)
            } else {
                Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 1) {
                    ForEach(info.rows, id: \.self) { row in
                        GridRow {
                            Text(row.label)
                                .scaledFont(size: 10)
                                .foregroundStyle(.secondary)
                            Text(row.value)
                                .scaledFont(size: 10, monospaced: true)
                                .gridColumnAlignment(.trailing)
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(.regularMaterial, in: .rect(cornerRadius: 6))
        .overlay { RoundedRectangle(cornerRadius: 6).stroke(.separator, lineWidth: 0.5) }
        .fixedSize()
    }
}
