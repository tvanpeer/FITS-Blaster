//
//  ChartProxy+Frames.swift
//  FITS Blaster
//
//  Pointer positions in the session chart's overlay → x values and frame numbers. Click,
//  drag, hover and zoom all go through here. The x-axis is a Double (frame n at x = n) so
//  a zoomed chart can start between frames.
//

import SwiftUI
import Charts

extension ChartProxy {
    /// The plot area in the overlay's coordinates; nil before the chart is laid out.
    func plotRect(in geo: GeometryProxy) -> CGRect? {
        plotFrame.map { geo[$0] }
    }

    /// The x value under overlay position `x` (it may lie outside the plot).
    func xValue(atOverlayX x: CGFloat, in geo: GeometryProxy) -> Double? {
        guard let plot = plotRect(in: geo) else { return nil }
        return value(atX: x - plot.minX, as: Double.self)
    }

    /// The frame number (1-based) whose column holds overlay position `x`: frame n's column
    /// runs from n − 0.5 to n + 0.5. Not checked against the chart's frames.
    func frameNumber(atOverlayX x: CGFloat, in geo: GeometryProxy) -> Int? {
        guard let value = xValue(atOverlayX: x, in: geo), value.isFinite,
              abs(value) < Double(Int32.max) else { return nil }
        return Int(value.rounded())
    }
}
