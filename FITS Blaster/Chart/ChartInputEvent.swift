//
//  ChartInputEvent.swift
//  FITS Blaster
//

import AppKit

/// What the chart needs from a scroll or magnify event, copied out of the `NSEvent`.
struct ChartInputEvent: Sendable, Equatable {
    enum Kind: Sendable { case scroll, magnify }
    let kind: Kind
    let deltaX: CGFloat
    let deltaY: CGFloat
    /// True for a trackpad or Magic Mouse (deltas in points), false for a mouse wheel.
    let precise: Bool
    let command: Bool
    let magnification: CGFloat

    init(_ event: NSEvent) {
        kind = event.type == .magnify ? .magnify : .scroll
        deltaX = kind == .scroll ? event.scrollingDeltaX : 0
        deltaY = kind == .scroll ? event.scrollingDeltaY : 0
        precise = kind == .scroll && event.hasPreciseScrollingDeltas
        command = event.modifierFlags.contains(.command)
        magnification = kind == .magnify ? event.magnification : 0
    }
}
