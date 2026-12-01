//
//  ChartZoomTests.swift
//  FITS Blaster Tests
//
//  The session chart's zoom: the visible range, zoom steps and limits, panning, keeping
//  the selected frame in view, the axis step, the points drawn when zoomed, and how
//  scroll and pinch events turn into zoom steps and sideways moves.
//

import CoreGraphics
import Foundation
import Testing
@testable import FITS_Blaster

@MainActor
struct ChartZoomTests {

    private func width(_ range: ClosedRange<Double>) -> Double {
        range.upperBound - range.lowerBound
    }

    // MARK: - Zoom steps

    @Test("The whole chart runs from 0 to the frame count + 1, at least 0…2")
    func fullDomain() {
        #expect(ChartZoom.fullDomain(frameCount: 100) == 0...101)
        #expect(ChartZoom.fullDomain(frameCount: 0) == 0...2)
    }

    @Test("Zooming in divides the width by 1.5 around the anchor, which stays in place")
    func zoomInAroundAnchor() throws {
        let zoom = try #require(ChartZoom.zoomedIn(from: nil, anchor: 30, frameCount: 99))
        let domain = zoom.domain(frameCount: 99)
        #expect(abs(width(domain) - 100 / 1.5) < 1e-9)
        // The anchor was 30 % of the way across; it still is.
        #expect(abs((30 - domain.lowerBound) / width(domain) - 0.3) < 1e-9)
    }

    @Test("Zooming in stops at 20 frames across")
    func zoomInLimit() {
        var zoom: ChartZoom?
        for _ in 0..<20 { zoom = ChartZoom.zoomedIn(from: zoom, anchor: 50, frameCount: 99) }
        #expect(zoom.map { width($0.domain(frameCount: 99)) } == ChartZoom.minimumFrames)
        #expect(!ChartZoom.canZoomIn(zoom, frameCount: 99))
        #expect(ChartZoom.canZoomIn(nil, frameCount: 99))
    }

    @Test("A chart of 20 frames or fewer doesn't zoom")
    func smallChart() {
        #expect(ChartZoom.zoomedIn(from: nil, anchor: 5, frameCount: 18) == nil)
        #expect(!ChartZoom.canZoomIn(nil, frameCount: 18))
    }

    @Test("Zooming out multiplies the width by 1.5 and ends at everything (nil)")
    func zoomOut() throws {
        let one = try #require(ChartZoom.zoomedIn(from: nil, anchor: 50, frameCount: 99))
        let two = try #require(ChartZoom.zoomedIn(from: one, anchor: 50, frameCount: 99))
        let back = try #require(ChartZoom.zoomedOut(from: two, anchor: 50, frameCount: 99))
        #expect(abs(width(back.domain(frameCount: 99)) - width(one.domain(frameCount: 99))) < 1e-9)
        #expect(ChartZoom.zoomedOut(from: one, anchor: 50, frameCount: 99) == nil)
        #expect(ChartZoom.zoomedOut(from: nil, anchor: 50, frameCount: 99) == nil)
    }

    @Test("Zooming in near an edge stays inside the chart")
    func zoomAtEdge() throws {
        let zoom = try #require(ChartZoom.zoomedIn(from: nil, anchor: 100, frameCount: 99))
        let domain = zoom.domain(frameCount: 99)
        #expect(domain.upperBound <= 100)
        #expect(domain.lowerBound >= 0)
    }

    // MARK: - Pan and follow

    @Test("Panning moves the visible part and stops at both ends")
    func pan() throws {
        let zoom = try #require(ChartZoom.zoomedIn(from: nil, anchor: 50, frameCount: 99))
        let start = zoom.domain(frameCount: 99)
        let moved = zoom.panned(by: 5, frameCount: 99).domain(frameCount: 99)
        #expect(abs(moved.lowerBound - start.lowerBound - 5) < 1e-9)
        #expect(zoom.panned(by: -1000, frameCount: 99).domain(frameCount: 99).lowerBound == 0)
        #expect(zoom.panned(by: 1000, frameCount: 99).domain(frameCount: 99).upperBound == 100)
    }

    @Test("Frames removed while zoomed: the visible part stays inside the smaller chart")
    func fewerFrames() throws {
        let zoom = try #require(ChartZoom.zoomedIn(from: nil, anchor: 200, frameCount: 199))
            .panned(by: 1000, frameCount: 199)
        let domain = zoom.domain(frameCount: 60)
        #expect(domain.upperBound == 61)
        #expect(domain.lowerBound >= 0)
    }

    @Test("A selected frame outside the view is scrolled into it in one jump; inside, nothing moves")
    func reveal() throws {
        var zoom = try #require(ChartZoom.zoomedIn(from: nil, anchor: 0, frameCount: 299))
        for _ in 0..<10 { zoom = ChartZoom.zoomedIn(from: zoom, anchor: 0, frameCount: 299) ?? zoom }
        let start = zoom.domain(frameCount: 299)     // 0…20
        #expect(zoom.revealing(frame: 10, frameCount: 299) == zoom)
        let right = zoom.revealing(frame: 150, frameCount: 299).domain(frameCount: 299)
        #expect(right.upperBound == 151)
        #expect(width(right) == width(start))
        let back = zoom.revealing(frame: 150, frameCount: 299).revealing(frame: 3, frameCount: 299)
        #expect(back.domain(frameCount: 299).lowerBound == 2)
    }

    // MARK: - Axis

    @Test("About ten axis labels on 1, 2 or 5 × a power of ten, at least every frame")
    func axisStride() {
        #expect(ChartZoom.axisStride(visibleLength: 20) == 2)
        #expect(ChartZoom.axisStride(visibleLength: 8) == 1)
        #expect(ChartZoom.axisStride(visibleLength: 101) == 20)
        #expect(ChartZoom.axisStride(visibleLength: 465) == 50)
        #expect(ChartZoom.axisStride(visibleLength: 1000) == 100)
    }

    // MARK: - Points drawn

    private func chartData(values: [Float?]) -> SessionChartData {
        let entries = values.enumerated().map { index, fwhm in
            let e = ImageEntry(url: URL(fileURLWithPath: "/data/\(index).fits"))
            e.isProcessing = false
            e.metrics = FrameMetrics(fwhm: fwhm, eccentricity: 0.1, snr: 50, starCount: 100,
                                     qualityScore: 70, skyBackground: nil, psfSignalWeight: nil)
            return e
        }
        return SessionChartData(entries: entries, points: entries.enumerated().compactMap { index, entry in
            entry.metrics?.fwhm.map { (index: index, entry: entry, value: Double($0)) }
        })
    }

    @Test("Zoomed in, the visible points plus one on each side are drawn")
    func visiblePoints() {
        let data = chartData(values: Array(repeating: 2, count: 50))
        // Frames 10…20 visible (x = frame number) → indices 9…19, plus 8 and 20.
        #expect(data.points[data.pointRange(in: 10...20)].map(\.index) == Array(8...20))
        #expect(data.points[data.pointRange(in: 0...3)].map(\.index) == [0, 1, 2, 3])
        #expect(data.points[data.pointRange(in: 49...51)].map(\.index) == [47, 48, 49])
    }

    @Test("Frames without a value have no point; the range still finds its neighbours")
    func visiblePointsWithGaps() {
        let data = chartData(values: [2, nil, nil, nil, 2, 2, nil, 2])
        // Points at indices 0, 4, 5, 7 (x = 1, 5, 6, 8). Visible 2…4: none inside, one each side.
        #expect(data.points[data.pointRange(in: 2...4)].map(\.index) == [0, 4])
        #expect(SessionChartData().pointRange(in: 0...10).isEmpty)
    }

    @Test("The frame number of a frame, nil when it's not in the chart")
    func frameNumberOfEntry() {
        let data = chartData(values: [2, 2, 2])
        #expect(data.frameNumber(of: data.entries[2].id) == 3)
        #expect(data.frameNumber(of: UUID()) == nil)
    }

    // MARK: - Scroll and pinch

    @Test("A mouse wheel with ⌘ zooms one step per notch: up in, down out")
    func wheelZoom() {
        var interpreter = ChartScrollInterpreter()
        #expect(interpreter.scroll(deltaX: 0, deltaY: 1, precise: false, command: true, isZoomed: false) == .zoom(steps: 1))
        #expect(interpreter.scroll(deltaX: 0, deltaY: -3, precise: false, command: true, isZoomed: true) == .zoom(steps: -1))
    }

    @Test("A trackpad with ⌘ adds up until 40 points make a step")
    func trackpadZoom() {
        var interpreter = ChartScrollInterpreter()
        #expect(interpreter.scroll(deltaX: 0, deltaY: 25, precise: true, command: true, isZoomed: false) == .zoom(steps: 0))
        #expect(interpreter.scroll(deltaX: 0, deltaY: 25, precise: true, command: true, isZoomed: false) == .zoom(steps: 1))
        #expect(interpreter.scroll(deltaX: 0, deltaY: 90, precise: true, command: true, isZoomed: true) == .zoom(steps: 2))
    }

    @Test("Without ⌘: sideways scrolling pans when zoomed; vertical or not zoomed passes on")
    func scrollPan() {
        var interpreter = ChartScrollInterpreter()
        #expect(interpreter.scroll(deltaX: 12, deltaY: 2, precise: true, command: false, isZoomed: true) == .pan(points: 12))
        #expect(interpreter.scroll(deltaX: 2, deltaY: 12, precise: true, command: false, isZoomed: true) == .none)
        #expect(interpreter.scroll(deltaX: 12, deltaY: 0, precise: true, command: false, isZoomed: false) == .none)
    }

    @Test("A pinch zooms one step per 0.2 magnification, both ways")
    func pinch() {
        var interpreter = ChartScrollInterpreter()
        #expect(interpreter.magnify(0.15) == .zoom(steps: 0))
        #expect(interpreter.magnify(0.10) == .zoom(steps: 1))
        #expect(interpreter.magnify(-0.50) == .zoom(steps: -2))
    }
}
