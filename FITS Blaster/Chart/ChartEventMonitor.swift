//
//  ChartEventMonitor.swift
//  FITS Blaster
//
//  SwiftUI on macOS has no modifier for scroll-wheel or pinch events on an arbitrary view,
//  and the chart's pointer layer sits on top of the chart, so it must catch them itself.
//  This is a local event monitor for scroll and magnify events, installed only while the
//  pointer is over the chart and removed when it leaves or the layer goes away.
//

import AppKit

@MainActor
final class ChartEventMonitor {
    /// Called for each scroll or magnify event while installed; returns true to consume the
    /// event, false to pass it on. Replaced by the layer on every update, so it sees current
    /// state.
    var handler: ((ChartInputEvent) -> Bool)?

    private var monitor: Any?

    /// Starts listening (no-op when already listening).
    func install() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.scrollWheel, .magnify]) { [weak self] event in
            // Local monitors run on the main thread.
            let input = ChartInputEvent(event)
            let consumed = MainActor.assumeIsolated { self?.handler?(input) ?? false }
            return consumed ? nil : event
        }
    }

    /// Stops listening.
    func remove() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
    }
}
