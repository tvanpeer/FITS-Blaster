//
//  ExportColumnOrderList.swift
//  FITS Blaster
//

import SwiftUI

/// Settings → Export → Column Order: the selected FITS header keys in export order. Drag a
/// row to move it, × removes it (as unticking it); VoiceOver has Move Up / Move Down. Path,
/// status and the measurements always come first and aren't listed as rows.
struct ExportColumnOrderList: View {
    @Binding var keys: [String]
    /// The app's text-size setting: rows grow with it.
    @Environment(\.fontSizeMultiplier) private var fontScale

    /// Height of one row at the normal text size (measured). The list shows every row, so
    /// a newly ticked key at the end is visible at once; the Settings window scrolls instead.
    private static let rowHeight: CGFloat = 24

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("path · status · measurements, then:")
                .scaledFont(size: 10)
                .foregroundStyle(.secondary)
            if keys.isEmpty {
                Text("No FITS header columns selected.")
                    .scaledFont(size: 11)
                    .foregroundStyle(.secondary)
            } else {
                List {
                    ForEach(keys, id: \.self) { key in
                        ExportColumnRow(key: key, keys: $keys)
                    }
                    .onMove { source, destination in
                        keys = ExportColumnOrder.moving(keys, from: source, to: destination)
                    }
                }
                .listStyle(.bordered)
                .frame(height: CGFloat(keys.count) * Self.rowHeight * max(1, fontScale) + 8)
            }
            Text("Drag a column to move it. Newly ticked keys are added at the end.")
                .scaledFont(size: 10)
                .foregroundStyle(.secondary)
        }
    }
}

/// One column in `ExportColumnOrderList`.
private struct ExportColumnRow: View {
    let key: String
    @Binding var keys: [String]

    var body: some View {
        HStack {
            Image(systemName: "line.3.horizontal")
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
            Text(key)
                .scaledFont(size: 11, monospaced: true)
            Spacer()
            Button("Remove \(key)", systemImage: "xmark") {
                keys = ExportColumnOrder.removing(key, from: keys)
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .foregroundStyle(.secondary)
            .help("Remove this column")
        }
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: "Move Up") {
            keys = ExportColumnOrder.moving(keys, key: key, by: -1)
        }
        .accessibilityAction(named: "Move Down") {
            keys = ExportColumnOrder.moving(keys, key: key, by: 1)
        }
    }
}
