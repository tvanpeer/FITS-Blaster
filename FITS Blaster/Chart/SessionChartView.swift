//
//  SessionChartView.swift
//  FITS Blaster
//

import SwiftUI
import Charts

// MARK: - SessionChartView

/// Resizable strip below the main image showing the selected quality metric
/// plotted against load order for every frame in the session.
///
/// - Each dot is one frame, coloured by its canonical filter group.
/// - Dashed horizontal lines show the per-group median for the active metric.
/// - Tap a dot to select that frame in the main viewer.
/// - Drag across a range to select multiple frames and batch-reject them.
/// - Hover to see the frame under the pointer: its name, filter, state and measurements.
/// - Zoom with the header buttons, a pinch or ⌘ + scroll; scroll sideways when zoomed in.
struct SessionChartView: View {
    @Environment(ImageStore.self) private var store
    @Environment(AppSettings.self) private var settings
    @Environment(ViewerState.self) private var viewer

    @AppStorage("sessionChartMetric") private var selectedMetric: Metric = .qualityScore
    /// Subfolder paths whose entries are shown in the chart.
    /// Empty set means "All" — no folder filtering applied.
    @State private var selectedFolderPaths: Set<String> = []

    /// The chart's frames, points and medians, rebuilt from the store when they can have
    /// changed — not read from every frame while drawing (performance audit P3).
    @State private var data = SessionChartData()
    /// The zoomed-in part of the x-axis; nil shows every frame. Reset when folders are
    /// opened or removed; kept when the metric, bars/dots or folder chips change.
    @State private var zoom: ChartZoom?

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            ChartHeader(selectedMetric: $selectedMetric, zoom: $zoom, frameCount: data.entries.count)
            if store.isMultiFolder {
                Divider()
                FolderFilterStrip(selectedFolderPaths: $selectedFolderPaths)
            }
            Divider()
            if data.points.isEmpty {
                ChartPlaceholder(selectedMetric: selectedMetric)
            } else {
                ChartBody(data: data, selectedMetric: selectedMetric, zoom: $zoom)
            }
        }
        .background(.background)
        .onChange(of: store.activeFolderPaths) { _, newPaths in
            selectedFolderPaths = selectedFolderPaths.filter { newPaths.contains($0) }
            zoom = nil
        }
        // The chart keys ([ ] . , / by default), through ViewerState from the key monitor.
        .onChange(of: viewer.chartRequest) { _, request in
            guard let request else { return }
            let selectedFrame = store.selectedEntry.flatMap { data.frameNumber(of: $0.id) }
            let newZoom = ChartZoom.applying(request.command, to: zoom, frameCount: data.entries.count,
                                             selectedFrame: selectedFrame)
            if newZoom != zoom { zoom = newZoom }
        }
        // Rebuilt when the lists, the metric or the folder selection change…
        .onAppear { rebuild() }
        .onChange(of: store.listRevision) { _, _ in rebuild() }
        .onChange(of: selectedMetric) { _, _ in rebuild() }
        .onChange(of: selectedFolderPaths) { _, _ in rebuild() }
        // …and while a batch runs, every 250 ms (metrics arrive frame by frame), plus once
        // when it ends.
        .task(id: store.pipeline.isBatchProcessing) {
            rebuild()
            guard store.pipeline.isBatchProcessing else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: SessionChartData.refreshInterval)
                guard !Task.isCancelled else { return }
                rebuild()
            }
        }
    }

    private func rebuild() {
        data = SessionChartData.make(store: store, metric: selectedMetric, folderPaths: selectedFolderPaths)
    }
}

// MARK: - ChartHeader

private struct ChartHeader: View {
    @Binding var selectedMetric: Metric
    @Binding var zoom: ChartZoom?
    let frameCount: Int
    @Environment(AppSettings.self) private var settings
    @Environment(ImageStore.self) private var store
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Metric.allCases.filter { $0.contexts.contains(.chart) }) { metric in
                if selectedMetric == metric {
                    Button { selectedMetric = metric } label: {
                        Text(metric.shortLabel).scaledFont(size: 10)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.mini)
                    .help(metric.helpText)
                } else {
                    Button { selectedMetric = metric } label: {
                        Text(metric.shortLabel).scaledFont(size: 10)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .help(metric.helpText)
                }
            }

            Button(settings.chartUseBars ? "Switch to dots" : "Switch to bars",
                   systemImage: settings.chartUseBars ? "chart.bar.fill" : "circle.grid.3x3.fill") {
                settings.chartUseBars.toggle()
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .controlSize(.mini)
            .help(settings.chartUseBars ? "Switch to dots" : "Switch to bars")

            ChartZoomButtons(zoom: $zoom, frameCount: frameCount)

            Spacer()

            ForEach(store.activeFilterGroups) { group in
                HStack(spacing: 3) {
                    FilterLegendMark(group: group, showsShape: differentiateWithoutColor && !settings.chartUseBars)
                    Text(group.rawValue)
                        .scaledFont(size: 9)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 5)
    }
}

// MARK: - ChartPlaceholder

private struct ChartPlaceholder: View {
    let selectedMetric: Metric
    @Environment(ImageStore.self) private var store

    var body: some View {
        Text(message)
            .scaledFont(size: 10)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var message: String {
        if store.entries.isEmpty {
            "Open a folder with ⌘O to Blast through your session"
        } else if store.pipeline.isBatchProcessing {
            "Computing metrics…"
        } else {
            "No \(selectedMetric.displayName) data for this session"
        }
    }
}

// MARK: - ChartBody

private struct ChartBody: View {
    /// The frames, points, medians and y-range, built by `SessionChartData.make`.
    let data: SessionChartData
    let selectedMetric: Metric
    /// The zoomed-in part of the x-axis; nil shows every frame.
    @Binding var zoom: ChartZoom?

    @Environment(ImageStore.self) private var store
    @Environment(AppSettings.self) private var settings
    /// The app's text-size setting; axis labels take a Font, not the scaledFont modifier.
    @Environment(\.fontSizeMultiplier) private var fontScale
    /// macOS "Differentiate without color": a shape per filter group (step 10d).
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    @Environment(\.colorScheme) private var colorScheme

    @State private var dragStartX: CGFloat?
    @State private var dragCurrentX: CGFloat?
    @State private var pendingFlag: [ImageEntry] = []
    @State private var showFlagConfirm = false

    // MARK: - Body

    var body: some View {
        // Read everything outside the Chart{} builder: @ChartContentBuilder closures don't take part
        // in @Observable tracking, so changes read inside would not redraw (bars ↔ dots, 10d).
        let selectedID = store.selectedEntry?.id, flaggedIDs = store.flaggedEntryIDs
        let useBars = settings.chartUseBars
        let rejectedOpacity = settings.rejectedDotOpacity, dimmedOpacity = settings.dimmedDotOpacity
        let showsShapes = differentiateWithoutColor && !useBars  // shapes for dots only, not bars
        // Zoomed in, only the visible frames are drawn (two binary searches, not a pass).
        let xDomain = zoom?.domain(frameCount: data.entries.count)
            ?? ChartZoom.fullDomain(frameCount: data.entries.count)
        let shownPoints = data.points[zoom == nil ? data.points.indices : data.pointRange(in: xDomain)]
        Chart {
            ForEach(data.medians, id: \.group) { item in
                RuleMark(y: .value("Median", item.median))
                    .foregroundStyle(item.group.colour.opacity(0.40))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 4]))
            }

            ForEach(shownPoints, id: \.entry.id) { item in
                let isCursor = item.entry.id == selectedID
                let state = SessionChartData.DotState(
                    isCursor: isCursor,
                    isFlagged: flaggedIDs.contains(item.entry.id),
                    hasFlaggedFrames: !flaggedIDs.isEmpty,
                    isRejected: item.entry.isRejected)
                let opacity = SessionChartData.dotOpacity(state, rejectedOpacity: rejectedOpacity,
                                                          dimmedOpacity: dimmedOpacity)
                let colour: Color = isCursor ? .primary : item.entry.filterGroup.chartColour(
                    differentiateWithoutColor: showsShapes, colorScheme: colorScheme)

                if useBars {
                    BarMark(
                        x: .value("Frame", Double(item.index + 1)),
                        y: .value(selectedMetric.displayName, item.value)
                    )
                    .foregroundStyle(colour)
                    .opacity(opacity)
                } else if showsShapes {
                    PointMark(
                        x: .value("Frame", Double(item.index + 1)),
                        y: .value(selectedMetric.displayName, item.value)
                    )
                    .foregroundStyle(colour)
                    .symbol(item.entry.filterGroup.chartSymbol.shape)
                    .symbolSize(isCursor ? FilterSymbol.cursorDotSize : FilterSymbol.dotSize)
                    .opacity(opacity)
                } else {
                    PointMark(
                        x: .value("Frame", Double(item.index + 1)),
                        y: .value(selectedMetric.displayName, item.value)
                    )
                    .foregroundStyle(colour)
                    .symbolSize(isCursor ? 40 : 28)
                    .opacity(opacity)
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: ChartZoom.axisStride(
                visibleLength: xDomain.upperBound - xDomain.lowerBound))) { value in
                AxisGridLine().foregroundStyle(.secondary.opacity(0.25))
                // Font on the label, as on the y-axis: scaledFont on the Text cut numbers off ("1…").
                AxisValueLabel {
                    if let x = value.as(Double.self) {
                        Text(Metric.wholeNumberText(x))
                    }
                }
                .font(.system(size: (9 * fontScale).rounded()))
            }
        }
        // Points sit at their frame's index in data.entries; frames without a value
        // (still processing, no stars) have no point but still take a place (CODE_AUDIT §5.9).
        // The x-axis is a Double so a zoomed chart can start between frames.
        .chartXScale(domain: xDomain)
        // Zoomed in, a dot or bar cut by the edge stays inside the plot.
        .chartPlotStyle { $0.clipped() }
        .chartYScale(domain: data.yDomain)
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine().foregroundStyle(.secondary.opacity(0.25))
                AxisValueLabel().font(.system(size: (9 * fontScale).rounded()))
            }
        }
        .chartOverlay { proxy in
            GeometryReader { geo in
                dragHighlight(proxy: proxy, geo: geo)

                // The pointer's layer is its own view: hovering changes only its state, so
                // the chart's marks are not redrawn on every pointer move.
                ChartPointerLayer(
                    data: data, flaggedIDs: flaggedIDs, isDragging: dragStartX != nil,
                    zoom: $zoom, proxy: proxy, geo: geo,
                    onTap: { location in handleTap(at: location, proxy: proxy, geo: geo) },
                    onDragChanged: { startX, currentX in
                        dragStartX   = startX
                        dragCurrentX = currentX
                    },
                    onDragEnded: { startX, endX in
                        handleDragEnd(start: startX, end: endX, proxy: proxy, geo: geo)
                        dragStartX   = nil
                        dragCurrentX = nil
                    })

                dragTooltip(proxy: proxy, geo: geo)
            }
        }
        // VoiceOver: one element with a summary and an audio graph that steps through the
        // frames. The click-and-drag layer is for the pointer only; with VoiceOver frames are
        // selected in the sidebar (step 10a).
        // Zoomed in, arrow keys that move the selection past the edge scroll the chart to it,
        // in one jump.
        .onChange(of: selectedID) { _, newID in
            guard let current = zoom, let newID,
                  let frame = data.frameNumber(of: newID) else { return }
            let revealed = current.revealing(frame: frame, frameCount: data.entries.count)
            if revealed != current { zoom = revealed }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Session chart, \(selectedMetric.displayName)")
        .accessibilityValue(data.accessibilitySummary(metric: selectedMetric))
        .accessibilityChartDescriptor(SessionChartAudioGraph(
            metric: selectedMetric, points: data.audioGraphPoints(),
            frameCount: data.entries.count, yDomain: data.yDomain))
        .alert("Select \(pendingFlag.count) Frame\(pendingFlag.count == 1 ? "" : "s")?",
               isPresented: $showFlagConfirm) {
            Button("Select") {
                store.flagEntries(pendingFlag)
                pendingFlag = []
            }
            Button("Cancel", role: .cancel) { pendingFlag = [] }
        } message: {
            Text("The frames will be added to the selection. Switch to the Selected view to inspect and reject them.")
        }
    }

    // MARK: - Drag highlight

    @ViewBuilder
    private func dragHighlight(proxy: ChartProxy, geo: GeometryProxy) -> some View {
        if let startX = dragStartX, let currentX = dragCurrentX,
           let plotFrame = proxy.plotFrame {
            let plotRect = geo[plotFrame]
            let lo = max(plotRect.minX, min(startX, currentX))
            let hi = min(plotRect.maxX, max(startX, currentX))
            if hi > lo {
                Rectangle()
                    .fill(.blue.opacity(0.12))
                    .overlay { Rectangle().stroke(.blue.opacity(0.35), lineWidth: 1) }
                    .frame(width: hi - lo, height: plotRect.height)
                    .offset(x: lo, y: plotRect.minY)
                    .allowsHitTesting(false)
            }
        }
    }

    // MARK: - Gesture handlers

    private func handleTap(at location: CGPoint, proxy: ChartProxy, geo: GeometryProxy) {
        guard let frameNumber = proxy.frameNumber(atOverlayX: location.x, in: geo),
              let entry = data.entry(atFrame: frameNumber) else { return }
        store.selectedEntry = entry
    }

    // MARK: - Drag tooltip

    private func hoveredInfo(proxy: ChartProxy, geo: GeometryProxy) -> (label: String, x: CGFloat)? {
        guard let currentX = dragCurrentX, let plotRect = proxy.plotRect(in: geo),
              let frameNumber = proxy.frameNumber(
                  atOverlayX: min(max(currentX, plotRect.minX), plotRect.maxX), in: geo),
              let entry = data.entry(atFrame: frameNumber),
              let value = selectedMetric.value(from: entry.metrics) else { return nil }
        let label = "\(selectedMetric.shortLabel): \(selectedMetric.formattedValue(value))"
        let clampedX = max(50, min(currentX, geo.size.width - 50))
        return (label: label, x: clampedX)
    }

    @ViewBuilder
    private func dragTooltip(proxy: ChartProxy, geo: GeometryProxy) -> some View {
        if let info = hoveredInfo(proxy: proxy, geo: geo) {
            Text(info.label)
                .scaledFont(size: 10)
                .foregroundStyle(.primary)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(.regularMaterial, in: .rect(cornerRadius: 4))
                .fixedSize()
                .position(x: info.x, y: 14)
                .allowsHitTesting(false)
        }
    }

    private func handleDragEnd(start: CGFloat, end: CGFloat,
                               proxy: ChartProxy, geo: GeometryProxy) {
        guard abs(end - start) > 6, let plotRect = proxy.plotRect(in: geo) else { return }
        // Kept inside the plot: zoomed in, a drag past the edge doesn't reach hidden frames.
        let minX = max(plotRect.minX, min(start, end))
        let maxX = min(plotRect.maxX, max(start, end))

        guard let startFrame = proxy.frameNumber(atOverlayX: minX, in: geo),
              let endFrame   = proxy.frameNumber(atOverlayX: maxX, in: geo) else { return }

        let candidates = data.flagCandidates(fromFrame: startFrame, toFrame: endFrame)
        guard !candidates.isEmpty else { return }
        pendingFlag     = candidates
        showFlagConfirm = true
    }
}
