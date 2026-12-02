//
//  ToolbarLabelStyle.swift
//  FITS Blaster
//

import SwiftUI

/// How a toolbar button shows its label: icon only in the compact toolbar (when the
/// labels don't fit), otherwise its usual look. Buttons that are text-only in the wide
/// toolbar ("Open Folder…", "Reset", "Cancel") have an icon just for the compact one.
struct ToolbarLabelModifier: ViewModifier {
    let compact: Bool
    var titleOnlyWhenWide = false

    func body(content: Content) -> some View {
        if compact {
            content.labelStyle(.iconOnly)
        } else if titleOnlyWhenWide {
            content.labelStyle(.titleOnly)
        } else {
            content
        }
    }
}

extension View {
    /// Icon only in the compact toolbar; see `ToolbarLabelModifier`.
    func toolbarLabel(compact: Bool, titleOnlyWhenWide: Bool = false) -> some View {
        modifier(ToolbarLabelModifier(compact: compact, titleOnlyWhenWide: titleOnlyWhenWide))
    }
}
