import SwiftUI

struct CandidateBar: View {
    @Binding var editor: TextEditorState
    let method: CepheusInputMethods

    var body: some View {
        let page = editor.candidatePage
        HStack(spacing: 1) {
            if editor.candidateOffset > 0 {
                Button { editor.changePage(by: -1) } label: { Image(systemName: "chevron.compact.left") }
            }
            if page.items.isEmpty {
                Text(LocalizedStringKey("InputMethod." + method.rawValue), bundle: .module)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 15)
            }
            ForEach(page.items.indices, id: \.self) { index in
                Button {
                    editor.select(page.items[index])
                } label: {
                    Text(verbatim: page.items[index])
                        .minimumScaleFactor(0.5)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .fontWeight(index == page.items.startIndex ? .semibold : .regular)
                        .background(editor.highlighted == index ? Color.primary.opacity(0.2) : .clear, in: Capsule())
                        .contentShape(Rectangle())
                }
            }
            if page.hasNext {
                Button { editor.changePage(by: 1) } label: { Image(systemName: "chevron.compact.right") }
            }
        }
        .lineLimit(1)
        .frame(height: 22)
    }
}
