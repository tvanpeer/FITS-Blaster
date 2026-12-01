//
//  ChartScrollInterpreter.swift
//  FITS Blaster
//
//  Turns scroll-wheel, trackpad and pinch events over the session chart into zoom steps
//  and sideways moves. No AppKit here, so it can be tested; `ChartEventMonitor` feeds it.
//

import CoreGraphics

/// What a scroll or pinch over the chart does.
enum ChartScrollAction: Equatable {
    /// Leave the event to the rest of the app (an ordinary vertical scroll).
    case none
    /// Zoom by this many steps; positive zooms in.
    case zoom(steps: Int)
    /// Move sideways by this many points; positive moves towards frame 1, as content
    /// follows the fingers.
    case pan(points: CGFloat)
}

/// Collects scroll and pinch amounts until they add up to whole zoom steps, so a trackpad's
/// many small events don't each zoom (and redraw the chart).
struct ChartScrollInterpreter {
    /// Trackpad scrolling (precise deltas) needed for one zoom step with ⌘ held.
    static let pointsPerZoomStep: CGFloat = 40
    /// Pinch magnification needed for one zoom step.
    static let magnificationPerZoomStep: CGFloat = 0.2

    private var zoomScroll: CGFloat = 0
    private var magnification: CGFloat = 0

    /// A scroll event. `precise` is true for a trackpad or Magic Mouse (deltas in points),
    /// false for a mouse wheel (one event per notch). With ⌘ the vertical amount zooms
    /// (up = in); without, a sideways amount pans when the chart is zoomed. ⇧ + wheel already
    /// arrives as a sideways amount from macOS.
    mutating func scroll(deltaX: CGFloat, deltaY: CGFloat, precise: Bool, command: Bool,
                         isZoomed: Bool) -> ChartScrollAction {
        if command {
            guard deltaY != 0 else { return .zoom(steps: 0) }
            guard precise else { return .zoom(steps: deltaY > 0 ? 1 : -1) }
            zoomScroll += deltaY
            return .zoom(steps: Self.takeSteps(from: &zoomScroll, per: Self.pointsPerZoomStep))
        }
        zoomScroll = 0
        guard isZoomed, abs(deltaX) > abs(deltaY) else { return .none }
        return .pan(points: deltaX)
    }

    /// A pinch event's magnification (positive = spreading fingers = zoom in).
    mutating func magnify(_ amount: CGFloat) -> ChartScrollAction {
        magnification += amount
        return .zoom(steps: Self.takeSteps(from: &magnification, per: Self.magnificationPerZoomStep))
    }

    /// Whole steps in `accumulated`, removed from it; the rest stays for the next event.
    private static func takeSteps(from accumulated: inout CGFloat, per unit: CGFloat) -> Int {
        let steps = Int(accumulated / unit)  // toward zero
        accumulated -= CGFloat(steps) * unit
        return steps
    }
}
