//
//  FolderFilterStrip.swift
//  FITS Blaster
//

import SwiftUI

/// The session chart's folder chips: All, or one or more subfolders.
struct FolderFilterStrip: View {
    @Binding var selectedFolderPaths: Set<String>
    @Environment(ImageStore.self) private var store

    var body: some View {
        WrappingChips(spacing: 4) {
            FilterChip(label: "All", colour: .accentColor,
                       isSelected: selectedFolderPaths.isEmpty) {
                selectedFolderPaths = []
            }
            ForEach(store.activeFolderPaths, id: \.self) { path in
                let displayName = store.groupedByFolderAndFilter
                    .first { $0.folderPath == path }?.folderDisplayName ?? path
                FilterChip(label: displayName.isEmpty ? "Root" : displayName,
                           colour: .accentColor,
                           isSelected: selectedFolderPaths.contains(path)) {
                    if selectedFolderPaths.contains(path) {
                        selectedFolderPaths.remove(path)
                    } else {
                        selectedFolderPaths.insert(path)
                    }
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 4)
    }
}
