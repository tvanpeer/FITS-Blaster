//
//  ChartKeyRequest.swift
//  FITS Blaster
//

/// A session-chart key press (scroll, zoom, show all), passed through `ViewerState` to
/// `SessionChartView`, which owns the chart's zoom and knows its frames.
struct ChartKeyRequest: Equatable, Sendable {
    enum Command: Equatable, Sendable {
        case scrollLeft, scrollRight, zoomIn, zoomOut, showAll
    }

    let command: Command
    /// Counts up, so pressing the same key again is a change too.
    let serial: Int
}
