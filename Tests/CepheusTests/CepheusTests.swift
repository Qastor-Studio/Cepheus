import XCTest
@testable import Cepheus

final class CepheusTests: XCTestCase {
    func testDictionaryCoverage() {
        XCTAssertEqual(PinyinEngine.dictionary.count, 407)
        for (key, values) in PinyinEngine.dictionary {
            XCTAssertEqual(PinyinEngine.firstSyllable(in: key), key)
            XCTAssertFalse(values.isEmpty)
            let pages = stride(from: 0, to: values.count, by: 6)
            XCTAssertEqual(pages.flatMap { CandidatePage(values, offset: $0).items }, values)
            for start in pages {
                XCTAssertEqual(CandidatePage(values, offset: start).hasNext, start + 6 < values.count)
            }
        }
    }

    func testAmbiguity() {
        for (input, first) in ["guizhou": "gui", "NIHAO": "ni", "xian": "xian",
                               "fangan": "fang", "changan": "chang", "zhongguo": "zhong",
                               "xingan": "xing", "tiananmen": "tian", "": ""] {
            XCTAssertEqual(PinyinEngine.firstSyllable(in: input), first)
        }
    }

    func testEditing() {
        var editor = TextEditorState("a👩🏽‍💻b")
        editor.move(to: 99)
        XCTAssertEqual(editor.cursor, 3)
        editor.move(to: -1)
        editor.deleteBackward()
        editor.move(to: 2)
        editor.deleteBackward()
        editor.insert("你好")
        XCTAssertEqual(editor.text, "a你好b")
        XCTAssertEqual(editor.cursor, 3)
        XCTAssertEqual(editor.display(masked: true), "••••")
        editor.insert("")
        XCTAssertEqual(editor.cursor, 3)
    }

    func testComposition() {
        var editor = TextEditorState("ab")
        editor.move(to: 1)
        editor.insert("nihao", using: .zhHansPinyin)
        editor.move(to: 0)
        editor.deleteBackward()
        XCTAssertEqual(editor.text, "anihaob")
        editor.select("你")
        XCTAssertEqual(editor.composition, "hao")
        editor.select("好")
        XCTAssertEqual(editor.text, "a你好b")
        XCTAssertEqual(editor.cursor, 3)
        editor.insert("gui", using: .zhHansPinyin)
        editor.finish()
        XCTAssertEqual(editor.composition, "")
        editor.insert("。")
        XCTAssertEqual(editor.composition, "")
        XCTAssertEqual(editor.text, "a你好gui。b")
    }

    func testEmojiCoverage() {
        let groups = EmojiStore.groups
        XCTAssertEqual(groups.count, 9)
        XCTAssertEqual(groups.flatMap(\.items).count, 3963)
        XCTAssertTrue(groups.flatMap(\.items).contains("👣"))
        XCTAssertEqual(EmojiStore.record("😀", in: ["👋", "😀"]), ["😀", "👋"])
    }
}

extension CepheusTests {
    func testInputMethods() {
        let samples: [(CepheusInputMethods, String, String)] = [
            (.zhHansWubi, "wqiy", "你"), (.zhHansWubi, "khlg", "中国"), (.zhHansWubi, "a", "工"),
            (.zhHansFlypyShuangpin, "vs", "中"), (.zhHansFlypyShuangpin, "go", "国"), (.zhHansFlypyShuangpin, "hc", "好"),
            (.zhHansFlypyShuangpin, "ah", "昂"), (.zhHansFlypyShuangpin, "ui", "是"),
            (.zhHantPinyin, "guo", "國"), (.zhHantPinyin, "tai", "臺"),
            (.zhHantPinyin, "wan", "灣"), (.zhHantPinyin, "fa", "髮"),
            (.zhHantZhuyin, "ㄋㄧˇ", "你"), (.zhHantZhuyin, "ㄍㄨㄛˊ", "國"), (.zhHantZhuyin, "ㄓㄨㄥ", "中"),
            (.zhHantCangjie, "onf", "你"), (.zhHantCangjie, "wirm", "國"), (.zhHantCangjie, "vnd", "好"),
            (.zhHantQuick, "of", "你"), (.zhHantQuick, "wm", "國"), (.zhHantQuick, "vd", "好")
        ]
        for (method, code, candidate) in samples {
            var editor = TextEditorState("ab")
            editor.move(to: 1)
            for key in code { editor.insert(String(key), using: method) }
            XCTAssertTrue(editor.candidates.contains(candidate), "\(method) \(code)")
            editor.select(candidate)
            XCTAssertEqual(editor.text, "a" + candidate + "b")
            XCTAssertEqual(editor.cursor, 1 + candidate.count)
        }
    }

    func testUnicodeAndConsecutiveCodes() {
        var editor = TextEditorState("e")
        editor.insert("\u{301}")
        XCTAssertEqual(editor.cursor, 1)
        editor.insert("nihc", using: .zhHansFlypyShuangpin)
        editor.select("你")
        XCTAssertEqual(editor.composition, "hc")
        editor.select("好")
        XCTAssertEqual(editor.text, "é你好")
        editor.insert("臺灣")
        XCTAssertEqual(editor.cursor, 5)
        editor.insert("👨‍👩‍👧‍👦")
        XCTAssertEqual(editor.cursor, 6)
    }

    @MainActor
    func testNativeKeyboardSupport() {
        for width: CGFloat in [0, 136, 156, 162, 184] {
            XCTAssertFalse(CepheusKeyboard.supportsNativeKeyboard(screenWidth: width))
        }
        for width: CGFloat in [176, 187, 198, 205, 208, 211] {
            XCTAssertTrue(CepheusKeyboard.supportsNativeKeyboard(screenWidth: width))
        }
        #if targetEnvironment(simulator)
        if let model = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] {
            switch model {
            case "Watch6,10", "Watch6,11", "Watch6,12", "Watch6,13",
                 "Watch7,13", "Watch7,14", "Watch7,15", "Watch7,16":
                XCTAssertFalse(CepheusKeyboard.supportsNativeKeyboard(), model)
            case "Watch6,6", "Watch6,7", "Watch6,8", "Watch6,9",
                 "Watch7,1", "Watch7,2", "Watch7,3", "Watch7,4",
                 "Watch8,1", "Watch8,2", "Watch8,3", "Watch8,4", "Watch8,5":
                XCTAssertTrue(CepheusKeyboard.supportsNativeKeyboard(), model)
            default: break
            }
        }
        #endif
    }

    @MainActor
    func testPublicAPI() {
        let keyboard = CepheusKeyboard("Test", text: .constant(""), isSecure: true, allowEmojis: false)
        XCTAssertTrue(keyboard.isSecure)
        XCTAssertFalse(keyboard.allowEmojis)
        let basic = CepheusKeyboard("Test", text: .constant(""))
        XCTAssertFalse(basic.isSecure)
        XCTAssertTrue(basic.allowEmojis)
        _ = CepheusCreditView(CaptainLogLinkIsDisplaying: true)
    }

}

extension CepheusTests {
    func testAllTableRows() throws {
        for name in ["Phrases", "FlyWords", "Japanese", "Wubi86", "Flypy", "Traditional", "Cangjie", "Quick", "Zhuyin"] {
            let table = CodeTable(name)
            let url = try XCTUnwrap(Bundle.module.url(forResource: name, withExtension: "tsv"))
            let lines = try String(contentsOf: url, encoding: .utf8).split(separator: "\n")
            XCTAssertFalse(lines.isEmpty)
            XCTAssertTrue(table[""].isEmpty)
            XCTAssertTrue(table["not-a-code"].isEmpty)
            for line in lines {
                let fields = line.split(separator: "\t")
                let key = String(fields[0])
                let expected = fields.dropFirst().map(String.init)
                if name == "Traditional" {
                    XCTAssertEqual(CepheusInputMethods.zhHantPinyin.match(key).0, key)
                }
                guard table[key] == expected, !expected.isEmpty else {
                    return XCTFail("Invalid row in \(name) for \(key)")
                }
            }
        }
    }
}

extension CepheusTests {
    func testGraphemeBoundaries() {
        for (initial, inserted, expected) in [
            ("👩💻", "\u{200D}", "👩‍💻"),
            ("e!", "\u{301}", "é!"),
            ("🇺", "🇸", "🇺🇸"),
            ("👋", "🏽", "👋🏽")
        ] {
            var state = TextEditorState(initial)
            state.move(to: 1)
            state.insert(inserted)
            XCTAssertEqual(state.text, expected)
            XCTAssertEqual(state.cursor, 1)
            XCTAssertEqual(state.cursorRange.upperBound, expected.count)
            state.deleteBackward()
            XCTAssertEqual(state.text, String(expected.dropFirst()))
        }
    }
}

extension CepheusTests {
    func testPhrasePrefixesAndFallback() {
        var state = TextEditorState("ab")
        state.move(to: 1)
        state.insert("nihaoshijie", using: .zhHansPinyin)
        XCTAssertEqual(state.candidates.first, "你好世界")
        XCTAssertTrue(state.candidates.contains("你"))
        state.select("你好")
        XCTAssertEqual(state.composition, "shijie")
        state.select("世界")
        XCTAssertEqual(state.text, "a你好世界b")
        XCTAssertEqual(state.cursor, 5)
        state.insert("zhongguo", using: .zhHantPinyin)
        XCTAssertTrue(state.candidates.contains("中國"))
        state.select("中國")
        state.insert("nihc", using: .zhHansFlypyShuangpin)
        state.select("你好")
        XCTAssertEqual(state.text, "a你好世界中國你好b")
    }

    func testLearningOnSubmit() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var state = TextEditorState("", frequency: WordFrequency(defaults: defaults))
        state.insert("beijing", using: .zhHansPinyin)
        XCTAssertEqual(state.candidates.first, "北京")
        state.select("背景")
        XCTAssertNil(defaults.object(forKey: WordFrequency.key))
        state.insert("beijing", using: .zhHansPinyin)
        XCTAssertEqual(state.candidates.first, "背景")
        state.saveLearning()
        var next = TextEditorState("", frequency: WordFrequency(defaults: defaults))
        next.insert("beijing", using: .zhHansPinyin)
        XCTAssertEqual(next.candidates.first, "背景")
        next.setLearning(false)
        XCTAssertEqual(next.candidates.first, "北京")
        next.select("北京")
        next.saveLearning()
        XCTAssertEqual(defaults.dictionary(forKey: WordFrequency.key)?.count, 1)
    }

    func testJapanese() {
        for (input, expected) in [("nihon","日本"), ("toukyou","東京"), ("konnichiha","こんにちは"),
                                  ("gakkou","がっこう"), ("sushi","スシ"), ("arigatou","ありがとう")] {
            var state = TextEditorState("")
            for c in input { state.insert(String(c), using: .jaRomaji) }
            XCTAssertTrue(state.candidates.contains(expected))
            state.select(expected)
            XCTAssertEqual(state.text, expected)
        }
    }

    func testHangul() {
        var state = TextEditorState("a!")
        state.move(to: 1)
        for key in "ㅎㅏㄴㄱㅡㄹ" { state.insert(String(key), using: .koDubeolsik) }
        XCTAssertEqual(state.text, "a한글!")
        state.deleteBackward()
        XCTAssertEqual(state.text, "a한그!")
        state.insert("ㄹㅏ", using: .koDubeolsik)
        XCTAssertEqual(state.text, "a한그라!")
        XCTAssertEqual(Hangul.compose("ㄱㅗㅏㄴㅊㅏㄹ"), "관찰")
        XCTAssertEqual(Hangul.compose("ㄷㅏㄺ"), "닭")
        XCTAssertEqual(Hangul.compose("ㅇㅏㄴㄴㅕㅇㅎㅏㅅㅔㅇㅛ"), "안녕하세요")
    }

    func testDirectInput() {
        let cases: [(CepheusInputMethods, String)] = [
            (.frAZERTY, "français"), (.deQWERTZ, "größer"), (.esQWERTY, "español"),
            (.ruJCUKEN, "привет"), (.arArabic, "مرحبا")
        ]
        for (method, text) in cases {
            var state = TextEditorState("")
            for c in text { state.insert(String(c), using: method) }
            XCTAssertEqual(state.text, text)
            XCTAssertTrue(state.composition.isEmpty)
        }
    }
}

extension CepheusTests {
    func testReusingPhrasePrefixes() {
        var state = TextEditorState("")
        for key in "nihaoshijie" { state.insert(String(key), using: .zhHansPinyin) }
        XCTAssertEqual(state.candidates.first, "你好世界")
        state.deleteBackward()
        XCTAssertEqual(state.candidates.first, "你好世界")
        XCTAssertEqual(state.markedRange, 0..<10)
        XCTAssertTrue(state.candidates.contains("你好"))
        state.move(to: 0)
        state.insert("a", using: .zhHansPinyin)
        XCTAssertFalse(state.candidates.contains("你好"))
        state.deleteBackward()
        XCTAssertTrue(state.candidates.contains("你好"))
        state.finish()
        state.insert("vsgo", using: .zhHansFlypyShuangpin)
        XCTAssertEqual(state.candidates.first, "中国")
    }

    func testLongKoreanRun() {
        var state = TextEditorState("")
        state.insert(String(repeating: "ㅎㅏㄴㄱㅡㄹ", count: 20), using: .koDubeolsik)
        XCTAssertEqual(state.text, String(repeating: "한글", count: 20))
        state.deleteBackward()
        XCTAssertTrue(state.text.hasSuffix("한그"))
        XCTAssertEqual(state.cursor, state.text.count)
    }
}

extension CepheusTests {
    func testLanguageHistoryUsesThreeDistinctGroups() {
        XCTAssertEqual(KeyboardLanguage.recent(in: "").map(\.id), ["English"])
        let first = KeyboardLanguage.updating("", with: .jaRomaji)
        XCTAssertEqual(KeyboardLanguage.recent(in: first).map(\.id), ["日本語", "English"])
        XCTAssertEqual(KeyboardLanguage.recent(in: "removed-layout").map(\.id), ["English"])
        var history = "removed-layout"
        for method in [CepheusInputMethods.frAZERTY, .jaRomaji, .koDubeolsik, .zhHansPinyin, .zhHansWubi] {
            history = KeyboardLanguage.updating(history, with: method)
        }
        XCTAssertEqual(KeyboardLanguage.lastMethod(in: history), .zhHansWubi)
        XCTAssertEqual(KeyboardLanguage.recent(in: history).map(\.id), ["简体中文", "한국어", "日本語"])
        history = KeyboardLanguage.updating(history, with: .jaRomaji)
        XCTAssertEqual(KeyboardLanguage.recent(in: history).map(\.id), ["日本語", "简体中文", "한국어"])
        let methods = KeyboardLanguage.all.flatMap(\.options)
        XCTAssertEqual(Set(methods), Set(CepheusInputMethods.allCases))
        XCTAssertEqual(methods.count, CepheusInputMethods.allCases.count)
    }

    func testLearningAcrossAllCandidateMethods() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let inputs: [(CepheusInputMethods, String)] = [
            (.zhHansPinyin, "ni"), (.zhHansWubi, "wqiy"), (.zhHansFlypyShuangpin, "ni"),
            (.zhHantPinyin, "ni"), (.zhHantZhuyin, "ㄋㄧ"), (.zhHantCangjie, "a"),
            (.zhHantQuick, "of"), (.jaRomaji, "nihon"), (.jaKana, "にほん")
        ]
        XCTAssertEqual(Set(inputs.map(\.0)), Set(CepheusInputMethods.allCases.filter(\.hasCandidates)))
        for (method, input) in inputs {
            var draft = TextEditorState("", frequency: WordFrequency(defaults: defaults))
            draft.insert(input, using: method)
            let preferred = try XCTUnwrap(draft.candidates.dropFirst().first)
            draft.select(preferred)
            draft.saveLearning()
            var next = TextEditorState("", frequency: WordFrequency(defaults: defaults))
            next.insert(input, using: method)
            XCTAssertEqual(next.candidates.first, preferred, method.rawValue)
            let unlearned = method.match(input).1.first
            var secure = TextEditorState("")
            secure.insert(input, using: method)
            XCTAssertEqual(secure.candidates.first, unlearned)
        }
    }
}

extension CepheusTests {
    func testPartialPinyinAndMarkedReplacement() {
        for method in [CepheusInputMethods.zhHansPinyin, .zhHantPinyin] {
            var state = TextEditorState("👨‍👩‍👧‍👦!")
            state.move(to: 1)
            state.insert("w", using: method)
            XCTAssertEqual(Array(state.candidates.prefix(2)), ["我", "王"])
            XCTAssertEqual(state.markedRange, 1..<2)
            state.pressSpace()
            XCTAssertEqual(state.text, "👨‍👩‍👧‍👦我!")
            XCTAssertNil(state.markedRange)
            state.insert("zh", using: method)
            XCTAssertTrue(state.candidates.contains("中"))
            state.insert("ong", using: method)
            state.select("中")
            XCTAssertEqual(state.text, "👨‍👩‍👧‍👦我中!")
            state.pressSpace()
            XCTAssertEqual(state.text, "👨‍👩‍👧‍👦我中 !")
        }
    }

    func testSpaceUsesFirstVisibleCandidate() throws {
        var state = TextEditorState("")
        state.insert("nih", using: .zhHansPinyin)
        XCTAssertEqual(state.candidates.first, "你好")
        XCTAssertEqual(state.markedRange, 0..<3)
        state.insert("ao", using: .zhHansPinyin)
        XCTAssertEqual(state.markedRange, 0..<5)
        state.pressSpace()
        XCTAssertEqual(state.text, "你好")
        state.insert("shi", using: .zhHansPinyin)
        state.changePage(by: 1)
        let visible = try XCTUnwrap(state.candidatePage.items.first)
        state.pressSpace()
        XCTAssertEqual(state.text, "你好" + visible)
        XCTAssertEqual(state.candidateOffset, 0)
    }

    func testKanaFlickAndVoicing() {
        let directions: [(Double, Double)] = [(0,0), (-14,0), (0,-12), (13,1), (1,14)]
        for group in KanaPad.groups.filter({ $0.count == 5 }) {
            XCTAssertEqual(directions.map { KanaPad.flick(group, x: $0.0, y: $0.1) }.joined(), group)
        }
        var state = TextEditorState("")
        state.insert("にほん", using: .jaKana)
        XCTAssertTrue(state.candidates.contains("日本"))
        state.select("日本")
        state.insert("は", using: .jaKana)
        state.modifyKana()
        XCTAssertEqual(state.composition, "ば")
        state.modifyKana()
        XCTAssertEqual(state.composition, "ぱ")
        state.pressSpace()
        XCTAssertEqual(state.text, "日本ぱ")
    }

    func testRememberOffErasesAllHistoryAndInvalidatesDrafts() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var pending = WordFrequency(defaults: defaults)
        pending.record("我", for: "w")
        defaults.set(["🌱"], forKey: EmojiStore.recentKey)
        defaults.set("ja-romaji", forKey: KeyboardLanguage.historyKey)
        defaults.set(["word": 1], forKey: WordFrequency.key)
        defaults.set(false, forKey: "CepheusRecentUsedEmojiCollectionsAllowed")
        XCTAssertFalse(ChoiceMemory.migrate(defaults))
        for key in [WordFrequency.key, EmojiStore.recentKey, KeyboardLanguage.historyKey] {
            XCTAssertNil(defaults.object(forKey: key))
        }
        defaults.set(true, forKey: ChoiceMemory.key)
        pending.save()
        XCTAssertNil(defaults.object(forKey: WordFrequency.key))
    }
}

extension CepheusTests {
    func testRepeatedKanaTapsAndConfirmation() {
        var state = TextEditorState("")
        state.tapGroup("かきくけこ", kana: true, time: 1)
        state.tapGroup("かきくけこ", kana: true, time: 1.2)
        XCTAssertEqual(state.composition, "き")
        state.tapGroup("かきくけこ", kana: true, time: 2.2)
        state.confirmKana()
        XCTAssertEqual(state.text, "きか")
        XCTAssertTrue(state.composition.isEmpty)
        state.insert("にほん", using: .jaKana)
        state.nextKanaCandidate()
        XCTAssertEqual(state.highlighted, 0)
        XCTAssertEqual(state.text, "きかにほん")
        state.confirmKana()
        XCTAssertEqual(state.text, "きか日本")
        XCTAssertNil(state.highlighted)
        XCTAssertNil(state.markedRange)
        state.tapGroup("ABC", kana: false, time: 4)
        state.tapGroup("ABC", kana: false, time: 4.2)
        XCTAssertEqual(state.text, "きか日本B")
    }
}
