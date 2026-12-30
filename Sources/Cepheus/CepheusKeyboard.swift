// Created by 雷美淳 on 2024/4/11.
import SwiftUI
import WatchKit

public enum CepheusInputMethods: String, CaseIterable, Sendable {
    case enABC = "en-qwerty"
    case zhHansPinyin = "zh-hans-pinyin"
    case zhHansWubi = "zh-hans-wubi86"
    case zhHansFlypyShuangpin = "zh-hans-flypy"
    case zhHantPinyin = "zh-hant-pinyin"
    case zhHantZhuyin = "zh-hant-zhuyin"
    case zhHantCangjie = "zh-hant-cangjie"
    case zhHantQuick = "zh-hant-quick"
    case jaKana = "ja-kana"
    case jaRomaji = "ja-romaji"
    case koDubeolsik = "ko-dubeolsik"
    case frAZERTY = "fr-azerty"
    case deQWERTZ = "de-qwertz"
    case esQWERTY = "es-qwerty"
    case ruJCUKEN = "ru-jcuken"
    case arArabic = "ar-arabic"
}

public struct CepheusKeyboard: View {
    /// Estimates whether this watch supports the built-in onscreen keyboard.
    /// Availability also depends on the active language and input context.
    public static func supportsNativeKeyboard() -> Bool {
        supportsNativeKeyboard(screenWidth: WKInterfaceDevice.current().screenBounds.width)
    }

    static func supportsNativeKeyboard(screenWidth: CGFloat) -> Bool {
        // The 41 mm Series 7–9 (176 pt) supports typing, but the wider
        // 44 mm Series 4–6 and SE (184 pt) do not. Newer 42 mm models start at 187 pt.
        screenWidth == 176 || screenWidth >= 187
    }

    public var titleKey: LocalizedStringKey
    public var text: Binding<String>
    public var isSecure: Bool
    public var allowEmojis: Bool
    public var onSubmit: () -> Void
    @State private var presented = false

    public init(_ titleKey: LocalizedStringKey, text: Binding<String>, isSecure: Bool = false,
                allowEmojis: Bool = true, onSubmit: @escaping () -> Void = {}) {
        self.titleKey = titleKey
        self.text = text
        self.isSecure = isSecure
        self.allowEmojis = allowEmojis
        self.onSubmit = onSubmit
    }

    public var body: some View {
        Button {
            presented = true
        } label: {
            Group {
                if isSecure {
                    SecureField(titleKey, text: text)
                } else {
                    TextField(titleKey, text: text)
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(titleKey))
        .accessibilityValue(Text(verbatim: isSecure ? "" : text.wrappedValue))
        .foregroundStyle(Color.primary)
        .sheet(isPresented: $presented) {
            KeyboardView(prompt: titleKey, input: text, isSecure: isSecure, allowEmojis: allowEmojis, onSubmit: onSubmit)
        }
    }
}
