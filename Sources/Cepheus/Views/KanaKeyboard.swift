import SwiftUI

struct KanaKeyboard: View {
    private enum Mode: String, CaseIterable { case numbers = "数", latin = "英", kana = "あ" }
    @Binding var editor: TextEditorState
    @State private var mode = Mode.kana
    @State private var uppercase = true

    private static let numbers = ["1☆♪→", "2¥$€", "3%°#", "4○*・", "5+×÷-", "6<=>",
                                  "7「」:", "8〒々〆", "9^|\\", "()[]", "0〜…", ".,-/"]
    private static let latin = ["@#/_", "ABC", "DEF", "GHI", "JKL", "MNO", "PQRS", "TUV", "WXYZ", "", "'\"()", ".,?!"]

    private var groups: [String] {
        switch mode {
        case .numbers: return Self.numbers
        case .latin: return uppercase ? Self.latin : Self.latin.map { $0.lowercased() }
        case .kana: return KanaPad.groups
        }
    }

    var body: some View {
        let groups = groups
        let composing = !editor.candidates.isEmpty
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                ForEach(Mode.allCases, id: \.self) { option in
                    action(option.rawValue) {
                        editor.finish()
                        mode = option
                    }
                    .disabled(option == mode)
                    .opacity(option == mode ? 0.4 : 1)
                }
            }
            .frame(width: 27)
            VStack(spacing: 0) {
                ForEach(0..<4, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<3, id: \.self) { column in
                            let index = row * 3 + column
                            Group {
                                if groups[index].isEmpty {
                                    modifierKey
                                } else {
                                    key(groups[index], kana: mode == .kana && index != 11)
                                }
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background {
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .inset(by: 1)
                                    .fill(Color.white.opacity(0.18))
                            }
                        }
                    }
                }
            }
            VStack(spacing: 0) {
                action(composing ? "次候補" : "空白", vertical: true) {
                    if composing { editor.nextKanaCandidate() }
                    else { editor.pressSpace() }
                }
                action(composing ? "確定" : "改行", vertical: true) {
                    if composing { editor.confirmKana() }
                    else { editor.insert("\n") }
                }
            }
            .frame(width: 27)
        }
        .font(.system(size: 11, weight: .medium))
    }

    private func action(_ label: String, vertical: Bool = false, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Text(verbatim: vertical ? label.map(String.init).joined(separator: "\n") : label)
                .lineLimit(vertical ? 3 : 1)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Text(verbatim: label))
    }

    @ViewBuilder private var modifierKey: some View {
        if mode == .latin {
            action("a/A") { uppercase.toggle() }
        } else if editor.composition.isEmpty {
            action("^_^") { editor.insert("^_^") }
        } else {
            action("゛小゜") { editor.modifyKana() }
        }
    }

    private func key(_ group: String, kana: Bool) -> some View {
        let title = kana ? String(group.prefix(1)) : group
        let split = mode == .numbers && group.first?.isNumber == true
        return VStack(spacing: 0) {
            Text(verbatim: split ? String(title.prefix(1)) : title)
                .font(.system(size: kana ? 15 : 12, weight: .medium))
            if split {
                Text(verbatim: String(title.dropFirst())).font(.system(size: 7))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onEnded { gesture in
            let delta = gesture.translation
            if max(abs(delta.width), abs(delta.height)) < 8 {
                editor.tapGroup(group, kana: kana, time: ProcessInfo.processInfo.systemUptime)
            } else {
                insert(KanaPad.flick(group, x: delta.width, y: delta.height), kana: kana)
            }
        })
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { insert(String(group.prefix(1)), kana: kana) }
        .accessibilityActions {
            ForEach(Array(group.dropFirst()), id: \.self) { value in
                Button(String(value)) { insert(String(value), kana: kana) }
            }
        }
    }

    private func insert(_ key: String, kana: Bool) {
        editor.insert(key, using: kana && !"「」〜".contains(key) ? .jaKana : .enABC)
    }
}
