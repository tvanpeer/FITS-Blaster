//
//  SubfolderExclusionField.swift
//  FITS Blaster
//

import SwiftUI

/// A tag-style input that lets the user add/remove subfolder names to exclude.
struct SubfolderExclusionField: View {
    @Binding var tags: [String]
    @State private var inputText = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if !tags.isEmpty {
                ScrollView(.horizontal) {
                    HStack(spacing: 4) {
                        ForEach(tags, id: \.self) { tag in
                            HStack(spacing: 3) {
                                Text(tag)
                                    .scaledFont(size: 10)
                                Button("Remove \(tag)", systemImage: "xmark") {
                                    tags.removeAll { $0 == tag }
                                }
                                .labelStyle(.iconOnly)
                                .buttonStyle(.plain)
                                .scaledFont(size: 9)
                                .foregroundStyle(.secondary)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(.quaternary)
                            .clipShape(.rect(cornerRadius: 4))
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }
            // In a Form a text field's title is shown as a label beside it, where this hint
            // wrapped onto two lines; as the prompt it is placeholder text inside the field.
            // The hidden title is what VoiceOver reads.
            TextField("Folder name to skip", text: $inputText,
                      prompt: Text("Type name and press Return to add"))
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .onSubmit { addTag() }
                .frame(maxWidth: 260)
            Text("Case-insensitive, exact folder name match.")
                .scaledFont(size: 9)
                .foregroundStyle(.tertiary)
        }
    }

    private func addTag() {
        let trimmed = inputText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        if !tags.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            tags.append(trimmed.uppercased())
        }
        inputText = ""
    }
}
