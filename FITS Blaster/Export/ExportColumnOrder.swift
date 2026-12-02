//
//  ExportColumnOrder.swift
//  FITS Blaster
//
//  Reordering the FITS header columns of an export (Settings → Export → Column Order):
//  dragging, Move Up / Move Down and removing. The selection keeps the export's column
//  order; newly ticked keys are added at the end by `HeaderKeyPicker`.
//

import Foundation

enum ExportColumnOrder {
    /// `keys` with the keys at `source` moved to before position `destination`, as a
    /// list's drag-to-reorder reports it (`destination` counts the original positions).
    static func moving(_ keys: [String], from source: IndexSet, to destination: Int) -> [String] {
        let moved = source.filter { keys.indices.contains($0) }.map { keys[$0] }
        guard !moved.isEmpty else { return keys }
        let before = keys.indices.filter { $0 < destination && !source.contains($0) }.count
        var rest = keys.enumerated().filter { !source.contains($0.offset) }.map(\.element)
        rest.insert(contentsOf: moved, at: min(before, rest.count))
        return rest
    }

    /// `keys` with `key` moved one place up (`by: -1`) or down (`by: 1`); unchanged at
    /// either end or when `key` isn't there.
    static func moving(_ keys: [String], key: String, by offset: Int) -> [String] {
        guard let index = keys.firstIndex(of: key) else { return keys }
        let target = index + offset
        guard keys.indices.contains(target) else { return keys }
        var result = keys
        result.swapAt(index, target)
        return result
    }

    /// `keys` without `key`.
    static func removing(_ key: String, from keys: [String]) -> [String] {
        keys.filter { $0 != key }
    }
}
