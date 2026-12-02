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
    /// True for a mouse wheel: its events carry no gesture phase. A trackpad's and a Magic
    /// Mouse's do (began, changed, ended, momentum). Mouse drivers such as Logi Options+ can
    /// make a wheel's deltas "precise", so `hasPreciseScrollingDeltas` can't tell them apart.
    let isWheel: Bool
    /// When the event happened, in seconds (`NSEvent.timestamp`).
    let time: Double
    let command: Bool
    let magnification: CGFloat

    /// A scroll event with these values (tests, and what `init(_:)` fills in).
    init(scrollX deltaX: CGFloat, y deltaY: CGFloat, isWheel: Bool, command: Bool, time: Double) {
        kind = .scroll
        self.deltaX = deltaX
        self.deltaY = deltaY
        self.isWheel = isWheel
        self.command = command
        self.time = time
        magnification = 0
    }

    init(_ event: NSEvent) {
        kind = event.type == .magnify ? .magnify : .scroll
        deltaX = kind == .scroll ? event.scrollingDeltaX : 0
        deltaY = kind == .scroll ? event.scrollingDeltaY : 0
        isWheel = kind == .scroll && event.phase.isEmpty && event.momentumPhase.isEmpty
        time = event.timestamp
        command = event.modifierFlags.contains(.command)
        magnification = kind == .magnify ? event.magnification : 0
    }
}
