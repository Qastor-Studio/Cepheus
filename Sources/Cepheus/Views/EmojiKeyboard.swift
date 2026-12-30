import SwiftUI

struct EmojiKeyboard: View {
    @Binding var editor: TextEditorState
    @Environment(\.dismiss) private var dismiss
    @AppStorage(ChoiceMemory.key) private var record = ChoiceMemory.initial
    @State private var recent = UserDefaults.standard.stringArray(forKey: EmojiStore.recentKey) ?? []
    @State private var clearing = false

    var body: some View {
        NavigationStack {
            pages
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button { dismiss() } label: { Image(systemName: "checkmark") }
                    }
                    ToolbarItem(placement: .cancellationAction) {
                        NavigationLink { categories } label: { Image(systemName: "list.bullet") }
                    }
                }
        }
        .onChange(of: record) { if !$0 { recent = [] } }
        .safeAreaInset(edge: .bottom) {
            TextPreview(editor: $editor, focusOnAppear: false).background(.black)
        }
    }

    @ViewBuilder private var pages: some View {
        let tabs = TabView {
            ForEach(EmojiStore.groups) { group in
                EmojiGrid(items: group.items, select: select)
                    .navigationTitle(localized("Emoji.group.\(group.id).shortened"))
            }
        }
        if #available(watchOS 10, *) {
            tabs.tabViewStyle(.verticalPage)
        } else {
            tabs.tabViewStyle(.page)
        }
    }

    private var categories: some View {
        List {
            if record && !recent.isEmpty {
                NavigationLink {
                    EmojiGrid(items: recent, select: select)
                        .navigationTitle(Text("Emoji.group.recents", bundle: .module))
                        .toolbar {
                            Button { clearing = true } label: { Image(systemName: "trash") }
                        }
                        .alert(Text("Emoji.group.recents.clear", bundle: .module), isPresented: $clearing) {
                            Button(role: .destructive) {
                                recent = []
                                UserDefaults.standard.removeObject(forKey: EmojiStore.recentKey)
                            } label: { Text("Emoji.group.recents.clear.confirm", bundle: .module) }
                            Button(role: .cancel) {} label: { Text("Emoji.group.recents.clear.cancel", bundle: .module) }
                        } message: { Text("Emoji.group.recents.clear.message", bundle: .module) }
                } label: { CepheusLabel(key: "Emoji.group.recents", icon: "clock") }
            }
            ForEach(EmojiStore.groups) { group in
                NavigationLink {
                    List(group.subgroups) { subgroup in
                        let title = localized("Emoji.subgroup.\(group.id).\(subgroup.id)")
                        NavigationLink {
                            EmojiGrid(items: subgroup.items, select: select).navigationTitle(title)
                        } label: { title }
                    }
                    .navigationTitle(localized("Emoji.group.\(group.id)"))
                } label: {
                    HStack {
                        Text(verbatim: group.items.first ?? "")
                        localized("Emoji.group.\(group.id)")
                    }
                }
            }
        }
        .navigationTitle(Text("Emoji.list.title", bundle: .module))
    }

    private func localized(_ key: String) -> Text {
        Text(LocalizedStringKey(key), bundle: .module)
    }

    private func select(_ value: String) {
        editor.insert(value)
        guard record, recent.first != value else { return }
        recent = EmojiStore.record(value, in: recent)
        UserDefaults.standard.set(recent, forKey: EmojiStore.recentKey)
    }
}

private struct EmojiGrid: View {
    let items: [String]
    let select: (String) -> Void

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 1), count: 4)) {
                ForEach(items.indices, id: \.self) { index in
                    Button { select(items[index]) } label: {
                        Text(verbatim: items[index])
                            .font(.title3)
                            .frame(maxWidth: .infinity, minHeight: 33)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
