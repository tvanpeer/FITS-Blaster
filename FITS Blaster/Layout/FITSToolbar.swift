//
//  FITSToolbar.swift
//  FITS Blaster
//

import SwiftUI

/// The main toolbar above the image: the buttons (`ToolbarRow`), the sheets they open and
/// the Open Folder flow.
struct FITSToolbar: View {
    let store: ImageStore
    @Environment(AppSettings.self) private var settings
    @State private var showExportSheet = false
    @State private var showAutoRejectSheet = false
    /// The running Open Folder flow (panel, question, scan); one at a time.
    @State private var openFolderTask: Task<Void, Never>?

    var body: some View {
        // With labels when they fit, otherwise icons only (the tooltips stay), instead of
        // labels cut to "Open Fol…" in a narrow window. All buttons switch together.
        ViewThatFits(in: .horizontal) {
            row(compact: false)
            row(compact: true)
        }
        // ⌘O from the menu (ContentFocusedValues) asks the toolbar to open.
        .onChange(of: store.openFolderRequested) { _, requested in
            guard requested else { return }
            store.openFolderRequested = false
            startOpenFolder()
        }
        .padding()
        .sheet(isPresented: $showExportSheet) {
            ExportSheet(isPresented: $showExportSheet)
                .environment(store)
                .environment(settings)
        }
        .sheet(isPresented: $showAutoRejectSheet) {
            AutoRejectSheet(isPresented: $showAutoRejectSheet)
                .environment(store)
        }
    }

    private func row(compact: Bool) -> ToolbarRow {
        ToolbarRow(store: store, compact: compact, openFolder: startOpenFolder,
                   showAutoRejectSheet: $showAutoRejectSheet, showExportSheet: $showExportSheet)
    }

    private func startOpenFolder() {
        guard openFolderTask == nil else { return }
        openFolderTask = Task {
            await FileDialogs.openFolder(store: store, settings: settings)
            openFolderTask = nil
        }
    }
}
