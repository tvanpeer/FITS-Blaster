//
//  ExportColumnOrderTests.swift
//  FITS Blaster Tests
//
//  Reordering the export's FITS header columns: drag, Move Up / Move Down, remove; and
//  that the export follows the order.
//

import Foundation
import Testing
@testable import FITS_Blaster

@MainActor
struct ExportColumnOrderTests {
    private let keys = ["OBJECT", "DATE-OBS", "EXPTIME", "FILTER"]

    @Test("Dragging a row down puts it before the drop position")
    func dragDown() {
        // OBJECT dropped between EXPTIME and FILTER (destination 3 in the original list).
        #expect(ExportColumnOrder.moving(keys, from: [0], to: 3) == ["DATE-OBS", "EXPTIME", "OBJECT", "FILTER"])
        // To the end.
        #expect(ExportColumnOrder.moving(keys, from: [0], to: 4) == ["DATE-OBS", "EXPTIME", "FILTER", "OBJECT"])
    }

    @Test("Dragging a row up, and to its own place")
    func dragUp() {
        #expect(ExportColumnOrder.moving(keys, from: [3], to: 0) == ["FILTER", "OBJECT", "DATE-OBS", "EXPTIME"])
        #expect(ExportColumnOrder.moving(keys, from: [2], to: 1) == ["OBJECT", "EXPTIME", "DATE-OBS", "FILTER"])
        #expect(ExportColumnOrder.moving(keys, from: [1], to: 1) == keys)
        #expect(ExportColumnOrder.moving(keys, from: [1], to: 2) == keys)
    }

    @Test("Several rows keep their order; out-of-range positions change nothing")
    func dragSeveral() {
        #expect(ExportColumnOrder.moving(keys, from: [0, 2], to: 4) == ["DATE-OBS", "FILTER", "OBJECT", "EXPTIME"])
        #expect(ExportColumnOrder.moving(keys, from: [9], to: 0) == keys)
    }

    @Test("Move Up / Move Down swap with the neighbour and stop at the ends")
    func moveUpDown() {
        #expect(ExportColumnOrder.moving(keys, key: "EXPTIME", by: -1) == ["OBJECT", "EXPTIME", "DATE-OBS", "FILTER"])
        #expect(ExportColumnOrder.moving(keys, key: "EXPTIME", by: 1) == ["OBJECT", "DATE-OBS", "FILTER", "EXPTIME"])
        #expect(ExportColumnOrder.moving(keys, key: "OBJECT", by: -1) == keys)
        #expect(ExportColumnOrder.moving(keys, key: "FILTER", by: 1) == keys)
        #expect(ExportColumnOrder.moving(keys, key: "GAIN", by: 1) == keys)
    }

    @Test("Removing a key leaves the others in order")
    func remove() {
        #expect(ExportColumnOrder.removing("DATE-OBS", from: keys) == ["OBJECT", "EXPTIME", "FILTER"])
        #expect(ExportColumnOrder.removing("GAIN", from: keys) == keys)
    }

    @Test("The export's header columns follow the order, after path and the measurements")
    func exportFollowsOrder() {
        let entry = ImageEntry(url: URL(fileURLWithPath: "/data/a.fits"))
        entry.isProcessing = false
        entry.headers = ["OBJECT": "M31", "FILTER": "L", "EXPTIME": "120"]
        let table = ExportTable(frames: [entry], includeRejected: false,
                                headerKeys: ["FILTER", "OBJECT", "EXPTIME"], pathStyle: .absolute)
        #expect(Array(table.columns[table.headerColumns]) == ["FILTER", "OBJECT", "EXPTIME"])
        #expect(table.columns.first == "path")
    }
}
