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
///
/// A mouse wheel sends each notch as a burst of events: about six with amounts 0.1 … 7 on
/// macOS's own smooth scrolling, about five with 12 … 100 through Logi Options+ (measured
/// 2026-12-01 with a Logitech mouse). So with ⌘ a wheel zooms one step per burst: the first
/// event after a pause, or in the other direction, zooms and the rest of the burst doesn't.
struct ChartScrollInterpreter {
    /// Trackpad scrolling needed for one zoom step with ⌘ held.
    static let pointsPerZoomStep: CGFloat = 40
    /// Pinch magnification needed for one zoom step.
    static let magnificationPerZoomStep: CGFloat = 0.2
    /// A pause this long (seconds) between wheel events starts a new notch. Events within a
    /// notch came at most 0.074 s apart in the measurements.
    static let wheelNotchPause: Double = 0.12

    private var zoomScroll: CGFloat = 0
    private var magnification: CGFloat = 0
    /// The last ⌘ + wheel event: when, and which way (+1 up, −1 down).
    private var lastWheel: (time: Double, direction: Int)?

    /// A scroll event. With ⌘ the vertical amount zooms (up = in). Without ⌘, when the chart
    /// `isZoomed`: a sideways amount pans (a trackpad swipe; ⇧ + wheel arrives sideways from
    /// macOS), and so does a plain wheel's vertical amount, as ⇧ + wheel would (down = later
    /// frames). A trackpad's vertical swipe passes on.
    mutating func scroll(_ input: ChartInputEvent, isZoomed: Bool) -> ChartScrollAction {
        if input.command {
            guard input.deltaY != 0 else { return .zoom(steps: 0) }
            let direction = input.deltaY > 0 ? 1 : -1
            if input.isWheel { return .zoom(steps: wheelStep(direction: direction, time: input.time)) }
            zoomScroll += input.deltaY
            return .zoom(steps: Self.takeSteps(from: &zoomScroll, per: Self.pointsPerZoomStep))
        }
        zoomScroll = 0
        lastWheel = nil
        guard isZoomed else { return .none }
        if abs(input.deltaX) > abs(input.deltaY) { return .pan(points: input.deltaX) }
        if input.isWheel, input.deltaY != 0 { return .pan(points: input.deltaY) }
        return .none
    }

    /// A pinch event's magnification (positive = spreading fingers = zoom in).
    mutating func magnify(_ amount: CGFloat) -> ChartScrollAction {
        magnification += amount
        return .zoom(steps: Self.takeSteps(from: &magnification, per: Self.magnificationPerZoomStep))
    }

    /// One step for the first event of a notch, none for the rest of its burst.
    private mutating func wheelStep(direction: Int, time: Double) -> Int {
        defer { lastWheel = (time, direction) }
        guard let last = lastWheel, last.direction == direction,
              time - last.time < Self.wheelNotchPause else { return direction }
        return 0
    }

    /// Whole steps in `accumulated`, removed from it; the rest stays for the next event.
    private static func takeSteps(from accumulated: inout CGFloat, per unit: CGFloat) -> Int {
        let steps = Int(accumulated / unit)  // toward zero
        accumulated -= CGFloat(steps) * unit
        return steps
    }
}
