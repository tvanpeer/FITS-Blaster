//
//  ContentView.swift
//  FITS Blaster
//
//  Root view: HSplitView layout, key monitoring, drag-drop, and window management.
//  Sidebar views live in SidebarViews.swift; main-area views in MainContent.swift,
//  ImageViewer.swift and FITSToolbar.swift.
//

import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @Environment(ImageStore.self) private var store
    @Environment(AppSettings.self) private var settings
    @Environment(ViewerState.self) private var viewer

    @State private var hostingWindow: NSWindow?
    @State private var keyMonitor: Any?
    /// Watches the arrow keys being released, for pan taps (`ViewerState.panKeyUp`).
    @State private var keyUpMonitor: Any?
    /// The running folder-access question (sandbox); one at a time.
    @State private var folderAccessTask: Task<Void, Never>?

    var body: some View {
        @Bindable var store = store

        ContentSplitLayout()
            .modifier(ContentFocusedValues())
            .frame(minWidth: minWindowWidth, minHeight: 400)
            .environment(\.fontSizeMultiplier, settings.fontSizeMultiplier)
            .preferredColorScheme(settings.preferredColorScheme)
            .background(WindowAccessor { window in
                hostingWindow = window
            })
            .onChange(of: store.folderAccessRequest) { _, request in
                // Rejecting a frame whose folder the sandbox hasn't granted (CODE_AUDIT §5.13).
                guard let request, folderAccessTask == nil else { return }
                folderAccessTask = Task {
                    if let folder = await FileDialogs.requestFolderAccess(request.folder) {
                        store.grantFolderAccess(folder)
                    } else {
                        store.cancelFolderAccessRequest()
                    }
                    folderAccessTask = nil
                }
            }
            .onChange(of: store.sidebarFilterGroup) { _, _ in
                // A different set of frames is shown: playback stops, as on a cursor key.
                viewer.stopPlayback()
            }
            .onChange(of: store.rejectionVisibility) { _, _ in
                viewer.stopPlayback()
            }
            .onChange(of: settings.isSimpleMode, initial: true) { _, isSimple in
                // The order the cursor's neighbours are kept and drawn in (9f part 1).
                store.navigationIsSimpleMode = isSimple
            }
            .onChange(of: settings.renameRejectedFiles, initial: true) { _, renames in
                store.renamesRejectedFiles = renames
            }
            .onChange(of: settings.displayMemoryPercent, initial: true) { _, percent in
                // Only the app limits the display images; the command line keeps them all.
                store.displayMemory.limitBytes = AppSettings.displayMemoryBytes(percent: percent)
            }
            .onChange(of: settings.debayerColourImages) { _, _ in
                guard !store.entries.isEmpty else { return }
                store.pipeline.recolourImages(settings: settings)
            }
            .onChange(of: settings.isSimpleMode) { _, isSimple in
                if !isSimple {
                    store.pipeline.recomputeMetrics(metricsConfig: settings.effectiveMetricsConfig)
                }
                guard let window = hostingWindow,
                      !window.styleMask.contains(.fullScreen) else { return }
                var frame = window.frame
                frame.size.width = max(frame.size.width, minWindowWidth)
                window.setFrame(frame, display: true, animate: true)
            }
            .onChange(of: settings.maxThumbnailSize) { _, _ in
                // Larger thumbnails make the sidebar wider: widen the window if it got too narrow.
                guard let window = hostingWindow,
                      !window.styleMask.contains(.fullScreen),
                      window.frame.size.width < minWindowWidth else { return }
                var frame = window.frame
                frame.size.width = minWindowWidth
                window.setFrame(frame, display: true, animate: true)
            }
            .alert("Error", isPresented: $store.isShowingError) {
                Button("OK") { store.errorMessage = nil }
            } message: {
                Text(store.errorMessage ?? "")
            }
            .onAppear { installKeyMonitor() }
            .onDisappear { removeKeyMonitor() }
    }

    /// The window's minimum width: as before, or wider when large thumbnails make the
    /// sidebar wider (sidebar + content column + inspector).
    private var minWindowWidth: CGFloat {
        let sidebar = SidebarLayout.width(forThumbnail: settings.maxThumbnailSize)
        if settings.isSimpleMode { return max(500, sidebar + 380) }
        return settings.showInspector ? max(960, sidebar + 400 + 260) : max(700, sidebar + 400)
    }

    // MARK: - Key actions

    /// Executes a `KeyAction` against the current store/settings state.
    /// Returns false only for bindings that should not consume the event
    /// (e.g. `undo` when toggle-reject mode is on).
    @discardableResult
    private func perform(_ action: KeyAction) -> Bool {
        switch action {
        case .selectAll:         store.selectAllVisible()
        case .deselectAll:       store.deselectAll()
        case .invertSelection:   store.invertSelection()
        case .selectAllRejected: store.selectAllRejected()
        case .first:             viewer.stopPlayback(); store.selectFirst(in: sidebarNavigationEntries)
        case .last:              viewer.stopPlayback(); store.selectLast(in: sidebarNavigationEntries)
        case .previous:          viewer.stopPlayback(); store.selectPrevious(in: sidebarNavigationEntries)
        case .next:              viewer.stopPlayback(); store.selectNext(in: sidebarNavigationEntries)
        case .reject:
            // The cursor moves on when the frames show as rejected: at once for one frame,
            // when the batch ends for several (step 11b).
            let preReject = sidebarNavigationEntries
            if settings.useToggleReject {
                store.toggleRejectSelected(advancingFrom: preReject)
            } else {
                store.rejectSelected(advancingFrom: preReject)
            }
        case .undo:
            guard !settings.useToggleReject else { return false }
            store.undoRejectSelected(advancingFrom: sidebarNavigationEntries)
        case .flag:
            let preFlag = sidebarNavigationEntries
            store.toggleFlagSelected()
            store.advanceCursorIfNeeded(from: preFlag)
        case .deflagAll: store.deflagAll()
        case .toggleMode:  settings.isSimpleMode.toggle()
        case .remove:      store.removeSelected()
        case .debayer:     settings.debayerColourImages.toggle()
        case .playPause:
            if viewer.isPlaying {
                viewer.stopPlayback()
            } else {
                guard store.selectedEntry != nil else { return false }
                viewer.startPlayback(store: store, settings: settings)
            }
        case .flip:
            store.toggleFlipSelected()
        case .zoomIn:         settings.zoomScale = ViewerZoom.zoomedIn(from: settings.zoomScale)
        case .zoomOut:        settings.zoomScale = ViewerZoom.zoomedOut(from: settings.zoomScale)
        case .zoomToFit:      viewer.fitToContainerTrigger.toggle()
        case .zoomActualSize: settings.zoomScale = 1.0
        // The session chart isn't shown in Simple mode: the keys pass on there.
        case .chartScrollLeft, .chartScrollRight, .chartZoomIn, .chartZoomOut, .chartShowAll:
            guard !settings.isSimpleMode, let command = action.chartCommand else { return false }
            viewer.chart(command)
        }
        return true
    }

    /// Entries in thumbnail-sidebar visual order — used by keyboard navigation so
    /// ↑/↓ always step through frames in the same sequence shown in the strip.
    private var sidebarNavigationEntries: [ImageEntry] {
        store.sidebarNavigationEntries(isSimpleMode: settings.isSimpleMode)
    }

    // MARK: - Key handling

    /// Installs a window-level key monitor so navigation keys work regardless of
    /// which subview (e.g. the sidebar List) currently holds keyboard focus.
    private func installKeyMonitor() {
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            // assumeIsolated requires a Sendable return type; NSEvent is not Sendable.
            // Return Bool (true = pass event through, false = consume) and decide outside.
            let passThrough: Bool = MainActor.assumeIsolated {
                // Only keys typed in this window act on the frames. Settings, sheets and
                // popovers have their own windows: there a bound key (reject, remove, arrows)
                // must reach its own control, e.g. the shortcut recorder (CODE_AUDIT §5.5).
                guard let window = hostingWindow, event.window === window else { return true }
                self.viewer.isKeyRepeat = event.isARepeat

                let press = KeyInput(event, isTextInputFocused: NSApp.keyWindow?.firstResponder is NSText)
                switch KeyDispatcher.dispatch(press, bindings: KeyBindings(settings: self.settings)) {
                case .notHandled, .passToSystem:
                    return true
                case .toggleFullScreen:
                    // Same route as View → Enter Full Screen: the key window via the responder chain.
                    return !NSApp.sendAction(#selector(NSWindow.toggleFullScreen(_:)), to: nil, from: nil)
                case .action(let action, .command):
                    self.perform(action)
                    return false
                case .action(let action, .plain):
                    return !self.perform(action)
                case .extendSelectionPrevious:
                    self.store.extendSelectionPrevious(in: self.sidebarNavigationEntries)
                    return false
                case .extendSelectionNext:
                    self.store.extendSelectionNext(in: self.sidebarNavigationEntries)
                    return false
                case .pan(let direction):
                    self.viewer.panKeyDown(direction, isRepeat: event.isARepeat)
                    return false
                }
            }
            return passThrough ? event : nil
        }
        keyUpMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyUp) { event in
            MainActor.assumeIsolated {
                // The release of an arrow key in this window ends a pan, with or without ⌥
                // still down (it may be let go first).
                if event.window === hostingWindow, let direction = KeyDispatcher.panDirection(of: event.specialKey) {
                    self.viewer.panKeyUp(direction)
                }
            }
            return event
        }
    }

    private func removeKeyMonitor() {
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }
        if let monitor = keyUpMonitor {
            NSEvent.removeMonitor(monitor)
            keyUpMonitor = nil
        }
    }

}

// MARK: - Drop Target Overlay

struct DropTargetOverlay: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .stroke(.blue, lineWidth: 4)
            .fill(.blue.opacity(0.04))
            .padding(4)
            .allowsHitTesting(false)
    }
}

// MARK: - Window Accessor

private struct WindowAccessor: NSViewRepresentable {
    let onWindow: (NSWindow?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onWindow: onWindow) }
    func makeNSView(context: Context) -> AccessorView { AccessorView(coordinator: context.coordinator) }
    func updateNSView(_ nsView: AccessorView, context: Context) { context.coordinator.onWindow = onWindow }

    final class Coordinator {
        var onWindow: (NSWindow?) -> Void
        init(onWindow: @escaping (NSWindow?) -> Void) { self.onWindow = onWindow }
    }
}

private final class AccessorView: NSView {
    private let coordinator: WindowAccessor.Coordinator

    init(coordinator: WindowAccessor.Coordinator) {
        self.coordinator = coordinator
        super.init(frame: .zero)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not supported") }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        coordinator.onWindow(window)
    }
}

#Preview {
    ContentView()
        .environment(AppSettings())
        .environment(ImageStore())
        .environment(ViewerState())
}
