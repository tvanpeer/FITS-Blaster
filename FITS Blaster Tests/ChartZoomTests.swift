//
//  ChartZoomTests.swift
//  FITS Blaster Tests
//
//  The session chart's zoom: the visible range, zoom steps and limits, panning, keeping
//  the selected frame in view, the axis step, the points drawn when zoomed, the chart
//  keys, and how scroll and pinch events turn into zoom steps and sideways moves.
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

    // MARK: - Keys

    /// Zoomed in to 20 frames showing 0…20 of a 300-frame chart.
    private func narrowZoom() throws -> ChartZoom {
        var zoom = try #require(ChartZoom.zoomedIn(from: nil, anchor: 0, frameCount: 299))
        for _ in 0..<10 { zoom = ChartZoom.zoomedIn(from: zoom, anchor: 0, frameCount: 299) ?? zoom }
        return zoom
    }

    @Test("The scroll keys move a quarter of the visible width; unzoomed they do nothing")
    func scrollKeys() throws {
        let zoom = try narrowZoom().panned(by: 100, frameCount: 299)   // 100…120
        let right = ChartZoom.applying(.scrollRight, to: zoom, frameCount: 299, selectedFrame: nil)
        #expect(right?.domain(frameCount: 299) == 105...125)
        let left = ChartZoom.applying(.scrollLeft, to: zoom, frameCount: 299, selectedFrame: nil)
        #expect(left?.domain(frameCount: 299) == 95...115)
        #expect(ChartZoom.applying(.scrollRight, to: nil, frameCount: 299, selectedFrame: nil) == nil)
    }

    @Test("Show all goes back to every frame")
    func showAllKey() throws {
        #expect(ChartZoom.applying(.showAll, to: try narrowZoom(), frameCount: 299, selectedFrame: 5) == nil)
    }

    @Test("The zoom keys zoom around the selected frame when it's visible, else the middle")
    func zoomKeys() throws {
        // Everything shown (0…300): the selected frame 240 stays where it is on screen.
        let around = try #require(ChartZoom.applying(.zoomIn, to: nil, frameCount: 299, selectedFrame: 240))
        let domain = around.domain(frameCount: 299)
        #expect(abs((240 - domain.lowerBound) / (domain.upperBound - domain.lowerBound) - 0.8) < 1e-9)
        // Selected frame outside the view: zoom around the middle, don't jump to it.
        let zoom = try narrowZoom().panned(by: 100, frameCount: 299)   // 100…120, middle 110
        let outside = try #require(ChartZoom.applying(.zoomOut, to: zoom, frameCount: 299, selectedFrame: 3))
        let wider = outside.domain(frameCount: 299)
        #expect(abs((wider.lowerBound + wider.upperBound) / 2 - 110) < 1e-9)
        #expect(ChartZoom.applying(.zoomOut, to: nil, frameCount: 299, selectedFrame: nil) == nil)
    }

    // MARK: - Scroll and pinch

    /// The zoom steps of ⌘ + wheel events (time in seconds, vertical amount).
    private func wheelSteps(_ events: [(Double, CGFloat)]) -> [Int] {
        var interpreter = ChartScrollInterpreter()
        return events.map { time, deltaY in
            let action = interpreter.scroll(ChartInputEvent(scrollX: 0, y: deltaY, isWheel: true,
                                                            command: true, time: time), isZoomed: true)
            guard case .zoom(let steps) = action else { return 99 }
            return steps
        }
    }

    @Test("⌘ + wheel, macOS smooth scrolling: one step per notch (events measured 2026-12-01)")
    func wheelZoomSmooth() {
        // Two notches down, then two up; each notch a burst of ~6 events 15–35 ms apart.
        let steps = wheelSteps([
            (0.000, -0.10), (0.031, -0.93), (0.049, -3.48), (0.074, -5.19), (0.091, -6.13), (0.124, -6.77),
            (0.841, -0.10), (0.874, -4.94), (0.895, -5.64), (0.915, -13.51), (0.941, -7.64),
            (1.141, 0.10), (1.157, 0.93), (1.174, 3.82), (1.207, 11.85), (1.224, 7.00), (1.261, 7.56),
            (1.724, 0.10), (1.740, 0.92), (1.774, 3.57), (1.791, 5.28),
        ])
        #expect(steps.reduce(0, +) == 0)
        #expect(steps.filter { $0 != 0 } == [-1, -1, 1, 1])
    }

    @Test("⌘ + wheel through Logi Options+: one step per notch (events measured 2026-12-01)")
    func wheelZoomLogi() {
        // Bursts of 12 … 206 point events up to 74 ms apart, each notch in one direction.
        let steps = wheelSteps([
            (0.000, -13), (0.014, -13), (0.045, -49), (0.082, -94), (0.156, -103),
            (0.472, 12), (0.509, 13), (0.527, 103), (0.579, 206), (0.606, 102),
            (1.334, -12), (1.371, -13), (1.402, -54), (1.435, -103), (1.454, -103),
        ])
        #expect(steps.filter { $0 != 0 } == [-1, 1, -1])
    }

    @Test("⌘ + a classic wheel (one event per notch): one step per notch")
    func wheelZoomClassic() {
        #expect(wheelSteps([(0, 1), (0.3, 1), (0.6, -1)]) == [1, 1, -1])
    }

    @Test("A trackpad with ⌘ adds up until 40 points make a step")
    func trackpadZoom() {
        var interpreter = ChartScrollInterpreter()
        #expect(interpreter.scroll(ChartInputEvent(scrollX: 0, y: 25, isWheel: false, command: true, time: 0), isZoomed: false) == .zoom(steps: 0))
        #expect(interpreter.scroll(ChartInputEvent(scrollX: 0, y: 25, isWheel: false, command: true, time: 0.01), isZoomed: false) == .zoom(steps: 1))
        #expect(interpreter.scroll(ChartInputEvent(scrollX: 0, y: 90, isWheel: false, command: true, time: 0.02), isZoomed: true) == .zoom(steps: 2))
    }

    @Test("Without ⌘, zoomed: a sideways amount pans, and a plain wheel's vertical amount too")
    func scrollPan() {
        var interpreter = ChartScrollInterpreter()
        // Trackpad swipe sideways; ⇧ + wheel (arrives sideways).
        #expect(interpreter.scroll(ChartInputEvent(scrollX: 12, y: 2, isWheel: false, command: false, time: 0), isZoomed: true) == .pan(points: 12))
        #expect(interpreter.scroll(ChartInputEvent(scrollX: -13, y: 0, isWheel: true, command: false, time: 0.1), isZoomed: true) == .pan(points: -13))
        // Plain wheel: down (negative) moves like ⇧ + wheel down, towards later frames.
        #expect(interpreter.scroll(ChartInputEvent(scrollX: 0, y: -5.2, isWheel: true, command: false, time: 0.2), isZoomed: true) == .pan(points: -5.2))
        #expect(interpreter.scroll(ChartInputEvent(scrollX: 0, y: 103, isWheel: true, command: false, time: 0.3), isZoomed: true) == .pan(points: 103))
    }

    @Test("Passed on: a trackpad's vertical swipe, and anything when not zoomed")
    func scrollPassOn() {
        var interpreter = ChartScrollInterpreter()
        #expect(interpreter.scroll(ChartInputEvent(scrollX: 2, y: 12, isWheel: false, command: false, time: 0), isZoomed: true) == .none)
        #expect(interpreter.scroll(ChartInputEvent(scrollX: 0, y: -5, isWheel: true, command: false, time: 0.1), isZoomed: false) == .none)
        #expect(interpreter.scroll(ChartInputEvent(scrollX: 12, y: 0, isWheel: false, command: false, time: 0.2), isZoomed: false) == .none)
    }

    @Test("A pinch zooms one step per 0.2 magnification, both ways")
    func pinch() {
        var interpreter = ChartScrollInterpreter()
        #expect(interpreter.magnify(0.15) == .zoom(steps: 0))
        #expect(interpreter.magnify(0.10) == .zoom(steps: 1))
        #expect(interpreter.magnify(-0.50) == .zoom(steps: -2))
    }
}
