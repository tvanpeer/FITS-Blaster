//
//  ChartPointerLayer.swift
//  FITS Blaster
//

import SwiftUI
import Charts

/// The chart's pointer layer: click to select a frame, drag to select a range, and the
/// hover panel with the frame under the pointer. The hover position is this view's own
/// state, so moving the pointer redraws this layer only, not the chart's marks.
struct ChartPointerLayer: View {
    let data: SessionChartData
    let flaggedIDs: Set<UUID>
    /// True while a range is dragged; the drag tooltip shows instead of the hover panel.
    let isDragging: Bool
    let proxy: ChartProxy
    let geo: GeometryProxy
    let onTap: (CGPoint) -> Void
    let onDragChanged: (_ startX: CGFloat, _ currentX: CGFloat) -> Void
    let onDragEnded: (_ startX: CGFloat, _ endX: CGFloat) -> Void

    @State private var pointer: CGPoint?
    @State private var panelSize: CGSize = .zero

    /// Distance between the pointer and the panel.
    private static let pointerGap: CGFloat = 12

    var body: some View {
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
                case .active(let location): pointer = location
                case .ended:                pointer = nil
                }
            }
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
        guard let plotFrame = proxy.plotFrame else { return nil }
        let plotRect = geo[plotFrame]
        guard plotRect.contains(location),
              let frameNumber: Int = proxy.value(atX: location.x - plotRect.minX, as: Int.self)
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
}
