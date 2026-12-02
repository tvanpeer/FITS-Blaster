//
//  AppSettings.swift
//  FITS Blaster
//
//  Created by Tom van Peer on 01/03/2026.
//

import SwiftUI

/// User-configurable settings for key bindings, image sizes, and quality metrics.
/// All properties auto-save to UserDefaults on every change.
@Observable
@MainActor
final class AppSettings {

    // MARK: - Navigation & Action Key Bindings

    var prevImageKey: String = "↑" {
        didSet { UserDefaults.standard.set(prevImageKey, forKey: "prevImageKey") }
    }
    var nextImageKey: String = "↓" {
        didSet { UserDefaults.standard.set(nextImageKey, forKey: "nextImageKey") }
    }
    var rejectKey: String = "x" {
        didSet { UserDefaults.standard.set(rejectKey, forKey: "rejectKey") }
    }
    var undoKey: String = "u" {
        didSet { UserDefaults.standard.set(undoKey, forKey: "undoKey") }
    }
    /// When true, the reject key acts as a toggle: rejects non-rejected frames and
    /// undoes rejection for already-rejected frames. The separate undo key is then unused.
    var useToggleReject: Bool = false {
        didSet { UserDefaults.standard.set(useToggleReject, forKey: "useToggleReject") }
    }
    var firstImageKey: String = "⇱" {
        didSet { UserDefaults.standard.set(firstImageKey, forKey: "firstImageKey") }
    }
    var lastImageKey: String = "⇲" {
        didSet { UserDefaults.standard.set(lastImageKey, forKey: "lastImageKey") }
    }
    var toggleModeKey: String = "g" {
        didSet { UserDefaults.standard.set(toggleModeKey, forKey: "toggleModeKey") }
    }
    var removeKey: String = "r" {
        didSet { UserDefaults.standard.set(removeKey, forKey: "removeKey") }
    }
    var debayerKey: String = "c" {
        didSet { UserDefaults.standard.set(debayerKey, forKey: "debayerKey") }
    }
    var flagKey: String = "f" {
        didSet { UserDefaults.standard.set(flagKey, forKey: "flagKey") }
    }
    var deflagAllKey: String = "d" {
        didSet { UserDefaults.standard.set(deflagAllKey, forKey: "deflagAllKey") }
    }
    var playPauseKey: String = "p" {
        didSet { UserDefaults.standard.set(playPauseKey, forKey: "playPauseKey") }
    }
    var flipKey: String = "v" {
        didSet { UserDefaults.standard.set(flipKey, forKey: "flipKey") }
    }

    // MARK: - Zoom Key Bindings (plain keys; pan is ⌥ + arrow keys)

    /// With "=" (the default) the "+" key zooms in too: on a US keyboard it's the same key.
    var zoomInKey: String = "=" {
        didSet { UserDefaults.standard.set(zoomInKey, forKey: "zoomInKey") }
    }
    var zoomOutKey: String = "-" {
        didSet { UserDefaults.standard.set(zoomOutKey, forKey: "zoomOutKey") }
    }
    var zoomToFitKey: String = "0" {
        didSet { UserDefaults.standard.set(zoomToFitKey, forKey: "zoomToFitKey") }
    }
    var zoomActualSizeKey: String = "9" {
        didSet { UserDefaults.standard.set(zoomActualSizeKey, forKey: "zoomActualSizeKey") }
    }

    // MARK: - Session Chart Key Bindings (plain keys)

    var chartScrollLeftKey: String = "[" {
        didSet { UserDefaults.standard.set(chartScrollLeftKey, forKey: "chartScrollLeftKey") }
    }
    var chartScrollRightKey: String = "]" {
        didSet { UserDefaults.standard.set(chartScrollRightKey, forKey: "chartScrollRightKey") }
    }
    var chartZoomInKey: String = "." {
        didSet { UserDefaults.standard.set(chartZoomInKey, forKey: "chartZoomInKey") }
    }
    var chartZoomOutKey: String = "," {
        didSet { UserDefaults.standard.set(chartZoomOutKey, forKey: "chartZoomOutKey") }
    }
    var chartShowAllKey: String = "/" {
        didSet { UserDefaults.standard.set(chartShowAllKey, forKey: "chartShowAllKey") }
    }

    // MARK: - Selection Key Bindings (combined with ⌘ ± ⇧)

    var selectAllKey: String = "a" {
        didSet { UserDefaults.standard.set(selectAllKey, forKey: "selectAllKey") }
    }
    var selectAllShift: Bool = false {
        didSet { UserDefaults.standard.set(selectAllShift, forKey: "selectAllShift") }
    }

    var deselectAllKey: String = "d" {
        didSet { UserDefaults.standard.set(deselectAllKey, forKey: "deselectAllKey") }
    }
    var deselectAllShift: Bool = false {
        didSet { UserDefaults.standard.set(deselectAllShift, forKey: "deselectAllShift") }
    }

    var invertSelectionKey: String = "i" {
        didSet { UserDefaults.standard.set(invertSelectionKey, forKey: "invertSelectionKey") }
    }
    var invertSelectionShift: Bool = false {
        didSet { UserDefaults.standard.set(invertSelectionShift, forKey: "invertSelectionShift") }
    }

    var selectAllRejectedKey: String = "r" {
        didSet { UserDefaults.standard.set(selectAllRejectedKey, forKey: "selectAllRejectedKey") }
    }
    var selectAllRejectedShift: Bool = false {
        didSet { UserDefaults.standard.set(selectAllRejectedShift, forKey: "selectAllRejectedShift") }
    }

    // MARK: - Chart Dot Brightness

    /// Whether to use bars instead of dots in the session chart.
    var chartUseBars: Bool = false {
        didSet { UserDefaults.standard.set(chartUseBars, forKey: "chartUseBars") }
    }

    /// Opacity of rejected-frame dots in the session chart (0–1).
    var rejectedDotOpacity: Double = 0.15 {
        didSet { UserDefaults.standard.set(rejectedDotOpacity, forKey: "rejectedDotOpacity") }
    }
    /// Opacity of non-flagged dots when a flagged set is active (0–1).
    var dimmedDotOpacity: Double = 0.50 {
        didSet { UserDefaults.standard.set(dimmedDotOpacity, forKey: "dimmedDotOpacity") }
    }

    // MARK: - Image Sizes

    var maxDisplaySize: Int = DisplayDefaults.displaySize {
        didSet { UserDefaults.standard.set(maxDisplaySize, forKey: "maxDisplaySize") }
    }
    /// The shown width of a sidebar thumbnail, in points; the sidebar's width follows it
    /// (`SidebarLayout`). Thumbnails are rendered at this size × the screen scale
    /// (`thumbnailRenderSize`), so they are sharp on Retina screens. Until 2026-10-26 this
    /// was the thumbnail's pixel size (default 120), and the sidebar width set the shown size.
    var maxThumbnailSize: Int = 180 {
        didSet { UserDefaults.standard.set(maxThumbnailSize, forKey: "maxThumbnailSize") }
    }

    /// The thumbnail setting's range, in points. Below 80 the file name and the metric line
    /// under a thumbnail become unreadable.
    nonisolated static let thumbnailSizeRange = 80...400

    /// The pixel size thumbnails are rendered at: `maxThumbnailSize` points × the largest
    /// scale of the connected screens.
    var thumbnailRenderSize: Int {
        Self.thumbnailPixels(points: maxThumbnailSize,
                             scale: NSScreen.screens.map(\.backingScaleFactor).max() ?? 1)
    }

    /// The share of the Mac's memory the display images may use, in percent (9f part 1).
    /// Above it the frames viewed least recently lose their display images and are drawn
    /// again from their files when shown.
    var displayMemoryPercent: Int = 50 {
        didSet { UserDefaults.standard.set(displayMemoryPercent, forKey: "displayMemoryPercent") }
    }

    /// The memory setting's range and step, in percent.
    nonisolated static let displayMemoryRange = 10...90
    nonisolated static let displayMemoryStep = 10

    /// `value` brought into `displayMemoryRange`, on a step.
    nonisolated static func clampedDisplayMemoryPercent(_ value: Int) -> Int {
        let clamped = min(max(value, displayMemoryRange.lowerBound), displayMemoryRange.upperBound)
        return Int((Double(clamped) / Double(displayMemoryStep)).rounded()) * displayMemoryStep
    }

    /// The bytes `percent` of `physicalMemory` allows.
    nonisolated static func displayMemoryBytes(percent: Int,
                                               physicalMemory: UInt64 = ProcessInfo.processInfo.physicalMemory) -> Int {
        Int(physicalMemory * UInt64(clampedDisplayMemoryPercent(percent)) / 100)
    }

    /// `value` brought into `thumbnailSizeRange`.
    nonisolated static func clampedThumbnailSize(_ value: Int) -> Int {
        min(max(value, thumbnailSizeRange.lowerBound), thumbnailSizeRange.upperBound)
    }

    /// `points` × `scale` (at least 1), rounded.
    nonisolated static func thumbnailPixels(points: Int, scale: CGFloat) -> Int {
        Int((CGFloat(points) * max(1, scale)).rounded())
    }

    // MARK: - UI State

    /// When true, a compact metric chip row is shown above the session chart.
    var showMetricChips: Bool = false {
        didSet { UserDefaults.standard.set(showMetricChips, forKey: "showMetricChips") }
    }

    var showInspector: Bool = true {
        didSet { UserDefaults.standard.set(showInspector, forKey: "showInspector") }
    }

    /// When true the app shows a stripped-down UI and skips all metrics computation.
    var isSimpleMode: Bool = false {
        didSet { UserDefaults.standard.set(isSimpleMode, forKey: "isSimpleMode") }
    }

    var appearanceMode: AppearanceMode = .dark {
        didSet { UserDefaults.standard.set(appearanceMode.rawValue, forKey: "appearanceMode") }
    }

    // MARK: - Text Size

    /// The DynamicTypeSize values offered in Settings, from smallest to largest (`TextSizeStep`).
    static let availableTypeSizes: [DynamicTypeSize] = TextSizeStep.all.map(\.size)

    var dynamicTypeSize: DynamicTypeSize = .medium {
        didSet {
            let idx = Self.availableTypeSizes.firstIndex(of: dynamicTypeSize) ?? 2
            UserDefaults.standard.set(idx, forKey: "dynamicTypeSize")
        }
    }

    /// Scale multiplier derived from the current step. Used by `scaledFont(size:)` throughout the UI
    /// because macOS does not scale semantic SwiftUI fonts via `dynamicTypeSize`.
    var fontSizeMultiplier: CGFloat {
        TextSizeStep.all.first { $0.size == dynamicTypeSize }?.fontMultiplier ?? 1.0
    }

    // MARK: - Subfolder Settings

    /// When true, opening a folder also recursively loads FITS files from subfolders.
    var includeSubfolders: Bool = false {
        didSet { UserDefaults.standard.set(includeSubfolders, forKey: "includeSubfolders") }
    }

    /// When true, opening a folder also scans the REJECTED subdirectory and
    /// pre-marks those images as rejected.
    var includeRejectedFolder: Bool = false {
        didSet { UserDefaults.standard.set(includeRejectedFolder, forKey: "includeRejectedFolder") }
    }

    /// When true, a rejected frame gets ".rejected" after its name in the REJECTED folder
    /// (x.fits → REJECTED/x.fits.rejected), so PixInsight's WBPP and similar tools skip it
    /// (step 16). Off by default; files already in REJECTED keep their names.
    var renameRejectedFiles: Bool = false {
        didSet { UserDefaults.standard.set(renameRejectedFiles, forKey: "renameRejectedFiles") }
    }

    // MARK: - Image Viewer Adjustments

    /// Display zoom factor for the main image viewer (1.0 = render size, 0.25–4.0).
    /// Persisted so the user's preferred zoom level survives app restarts.
    var zoomScale: Double = 1.0 {
        didSet { UserDefaults.standard.set(zoomScale, forKey: "zoomScale") }
    }

    /// Target sky background brightness in the displayed image (0.05–0.50, default 0.25).
    /// Applied as `.brightness(targetBackground − 0.25)` on top of the STF-stretched image,
    /// which itself targets ~0.25. Persisted across sessions.
    var targetBackground: Double = 0.25 {
        didSet { UserDefaults.standard.set(targetBackground, forKey: "targetBackground") }
    }

    /// Seconds per frame during playback (0.2–5.0).
    var playbackSpeed: Double = 1.0 {
        didSet { UserDefaults.standard.set(playbackSpeed, forKey: "playbackSpeed") }
    }

    // MARK: - Colour Settings

    /// When true, colour FITS images with a BAYERPAT/COLORTYP/CFA_PAT header are
    /// debayered on the GPU and displayed in colour: each displayed pixel averages the
    /// R, G and B pixels of whole 2×2 Bayer cells (`bayerDebayerAndStretch`).
    /// When false, Bayer images are displayed as greyscale (raw sensor data).
    var debayerColourImages: Bool = false {
        didSet { UserDefaults.standard.set(debayerColourImages, forKey: "debayerColorImages") }
    }

    /// Subfolder names (case-insensitive, exact match) that are never recursed into.
    var excludedSubfolderNames: [String] = ["FLAT", "DARK", "BIAS", "CALIB"] {
        didSet { UserDefaults.standard.set(excludedSubfolderNames, forKey: "excludedSubfolderNames") }
    }

    // MARK: - Export Defaults

    /// Default export format used to pre-select the format picker in the export sheet.
    var defaultExportFormat: ExportFormat = .plainText {
        didSet { UserDefaults.standard.set(defaultExportFormat.rawValue, forKey: "defaultExportFormat") }
    }

    /// Whether rejected frames are included in exports by default.
    /// In plain text mode, rejected lines are suffixed with " # REJECTED".
    /// In CSV/TSV modes, a `status` column is emitted with values "kept" or "rejected".
    var includeRejectedInExport: Bool = false {
        didSet { UserDefaults.standard.set(includeRejectedInExport, forKey: "includeRejectedInExport") }
    }

    /// How file paths are rendered in exports. Relative mode strips the longest
    /// common ancestor of all exported frames, so a single-folder session
    /// collapses to bare filenames automatically.
    var exportPathStyle: PathStyle = .absolute {
        didSet { UserDefaults.standard.set(exportPathStyle.rawValue, forKey: "exportPathStyle") }
    }

    /// FITS header keys to include as additional export columns, in column order
    /// (the order they were ticked). Defaults to `ExportHeaderKeys.defaults`.
    var exportHeaderKeys: [String] = ExportHeaderKeys.defaults {
        didSet { UserDefaults.standard.set(exportHeaderKeys, forKey: "exportHeaderKeys") }
    }

    // MARK: - Init

    init() {
        // Navigation & action key bindings
        prevImageKey            = UD.string("prevImageKey",            default: prevImageKey)
        nextImageKey            = UD.string("nextImageKey",            default: nextImageKey)
        rejectKey               = UD.string("rejectKey",               default: rejectKey)
        undoKey                 = UD.string("undoKey",                 default: undoKey)
        useToggleReject         = UD.bool(  "useToggleReject",         default: useToggleReject)
        firstImageKey           = UD.string("firstImageKey",           default: firstImageKey)
        lastImageKey            = UD.string("lastImageKey",            default: lastImageKey)
        toggleModeKey           = UD.string("toggleModeKey",           default: toggleModeKey)
        removeKey               = UD.string("removeKey",               default: removeKey)
        debayerKey              = UD.string("debayerKey",              default: debayerKey)
        flagKey                 = UD.string("flagKey",                 default: flagKey)
        deflagAllKey            = UD.string("deflagAllKey",            default: deflagAllKey)
        playPauseKey            = UD.string("playPauseKey",            default: playPauseKey)
        flipKey                 = UD.string("flipKey",                 default: flipKey)
        zoomInKey               = UD.string("zoomInKey",               default: zoomInKey)
        zoomOutKey              = UD.string("zoomOutKey",              default: zoomOutKey)
        zoomToFitKey            = UD.string("zoomToFitKey",            default: zoomToFitKey)
        zoomActualSizeKey       = UD.string("zoomActualSizeKey",       default: zoomActualSizeKey)
        chartScrollLeftKey      = UD.string("chartScrollLeftKey",      default: chartScrollLeftKey)
        chartScrollRightKey     = UD.string("chartScrollRightKey",     default: chartScrollRightKey)
        chartZoomInKey          = UD.string("chartZoomInKey",          default: chartZoomInKey)
        chartZoomOutKey         = UD.string("chartZoomOutKey",         default: chartZoomOutKey)
        chartShowAllKey         = UD.string("chartShowAllKey",         default: chartShowAllKey)

        // Selection key bindings
        selectAllKey            = UD.string("selectAllKey",            default: selectAllKey)
        selectAllShift          = UD.bool(  "selectAllShift",          default: selectAllShift)
        deselectAllKey          = UD.string("deselectAllKey",          default: deselectAllKey)
        deselectAllShift        = UD.bool(  "deselectAllShift",        default: deselectAllShift)
        invertSelectionKey      = UD.string("invertSelectionKey",      default: invertSelectionKey)
        invertSelectionShift    = UD.bool(  "invertSelectionShift",    default: invertSelectionShift)
        selectAllRejectedKey    = UD.string("selectAllRejectedKey",    default: selectAllRejectedKey)
        selectAllRejectedShift  = UD.bool(  "selectAllRejectedShift",  default: selectAllRejectedShift)

        // Sizes
        maxDisplaySize          = UD.positiveInt("maxDisplaySize",     default: maxDisplaySize)
        // A saved value above the range (up to 400 px was allowed) is brought down to it.
        maxThumbnailSize        = Self.clampedThumbnailSize(UD.positiveInt("maxThumbnailSize",
                                                                           default: maxThumbnailSize))
        displayMemoryPercent    = Self.clampedDisplayMemoryPercent(UD.positiveInt("displayMemoryPercent",
                                                                                  default: displayMemoryPercent))

        // Chart dot brightness
        chartUseBars            = UD.bool(  "chartUseBars",             default: chartUseBars)
        rejectedDotOpacity      = UD.double("rejectedDotOpacity",      default: rejectedDotOpacity)
        dimmedDotOpacity        = UD.double("dimmedDotOpacity",        default: dimmedDotOpacity)

        // UI state
        showMetricChips         = UD.bool("showMetricChips",           default: showMetricChips)
        showInspector           = UD.bool("showInspector",             default: showInspector)
        isSimpleMode            = UD.bool("isSimpleMode",              default: isSimpleMode)
        if let raw = UserDefaults.standard.string(forKey: "appearanceMode"),
           let mode = AppearanceMode(rawValue: raw) { appearanceMode = mode }

        // Files & folders
        includeSubfolders       = UD.bool(   "includeSubfolders",      default: includeSubfolders)
        includeRejectedFolder   = UD.bool(   "includeRejectedFolder",  default: includeRejectedFolder)
        renameRejectedFiles     = UD.bool(   "renameRejectedFiles",    default: renameRejectedFiles)
        excludedSubfolderNames  = UD.strings("excludedSubfolderNames", default: excludedSubfolderNames)
        debayerColourImages     = UD.bool(   "debayerColorImages",     default: debayerColourImages)
        zoomScale               = UD.double( "zoomScale",              default: zoomScale)
        targetBackground        = UD.double( "targetBackground",       default: targetBackground)
        playbackSpeed           = UD.double( "playbackSpeed",          default: playbackSpeed)

        // Export defaults
        if let raw = UserDefaults.standard.string(forKey: "defaultExportFormat"),
           let fmt = ExportFormat(rawValue: raw) { defaultExportFormat = fmt }
        includeRejectedInExport = UD.bool(   "includeRejectedInExport", default: includeRejectedInExport)
        exportHeaderKeys        = UD.strings("exportHeaderKeys",        default: exportHeaderKeys)
        if let raw = UserDefaults.standard.string(forKey: "exportPathStyle"),
           let style = PathStyle(rawValue: raw) { exportPathStyle = style }

        // Text size (stored as index into availableTypeSizes)
        if let idx = UserDefaults.standard.object(forKey: "dynamicTypeSize") as? Int,
           Self.availableTypeSizes.indices.contains(idx) { dynamicTypeSize = Self.availableTypeSizes[idx] }
    }

    // MARK: - Appearance helper

    var preferredColorScheme: ColorScheme? {
        switch appearanceMode {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }

    // MARK: - Metrics config helpers

    /// All metrics are always computed. In Simple mode, star detection is skipped entirely.
    var effectiveMetricsConfig: MetricsConfig {
        isSimpleMode
            ? .off
            : MetricsConfig()
    }

    // MARK: - Helpers

    static func displayString(for keyString: String) -> String {
        switch keyString {
        case "↑", "↓", "←", "→": return keyString
        case "⇱": return "Home"
        case "⇲": return "End"
        case " ":  return "Space"
        default: return keyString.uppercased()
        }
    }
}
