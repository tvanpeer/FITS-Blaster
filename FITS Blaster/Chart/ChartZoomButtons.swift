//
//  ChartZoomButtons.swift
//  FITS Blaster
//

import SwiftUI

/// Zoom out, zoom in and Show All for the session chart's header. The buttons zoom around
/// the middle of what's visible; a pinch or ⌘ + scroll zooms around the pointer.
struct ChartZoomButtons: View {
    @Binding var zoom: ChartZoom?
    let frameCount: Int
    @Environment(AppSettings.self) private var settings

    var body: some View {
        HStack(spacing: 2) {
            Button("Zoom Out", systemImage: "minus.magnifyingglass") {
                zoom = ChartZoom.zoomedOut(from: zoom, anchor: centre, frameCount: frameCount)
            }
            .disabled(zoom == nil)
            .help("Zoom out (\(settings.chartZoomOutKey), or ⌘ + scroll or pinch over the chart)")

            Button("Zoom In", systemImage: "plus.magnifyingglass") {
                zoom = ChartZoom.zoomedIn(from: zoom, anchor: centre, frameCount: frameCount)
            }
            .disabled(!ChartZoom.canZoomIn(zoom, frameCount: frameCount))
            .help("Zoom in (\(settings.chartZoomInKey), or ⌘ + scroll or pinch over the chart); "
                  + "\(settings.chartScrollLeftKey) and \(settings.chartScrollRightKey) or scrolling move")

            Button("Show All Frames", systemImage: "arrow.left.and.right") {
                zoom = nil
            }
            .disabled(zoom == nil)
            .help("Show all frames (\(settings.chartShowAllKey))")
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.borderless)
        .controlSize(.mini)
    }

    /// The middle of the visible part.
    private var centre: Double {
        let domain = zoom?.domain(frameCount: frameCount) ?? ChartZoom.fullDomain(frameCount: frameCount)
        return (domain.lowerBound + domain.upperBound) / 2
    }
}
