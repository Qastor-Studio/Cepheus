import SwiftUI

struct KeyboardRows: View {
    private enum Layout { case letters, numbers, symbols, accents }
    private enum Shift { case off, once, locked }

    @Binding var editor: TextEditorState
    let method: CepheusInputMethods
    let secure: Bool
    private var japanese: Bool { method == .jaKana || method == .jaRomaji }
    private var chinese: Bool { method.rawValue.hasPrefix("zh-") }
    private static let roots = Dictionary(uniqueKeysWithValues:
        zip("abcdefghijklmnopqrstuvwxyz", "日月金木水火土竹戈十大中一弓人心手口尸廿山女田難卜重"))
    @State private var layout = Layout.letters
    @State private var shift = Shift.off

    private var capitalize: Bool {
        guard !secure && method == .enABC else { return false }
        if editor.cursor == 0 { return true }
        let suffix = editor.text.prefix(editor.cursor).suffix(2)
        return suffix == ". " || suffix == "! " || suffix == "? " || suffix.last == "\n"
    }

    private var keys: (String, String, String) {
        switch layout {
        case .letters:
            switch method {
            case .frAZERTY: return ("azertyuiop", "qsdfghjklm", "wxcvbn")
            case .deQWERTZ: return ("qwertzuiopü", "asdfghjklöä", "yxcvbnmß")
            case .esQWERTY: return ("qwertyuiop", "asdfghjklñ", "zxcvbnm")
            case .ruJCUKEN: return ("йцукенгшщзхъ", "фывапролджэ", "ячсмитьбюё")
            case .arArabic: return ("ضصثقفغعهخحجد", "شسيبلاتنمكط", "ئءؤرلىةوزظذ")
            case .koDubeolsik:
                return (shift == .off ? "ㅂㅈㄷㄱㅅㅛㅕㅑㅐㅔ" : "ㅃㅉㄸㄲㅆㅛㅕㅑㅒㅖ", "ㅁㄴㅇㄹㅎㅗㅓㅏㅣ", "ㅋㅌㅊㅍㅠㅜㅡ")
            default: return ("qwertyuiop", "asdfghjkl", "zxcvbnm")
            }
        case .accents:
            switch method {
            case .frAZERTY: return ("éèêëàâæç", "îïôœùûüÿ", "«»’€")
            case .esQWERTY: return ("áéíóúü", "ÁÉÍÓÚÜ", "¿¡€")
            default: return ("أإآٱى", "پچژگڤـ", "،؛؟")
            }
        case .numbers:
            if japanese { return ("1234567890", "-ー／：；（）¥@", "。、？！「」") }
            if method == .esQWERTY { return ("1234567890", "-/:;()$&@", "¿?¡!.,") }
            if method == .arArabic { return ("١٢٣٤٥٦٧٨٩٠", "-/:؛()@&٪", ".،؟!؛") }
            return ("1234567890", chinese ? "-/：；（）¥@“”" : "-/:;()$&@\"", chinese ? "。，、？！." : ".,?!'")
        case .symbols:
            if japanese { return ("【】『』#%^*+=", "_〜…・<>♪〒", "。、？！〜") }
            return (chinese ? "【】{}#%^*+=" : "[]{}#%^*+=",
                    chinese ? "_—\\|～《》$&·" : "_\\|~<>€£¥·", chinese ? "…，、？！’" : ".,?!'")
        }
    }

    private var alternate: (Layout, String) {
        if layout == .numbers { return (.symbols, "#+=") }
        if layout == .symbols {
            switch method {
            case .frAZERTY: return (.accents, "ÉÀ")
            case .esQWERTY: return (.accents, "ÁÉ")
            case .arArabic: return (.accents, "أإ")
            default: break
            }
        }
        return (.numbers, "123")
    }

    var body: some View {
        VStack(spacing: 0) {
            if method == .jaKana {
                KanaKeyboard(editor: $editor)
            } else if method == .zhHantZhuyin && layout == .letters {
                row("ㄅㄉˇˋㄓˊ˙ㄚㄞㄢㄦ")
                row("ㄆㄊㄍㄐㄔㄗㄧㄛㄟㄣ")
                row("ㄇㄋㄎㄑㄕㄘㄨㄜㄠㄤ")
                HStack(spacing: 0) {
                    row("ㄈㄌㄏㄒㄖㄙㄩㄝㄡㄥ")
                    Button { layout = .numbers } label: {
                        Text(verbatim: "123")
                            .font(.system(size: 10, weight: .medium))
                            .frame(width: 21)
                            .frame(maxHeight: .infinity)
                    }
                }
            } else {
                latinRows
            }
        }
        .buttonStyle(KeyStyle())
        .onAppear { if capitalize { shift = .once } }
        .onChange(of: editor.cursor) { _ in
            if shift != .locked && method == .enABC { shift = capitalize ? .once : .off }
        }
    }

    @ViewBuilder private var latinRows: some View {
        let rows = keys
        row(rows.0)
        row(rows.1).padding(.horizontal, rows.1.count < 10 ? 8 : 0)
        HStack(spacing: 0) {
            if layout == .letters {
                Image(systemName: shift == .locked ? "capslock.fill" : shift == .once ? "shift.fill" : "shift")
                    .frame(width: 23)
                    .frame(maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture(count: 2) { shift = .locked }
                    .onTapGesture { toggleShift() }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { toggleShift() }
            } else {
                Button {
                    layout = alternate.0
                } label: { switchKey(alternate.1) }
            }
            row(rows.2)
            Button {
                layout = layout == .letters ? .numbers : .letters
            } label: { switchKey(layout == .letters ? "123" : "ABC") }
        }
        .font(.system(size: 11, design: .rounded))
    }

    private func switchKey(_ title: String) -> some View {
        Text(verbatim: title)
            .font(.system(size: 8, weight: .medium, design: .rounded))
            .padding(.horizontal, 1)
            .overlay(RoundedRectangle(cornerRadius: 1.5).stroke(lineWidth: 1))
            .frame(width: 27)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
    }

    private func toggleShift() {
        shift = shift == .off ? .once : .off
    }

    private func label(_ key: Character, _ value: String) -> String {
        if method == .zhHantCangjie || method == .zhHantQuick, let root = Self.roots[key] {
            return String(root)
        }
        return value
    }

    private func row(_ keys: String) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(keys), id: \.self) { key in
                let value = shift == .off || (layout != .letters && layout != .accents) ? String(key) : key == "ß" ? "ẞ" : key.uppercased()
                Button {
                    let converts = layout == .letters || (method == .jaRomaji && key == "-")
                    editor.insert(value, using: converts ? method : .enABC)
                    if shift == .once { shift = .off }
                } label: {
                    Text(verbatim: label(key, value))
                        .font(.system(size: method == .zhHantZhuyin ? 13 : 15, weight: .medium))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                }
                .accessibilityAddTraits(.isKeyboardKey)
            }
        }
    }
}

private struct KeyStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(Color.primary)
            .opacity(configuration.isPressed ? 0.65 : 1)
    }
}
