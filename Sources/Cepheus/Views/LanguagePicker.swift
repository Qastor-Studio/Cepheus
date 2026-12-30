import SwiftUI

extension CepheusInputMethods {
    var selectTitle: String {
        switch self {
        case .jaKana, .jaRomaji: return "選択"
        case .zhHantPinyin, .zhHantCangjie, .zhHantQuick, .zhHantZhuyin: return "選擇"
        default: return "选择"
        }
    }

    var space: String {
        switch self {
        case .enABC: return "Space"
        case .jaRomaji, .jaKana: return "空白"
        case .koDubeolsik: return "간격"
        case .frAZERTY: return "espace"
        case .deQWERTZ: return "Leerzeichen"
        case .esQWERTY: return "espacio"
        case .ruJCUKEN: return "Пробел"
        case .arArabic: return "مسافة"
        default: return "空格"
        }
    }
}

struct KeyboardLanguage: Identifiable {
    let id: String
    let options: [CepheusInputMethods]

    static let historyKey = "CepheusRecentKeyboards"
    static let all: [KeyboardLanguage] = [
        Self(id: "English", options: [.enABC]),
        Self(id: "简体中文", options: [.zhHansPinyin, .zhHansWubi, .zhHansFlypyShuangpin]),
        Self(id: "繁體中文", options: [.zhHantPinyin, .zhHantZhuyin, .zhHantCangjie, .zhHantQuick]),
        Self(id: "日本語", options: [.jaRomaji, .jaKana]),
        Self(id: "한국어", options: [.koDubeolsik]),
        Self(id: "Français", options: [.frAZERTY]),
        Self(id: "Deutsch", options: [.deQWERTZ]),
        Self(id: "Español", options: [.esQWERTY]),
        Self(id: "Русский", options: [.ruJCUKEN]),
        Self(id: "العربية", options: [.arArabic])
    ]

    static func lastMethod(in history: String) -> CepheusInputMethods {
        history.split(separator: ",").compactMap { CepheusInputMethods(rawValue: String($0)) }.first ?? .enABC
    }

    static func updating(_ history: String, with method: CepheusInputMethods) -> String {
        let used = history.split(separator: ",").compactMap { CepheusInputMethods(rawValue: String($0)) }
        var selected: [CepheusInputMethods] = []
        for item in [method] + (used.isEmpty ? [.enABC] : used) {
            guard let language = all.first(where: { $0.options.contains(item) }),
                  !selected.contains(where: language.options.contains) else { continue }
            selected.append(item)
            if selected.count == 3 { break }
        }
        return selected.map(\.rawValue).joined(separator: ",")
    }

    static func recent(in history: String) -> [KeyboardLanguage] {
        let used = history.split(separator: ",").compactMap { CepheusInputMethods(rawValue: String($0)) }
        var groups: [KeyboardLanguage] = []
        for item in used.isEmpty ? [.enABC] : used {
            if let group = all.first(where: { $0.options.contains(item) }),
               !groups.contains(where: { $0.id == group.id }) {
                groups.append(group)
            }
            if groups.count == 3 { break }
        }
        return groups
    }
}

struct LanguagePicker: View {
    @Binding var editor: TextEditorState
    @Binding var method: CepheusInputMethods
    let isSecure: Bool
    @Environment(\.dismiss) private var dismiss

    @AppStorage(ChoiceMemory.key) private var remember = ChoiceMemory.initial
    @AppStorage(KeyboardLanguage.historyKey) private var history = ""

    private var checkmark: some View {
        Image(systemName: "checkmark").font(.footnote.bold()).foregroundStyle(Color.green)
    }

    private func name(_ option: CepheusInputMethods) -> Text {
        Text(LocalizedStringKey("InputMethod." + option.rawValue), bundle: .module)
    }

    private func selection(_ option: CepheusInputMethods, title: Text) -> some View {
        Button {
            editor.finish()
            if remember && !isSecure { history = KeyboardLanguage.updating(history, with: option) }
            method = option
            dismiss()
        } label: {
            HStack {
                title.lineLimit(1).minimumScaleFactor(0.7)
                Spacer()
                if option == method { checkmark }
            }
        }
        .accessibilityAddTraits(method == option ? .isSelected : [])
    }

    @ViewBuilder private func row(_ group: KeyboardLanguage) -> some View {
        if group.options.count == 1, let option = group.options.first {
            selection(option, title: Text(verbatim: group.id))
        } else {
            NavigationLink {
                List(group.options, id: \.self) { option in
                    selection(option, title: name(option))
                }
                .navigationTitle(Text(verbatim: group.id))
            } label: {
                HStack {
                    Text(verbatim: group.id)
                    Spacer()
                    if group.options.contains(method) { checkmark }
                    Image(systemName: "chevron.forward").font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
    }

    var body: some View {
        let recent = KeyboardLanguage.recent(in: remember ? history : "")
        let others = KeyboardLanguage.all.filter { group in !recent.contains { $0.id == group.id } }
        NavigationStack {
            List {
                ForEach(recent) { row($0) }
                NavigationLink {
                    List(others) { row($0) }
                        .navigationTitle(Text("Language.more", bundle: .module))
                } label: {
                    CepheusLabel(key: "Language.more", icon: "ellipsis.circle")
                }
                Section {
                    if !isSecure {
                        TextFieldLink(prompt: Text("Languange.use-system-keyboard.prompt", bundle: .module)) {
                            CepheusLabel(key: "Language.use-system-keyboard", icon: "keyboard")
                        } onSubmit: { value in
                            editor.insert(value)
                            dismiss()
                        }
                    }
                    NavigationLink { CepheusSettingsView() } label: {
                        CepheusLabel(key: "Language.settings", icon: "gear")
                    }
                }
            }
            .navigationTitle(Text("Language.title", bundle: .module))
        }
    }
}

#if DEBUG
struct LanguagePickerPreview: PreviewProvider {
    static var previews: some View {
        LanguagePicker(editor: .constant(TextEditorState("")), method: .constant(.enABC), isSecure: false)
    }
}
#endif
