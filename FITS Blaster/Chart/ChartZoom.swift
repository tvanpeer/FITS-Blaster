//
//  ChartZoom.swift
//  FITS Blaster
//
//  The zoomed part of the session chart's x-axis. Frame n sits at x = n (1-based); the
//  whole chart runs from 0 to frameCount + 1. Zooming changes how many frames fit across
//  the width, in steps of `step`, down to `minimumFrames`; panning moves the visible part.
//  The chart draws only what's visible, so its pointer maths (tap, drag, hover) needs no
//  change. Kept outside the view so it can be tested.
//

import Foundation

/// A zoomed-in part of the session chart. The chart shows everything when there is none
/// (`SessionChartView` keeps an optional), so the full chart keeps growing during a load.
struct ChartZoom: Equatable {
    /// Left edge of the visible part, in axis units (frame numbers).
    private(set) var lowerBound: Double
    /// Width of the visible part, in axis units.
    private(set) var length: Double

    /// Each zoom step shows this factor fewer (zoom in) or more (zoom out) frames.
    static let step = 1.5
    /// The fewest frames across the width.
    static let minimumFrames = 20.0

    /// The whole chart's x range for `frameCount` frames (as before zoom: at least 0…2).
    static func fullDomain(frameCount: Int) -> ClosedRange<Double> {
        0...Double(max(2, frameCount + 1))
    }

    /// The visible x range, kept inside the whole chart (frames can be removed meanwhile).
    func domain(frameCount: Int) -> ClosedRange<Double> {
        let full = Self.fullDomain(frameCount: frameCount)
        let width = min(length, full.upperBound)
        let lower = min(max(full.lowerBound, lowerBound), full.upperBound - width)
        return lower...(lower + width)
    }

    // MARK: - Zoom

    /// One step in from `zoom` (nil = everything), keeping `anchor` (an x value, e.g. under
    /// the pointer) at the same place on screen. Nil when the chart is too small to zoom.
    static func zoomedIn(from zoom: ChartZoom?, anchor: Double, frameCount: Int) -> ChartZoom? {
        let full = fullDomain(frameCount: frameCount)
        let current = zoom?.domain(frameCount: frameCount) ?? full
        let currentLength = current.upperBound - current.lowerBound
        let newLength = max(minimumFrames, currentLength / step)
        guard newLength < full.upperBound, newLength < currentLength else { return zoom }
        return scaled(current, to: newLength, anchor: anchor, frameCount: frameCount)
    }

    /// One step out from `zoom`; nil (everything) once the whole chart fits.
    static func zoomedOut(from zoom: ChartZoom?, anchor: Double, frameCount: Int) -> ChartZoom? {
        guard let zoom else { return nil }
        let full = fullDomain(frameCount: frameCount)
        let current = zoom.domain(frameCount: frameCount)
        let newLength = (current.upperBound - current.lowerBound) * step
        guard newLength < full.upperBound else { return nil }
        return scaled(current, to: newLength, anchor: anchor, frameCount: frameCount)
    }

    /// True when another zoom-in step changes anything.
    static func canZoomIn(_ zoom: ChartZoom?, frameCount: Int) -> Bool {
        let full = fullDomain(frameCount: frameCount)
        let current = zoom?.domain(frameCount: frameCount) ?? full
        return current.upperBound - current.lowerBound > minimumFrames && minimumFrames < full.upperBound
    }

    private static func scaled(_ current: ClosedRange<Double>, to newLength: Double,
                               anchor: Double, frameCount: Int) -> ChartZoom {
        let oldLength = current.upperBound - current.lowerBound
        let clampedAnchor = min(max(anchor, current.lowerBound), current.upperBound)
        let lower = clampedAnchor - (clampedAnchor - current.lowerBound) * newLength / oldLength
        return ChartZoom(lowerBound: lower, length: newLength).clamped(frameCount: frameCount)
    }

    // MARK: - Keys

    /// The share of the visible width a scroll key moves.
    static let keyScrollShare = 0.25

    /// `zoom` after a chart key. The zoom keys zoom around the selected frame when it's
    /// visible (and keep it in view), otherwise around the middle; the scroll keys move a
    /// quarter of the visible width and do nothing when everything is shown.
    static func applying(_ command: ChartKeyRequest.Command, to zoom: ChartZoom?,
                         frameCount: Int, selectedFrame: Int?) -> ChartZoom? {
        let domain = zoom?.domain(frameCount: frameCount) ?? fullDomain(frameCount: frameCount)
        let width = domain.upperBound - domain.lowerBound
        switch command {
        case .showAll:
            return nil
        case .scrollLeft:
            return zoom?.panned(by: -width * keyScrollShare, frameCount: frameCount)
        case .scrollRight:
            return zoom?.panned(by: width * keyScrollShare, frameCount: frameCount)
        case .zoomIn, .zoomOut:
            let visibleSelection = selectedFrame.flatMap { domain.contains(Double($0)) ? $0 : nil }
            let anchor = visibleSelection.map(Double.init) ?? (domain.lowerBound + domain.upperBound) / 2
            let zoomed = command == .zoomIn
                ? zoomedIn(from: zoom, anchor: anchor, frameCount: frameCount)
                : zoomedOut(from: zoom, anchor: anchor, frameCount: frameCount)
            guard let zoomed, let visibleSelection else { return zoomed }
            return zoomed.revealing(frame: visibleSelection, frameCount: frameCount)
        }
    }

    // MARK: - Axis

    /// The step between x-axis labels for `visibleLength` frames: about 10 labels, on whole
    /// frame numbers of 1, 2 or 5 × a power of ten.
    static func axisStride(visibleLength: Double) -> Double {
        let raw = max(1, visibleLength / 10)
        let power = pow(10, (log10(raw)).rounded(.down))
        for factor in [1.0, 2.0, 5.0, 10.0] where factor * power >= raw {
            return factor * power
        }
        return 10 * power
    }

    // MARK: - Pan

    /// Moved by `delta` axis units (negative = towards frame 1), kept inside the chart.
    func panned(by delta: Double, frameCount: Int) -> ChartZoom {
        ChartZoom(lowerBound: lowerBound + delta, length: length).clamped(frameCount: frameCount)
    }

    /// Moved the least needed so frame `frameNumber` (1-based) is fully visible, with half
    /// a frame to spare; unchanged when it already is.
    func revealing(frame frameNumber: Int, frameCount: Int) -> ChartZoom {
        let current = domain(frameCount: frameCount)
        let x = Double(frameNumber)
        if x - 1 < current.lowerBound {
            return ChartZoom(lowerBound: x - 1, length: length).clamped(frameCount: frameCount)
        }
        if x + 1 > current.upperBound {
            return ChartZoom(lowerBound: x + 1 - length, length: length).clamped(frameCount: frameCount)
        }
        return self
    }

    private func clamped(frameCount: Int) -> ChartZoom {
        let range = domain(frameCount: frameCount)
        return ChartZoom(lowerBound: range.lowerBound, length: range.upperBound - range.lowerBound)
    }
}
