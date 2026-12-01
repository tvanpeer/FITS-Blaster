//
//  ChartPointerLayer.swift
//  FITS Blaster
//

import SwiftUI
import Charts

/// The chart's pointer layer: click to select a frame, drag to select a range, the hover
/// panel with the frame under the pointer, and zooming and scrolling with a pinch, ⌘ + scroll
/// and sideways scrolling. The hover position is this view's own state, so moving the pointer
/// redraws this layer only, not the chart's marks. This layer sits on top of the chart, so it
/// handles scroll and pinch events itself (`ChartEventMonitor`), only while the pointer is
/// over it.
struct ChartPointerLayer: View {
    let data: SessionChartData
    let flaggedIDs: Set<UUID>
    /// True while a range is dragged; the drag tooltip shows instead of the hover panel.
    let isDragging: Bool
    /// The zoomed-in part of the x-axis; nil shows every frame.
    @Binding var zoom: ChartZoom?
    let proxy: ChartProxy
    let geo: GeometryProxy
    let onTap: (CGPoint) -> Void
    let onDragChanged: (_ startX: CGFloat, _ currentX: CGFloat) -> Void
    let onDragEnded: (_ startX: CGFloat, _ endX: CGFloat) -> Void

    @State private var pointer: CGPoint?
    @State private var panelSize: CGSize = .zero
    @State private var events = ChartEventMonitor()
    @State private var interpreter = ChartScrollInterpreter()

    /// Distance between the pointer and the panel.
    private static let pointerGap: CGFloat = 12

    var body: some View {
        // The monitor calls back into this view's current values (zoom, layout). `_ = …` is
        // not allowed in a view builder.
        // swiftlint:disable:next redundant_discardable_let
        let _ = events.handler = { input in handle(input) }
        Rectangle()
            .fill(.clear)
            .contentShape(Rectangle())
            .onTapGesture { location in onTap(location) }
            .gesture(
                DragGesture(minimumDistance: 6)
                    .onChanged { value in onDragChanged(value.startLocation.x, value.location.x) }
                    .onEnded { value in onDragEnded(value.startLocation.x, value.location.x) }
            )
            .onContinuousHover { phase in
                switch phase {
                case .active(let location):
                    pointer = location
                    events.install()
                case .ended:
                    pointer = nil
                    events.remove()
                }
            }
            .onDisappear { events.remove() }
            .overlay(alignment: .topLeading) {
                if !isDragging, let pointer, let info = hoverInfo(at: pointer) {
                    ChartHoverPanel(info: info)
                        .onGeometryChange(for: CGSize.self) { $0.size } action: { panelSize = $0 }
                        .offset(panelOffset(for: pointer))
                        .allowsHitTesting(false)
                }
            }
    }

    /// The frame under the pointer's horizontal position, as a click there would select it.
    private func hoverInfo(at location: CGPoint) -> ChartHoverInfo? {
        guard let plotRect = proxy.plotRect(in: geo), plotRect.contains(location),
              let frameNumber = proxy.frameNumber(atOverlayX: location.x, in: geo)
        else { return nil }
        return data.hoverInfo(atFrame: frameNumber, flaggedIDs: flaggedIDs)
    }

    /// Below right of the pointer; to the left near the right edge, and above when there
    /// is no room below (it may then reach over the image above the chart).
    private func panelOffset(for pointer: CGPoint) -> CGSize {
        let gap = Self.pointerGap
        var x = pointer.x + gap
        if x + panelSize.width > geo.size.width { x = pointer.x - gap - panelSize.width }
        x = max(0, x)
        var y = pointer.y + gap
        if y + panelSize.height > geo.size.height { y = pointer.y - gap - panelSize.height }
        return CGSize(width: x, height: y)
    }

    // MARK: - Scroll and pinch

    /// Zooms or pans for a scroll or pinch over the chart; true when the event was used.
    private func handle(_ input: ChartInputEvent) -> Bool {
        let frameCount = data.entries.count
        let action = switch input.kind {
        case .magnify: interpreter.magnify(input.magnification)
        case .scroll:  interpreter.scroll(deltaX: input.deltaX, deltaY: input.deltaY,
                                          precise: input.precise, command: input.command,
                                          isZoomed: zoom != nil)
        }
        switch action {
        case .none:
            return false
        case .zoom(let steps):
            guard steps != 0 else { return true }
            let anchor = pointer.flatMap { proxy.xValue(atOverlayX: $0.x, in: geo) }
                ?? (zoom?.domain(frameCount: frameCount) ?? ChartZoom.fullDomain(frameCount: frameCount))
                    .lowerBound
            var newZoom = zoom
            for _ in 0..<abs(steps) {
                newZoom = steps > 0
                    ? ChartZoom.zoomedIn(from: newZoom, anchor: anchor, frameCount: frameCount)
                    : ChartZoom.zoomedOut(from: newZoom, anchor: anchor, frameCount: frameCount)
            }
            if newZoom != zoom { zoom = newZoom }
            return true
        case .pan(let points):
            guard let current = zoom, let plotRect = proxy.plotRect(in: geo), plotRect.width > 0
            else { return false }
            let domain = current.domain(frameCount: frameCount)
            let framesPerPoint = (domain.upperBound - domain.lowerBound) / plotRect.width
            let moved = current.panned(by: -points * framesPerPoint, frameCount: frameCount)
            if moved != current { zoom = moved }
            return true
        }
    }
}
