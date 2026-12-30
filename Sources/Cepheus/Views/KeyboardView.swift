import SwiftUI
import WatchKit

struct KeyboardView: View {
    let prompt: LocalizedStringKey
    @Binding var input: String
    let isSecure: Bool
    let allowEmojis: Bool
    let onSubmit: () -> Void

    @Environment(\.dismiss) private var dismiss
    @AppStorage("CepheusSaveWhenDismissed") private var saveWhenDismissed = false
    @AppStorage(ChoiceMemory.key) private var remember = ChoiceMemory.initial
    @AppStorage(ChoiceMemory.generationKey) private var reset = 0
    @State private var editor: TextEditorState
    @State private var method: CepheusInputMethods
    @State private var languages = false
    @State private var emojis = false
    @State private var submitted = false

    init(prompt: LocalizedStringKey, input: Binding<String>, isSecure: Bool = false, allowEmojis: Bool = true,
         method: CepheusInputMethods? = nil, onSubmit: @escaping () -> Void) {
        self.prompt = prompt
        _input = input
        self.isSecure = isSecure
        self.allowEmojis = allowEmojis
        self.onSubmit = onSubmit
        let enabled = !isSecure && (UserDefaults.standard.object(forKey: ChoiceMemory.key) as? Bool ?? ChoiceMemory.initial)
        _editor = State(initialValue: TextEditorState(input.wrappedValue, frequency: enabled ? WordFrequency() : nil))
        let last = UserDefaults.standard.string(forKey: KeyboardLanguage.historyKey) ?? ""
        _method = State(initialValue: method ?? (!enabled ? .enABC : KeyboardLanguage.lastMethod(in: last)))
    }

    var body: some View {
        NavigationStack {
            keyboard
                .navigationBarBackButtonHidden(true)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            if saveWhenDismissed { submit() }
                            dismiss()
                        } label: {
                            Text(saveWhenDismissed ? "Keyboard.done" : "Keyboard.cancel", bundle: .module)
                        }
                        .buttonStyle(CompactActionStyle())
                    }
                    if !saveWhenDismissed {
                        ToolbarItem(placement: .confirmationAction) {
                            Button {
                                submit()
                                dismiss()
                            } label: {
                                Text("Keyboard.done", bundle: .module).foregroundStyle(Color.blue)
                            }
                            .buttonStyle(CompactActionStyle())
                        }
                    }
                }
        }
        .foregroundStyle(Color.primary)
    }

    private var keyboard: some View {
        VStack(spacing: 1) {
            TextPreview(editor: $editor, prompt: prompt, secure: isSecure)
                .environment(\.layoutDirection, method == .arArabic ? .rightToLeft : .leftToRight)
            if method.hasCandidates {
                CandidateBar(editor: $editor, method: method)
            }
            KeyboardRows(editor: $editor, method: method, secure: isSecure)
                .id(method)
                .environment(\.layoutDirection, .leftToRight)
            HStack(spacing: 0) {
                Button { languages = true } label: {
                    Image(systemName: "globe")
                        .frame(width: 36, height: 26).contentShape(Rectangle())
                }
                .accessibilityLabel(Text("Language.title", bundle: .module))
                if method == .jaKana {
                    Spacer()
                } else {
                    Button { editor.pressSpace() } label: {
                        Text(verbatim: editor.candidates.isEmpty ? method.space.uppercased() : method.selectTitle)
                            .font(.system(size: 13))
                            .frame(maxWidth: .infinity, minHeight: 26)
                            .contentShape(Rectangle())
                    }
                }
                Button {
                    editor.finish()
                    emojis = true
                } label: {
                    Image(_internalSystemName: "emoji.face.grinning.inverse")
                        .font(.system(size: 20))
                        .frame(width: 36, height: 26).contentShape(Rectangle())
                }
                .disabled(!allowEmojis || isSecure)
            }
            .environment(\.layoutDirection, .leftToRight)
            .padding(.horizontal, method == .jaKana ? 30 : 17)
            .padding(.bottom, 9)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.primary)
        .padding(.top, topAdjustment)
        .ignoresSafeArea(edges: .bottom)
        .sheet(isPresented: $languages) {
            LanguagePicker(editor: $editor, method: $method, isSecure: isSecure)
        }
        .sheet(isPresented: $emojis) {
            if allowEmojis && !isSecure { EmojiKeyboard(editor: $editor) }
        }
        .onChange(of: isSecure) { editor.setLearning(remember && !$0) }
        .onChange(of: remember) { editor.setLearning($0 && !isSecure) }
        .onChange(of: reset) { _ in editor.setLearning(remember && !isSecure) }
        .onDisappear {
            if saveWhenDismissed && !languages && !emojis { submit() }
        }
    }

    // Larger watches leave extra space below the compact toolbar.
    private var topAdjustment: CGFloat {
        guard #available(watchOS 26, *) else { return 0 }
        return -min(16, max(0, (WKInterfaceDevice.current().screenBounds.height - 200) / 3))
    }

    private func submit() {
        guard !submitted else { return }
        submitted = true
        if remember && !isSecure { editor.saveLearning() }
        input = editor.text
        onSubmit()
    }
}

private struct CompactActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .medium))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .padding(.horizontal, 5)
            .frame(height: 21)
            .background(Color.primary.opacity(0.13), in: Capsule())
            .frame(minWidth: 35, minHeight: 35)
            .contentShape(Rectangle())
            .offset(y: -10)
            .opacity(configuration.isPressed ? 0.55 : 1)
    }
}

#if DEBUG
struct KeyboardPreview: PreviewProvider {
    static var previews: some View {
        KeyboardView(prompt: "Cepheus", input: .constant(""), method: .zhHantZhuyin, onSubmit: {})
    }
}

struct EnglishKeyboardPreview: PreviewProvider {
    static var previews: some View {
        KeyboardView(prompt: "Note", input: .constant("Hello"), method: .enABC, onSubmit: {})
    }
}

struct KanaKeyboardPreview: PreviewProvider {
    static var previews: some View {
        KeyboardView(prompt: "メモ", input: .constant(""), method: .jaKana, onSubmit: {})
    }
}
#endif
