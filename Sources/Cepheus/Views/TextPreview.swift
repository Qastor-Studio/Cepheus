import SwiftUI

struct TextPreview: View {
    @Binding var editor: TextEditorState
    var prompt: LocalizedStringKey = ""
    var secure = false
    var focusOnAppear = true
    @State private var reveal = false
    @FocusState private var focused: Bool
    @State private var crown = 0.0

    private func segment(_ text: Substring, offset: Int) -> Text {
        guard let range = editor.markedRange else { return Text(verbatim: String(text)) }
        var value = AttributedString(String(text))
        let overlap = range.clamped(to: offset..<(offset + text.count))
        if !overlap.isEmpty {
            let start = value.characters.index(value.startIndex, offsetBy: overlap.lowerBound - offset)
            let end = value.characters.index(start, offsetBy: overlap.count)
            value[start..<end].backgroundColor = Color.primary.opacity(0.18)
        }
        return Text(value)
    }

    var body: some View {
        let display = editor.display(masked: secure && !reveal)
        let range = editor.cursorRange
        HStack {
            ScrollViewReader { reader in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 0) {
                        segment(display.prefix(editor.cursor), offset: 0)
                        Capsule()
                            .fill(focused ? Color.blue : .secondary)
                            .frame(width: 2, height: 22)
                            .id("cursor")
                        if display.isEmpty {
                            Text(prompt).foregroundStyle(.tertiary)
                        } else {
                            segment(display.dropFirst(editor.cursor), offset: editor.cursor)
                        }
                    }
                    .lineLimit(1)
                    .fixedSize()
                }
                .scrollDisabled(true)
                .onAppear { reader.scrollTo("cursor") }
                .onChange(of: editor.cursor) { _ in reader.scrollTo("cursor") }
                .onChange(of: reveal) { _ in reader.scrollTo("cursor") }
            }
            .contentShape(Rectangle())
            .focusable()
            .focused($focused)
            .digitalCrownRotation(
                $crown, from: Double(range.lowerBound), through: Double(max(range.lowerBound + 1, range.upperBound)),
                by: 1, sensitivity: .medium, isContinuous: false
            )
            .onAppear {
                crown = Double(editor.cursor)
                if focusOnAppear { focused = true }
            }
            .onTapGesture { focused = true }
            .onChange(of: crown) { position in
                guard position.isFinite else { return }
                let next = Int(position.rounded())
                if next != editor.cursor { editor.move(to: next) }
            }
            .onChange(of: editor.cursor) { cursor in
                // Keep fractional crown motion between detents, but follow edits and deletions.
                if crown.rounded() != Double(cursor) { crown = Double(cursor) }
            }
            if secure {
                Button { reveal.toggle() } label: { Image(systemName: reveal ? "eye.slash" : "eye") }
            }
            Button { editor.deleteBackward() } label: { Image(systemName: "delete.backward.fill").frame(width: 20, height: 24).contentShape(Rectangle()) }
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.primary)
        .frame(height: 24)
        .padding(.horizontal, 15)
    }
}
