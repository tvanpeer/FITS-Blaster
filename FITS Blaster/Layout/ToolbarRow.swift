//
//  ToolbarRow.swift
//  FITS Blaster
//

import SwiftUI

/// The buttons of the main toolbar. `FITSToolbar` offers it twice to `ViewThatFits`: with
/// labels, and `compact` with icons only, for when the labels don't fit. Every button keeps
/// its tooltip, and VoiceOver still reads its title.
struct ToolbarRow: View {
    let store: ImageStore
    let compact: Bool
    let openFolder: () -> Void
    @Binding var showAutoRejectSheet: Bool
    @Binding var showExportSheet: Bool

    @Environment(AppSettings.self) private var settings
    @Environment(ViewerState.self) private var viewer

    var body: some View {
        HStack {
            Button("Open Folder…", systemImage: "folder") {
                openFolder()
            }
            .toolbarLabel(compact: compact, titleOnlyWhenWide: true)
            .keyboardShortcut("o", modifiers: .command)
            .help("Open a folder of FITS files (⌘O)")

            Button("Reset", systemImage: "xmark.circle") {
                store.reset()
                viewer.reset()
            }
            .toolbarLabel(compact: compact, titleOnlyWhenWide: true)
            .disabled(store.entries.isEmpty)
            .help("Remove all loaded images from the list")

            Button {
                settings.debayerColourImages.toggle()
            } label: {
                Label {
                    Text(settings.debayerColourImages ? "Colour" : "Grey")
                } icon: {
                    if settings.debayerColourImages {
                        Image(systemName: "camera.filters")
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(Color.red, Color.green, Color.blue)
                    } else {
                        Image(systemName: "camera.filters")
                            .symbolRenderingMode(.monochrome)
                    }
                }
            }
            .toolbarLabel(compact: compact)
            .help(settings.debayerColourImages ? "Switch to greyscale" : "Switch to colour")

            PlaybackControls(compact: compact)

            Button("Cancel", systemImage: "stop.circle") {
                store.pipeline.cancelProcessing()
            }
            .toolbarLabel(compact: compact, titleOnlyWhenWide: true)
            .disabled(!store.pipeline.isBatchProcessing)
            .help("Cancel the current batch processing")

            Button("(De)flag", systemImage: "flag") {
                store.toggleFlagSelected()
            }
            .toolbarLabel(compact: compact)
            .disabled(store.selectedEntry == nil && store.markedForRejectionIDs.isEmpty)
            .help("Flag or unflag the current selection")

            if !store.flaggedEntryIDs.isEmpty {
                Divider().frame(height: 20)
                Text("\(store.flaggedEntryIDs.count) flagged")
                    .scaledFont(size: 10)
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }

            Spacer()

            if !settings.isSimpleMode {
                Button("Auto-Flag", systemImage: "wand.and.stars") {
                    showAutoRejectSheet = true
                }
                .toolbarLabel(compact: compact)
                .help("Auto-flag frames below quality thresholds")
                .disabled(store.entries.isEmpty)
            }

            Button("Export…", systemImage: "square.and.arrow.up") {
                showExportSheet = true
            }
            .toolbarLabel(compact: compact)
            .disabled(store.entries.isEmpty)
            .help("Export a list of flagged or rejected frames")

            Button(settings.isSimpleMode ? "Simple" : "Geek",
                   systemImage: settings.isSimpleMode ? "dial.low" : "dial.high") {
                settings.isSimpleMode.toggle()
            }
            .toolbarLabel(compact: compact)
            .help(settings.isSimpleMode
                  ? "Switch to Geek Mode (\(AppSettings.displayString(for: settings.toggleModeKey)))"
                  : "Switch to Simple Mode (\(AppSettings.displayString(for: settings.toggleModeKey)))")

            if !settings.isSimpleMode {
                Button(settings.showInspector ? "Hide Inspector" : "Show Inspector",
                       systemImage: "sidebar.right") {
                    settings.showInspector.toggle()
                }
                .labelStyle(.iconOnly)
                .help(settings.showInspector ? "Hide Inspector" : "Show Inspector")
            }
        }
    }
}
