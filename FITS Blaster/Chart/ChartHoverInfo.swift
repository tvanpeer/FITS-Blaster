//
//  ChartHoverInfo.swift
//  FITS Blaster
//
//  What the session chart's hover panel shows for one frame. Built by
//  `SessionChartData.hoverInfo(atFrame:flaggedIDs:)`, outside the view, so it can be tested.
//

import Foundation

/// What the hover panel shows for one frame: its number on the x-axis, file name, filter
/// and state, and every measurement it has.
struct ChartHoverInfo: Equatable {
    struct Row: Equatable, Hashable {
        let label: String
        let value: String
    }

    /// 1-based, as on the x-axis.
    let frameNumber: Int
    let fileName: String
    /// The filter group, plus " · Flagged" or " · Rejected" when that applies.
    let statusLine: String
    /// The measurements in `metrics` order; a frame without a value for one leaves it out.
    let rows: [Row]
    /// Shown instead of the rows when there are none.
    let emptyMessage: String

    /// The order of the measurements in the panel: the score first.
    static let metrics: [Metric] = [.qualityScore, .fwhm, .eccentricity, .snr,
                                    .starCount, .skyBackground, .psfSignalWeight]

    /// The measurement rows for `frameMetrics`, formatted as in the status chips. The score
    /// is left out when none of the measurements it is made from exists (metrics off).
    static func rows(for frameMetrics: FrameMetrics?) -> [Row] {
        guard let frameMetrics else { return [] }
        let hasScoreInputs = frameMetrics.fwhm != nil || frameMetrics.eccentricity != nil
            || frameMetrics.snr != nil || frameMetrics.starCount != nil
        return metrics.compactMap { metric in
            if metric == .qualityScore && !hasScoreInputs { return nil }
            guard let value = metric.value(from: frameMetrics) else { return nil }
            return Row(label: metric.shortLabel, value: metric.chipValue(from: value))
        }
    }
}
