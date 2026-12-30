enum Japanese {
    private static let words = CodeTable("Japanese")
    private static let kana: [String: String] = {
        var result: [String: String] = [
            "shi":"し", "chi":"ち", "tsu":"つ", "fu":"ふ", "ji":"じ", "ja":"じゃ", "ju":"じゅ", "jo":"じょ",
            "ya":"や", "yu":"ゆ", "yo":"よ", "wa":"わ", "wo":"を", "wi":"うぃ", "we":"うぇ", "vu":"ゔ",
            "xtsu":"っ", "ltsu":"っ", "xtu":"っ", "ltu":"っ", "fa":"ふぁ", "fi":"ふぃ", "fe":"ふぇ", "fo":"ふぉ",
            "she":"しぇ", "che":"ちぇ", "je":"じぇ", "tsa":"つぁ", "ti":"ち", "di":"ぢ", "-":"ー"
        ]
        for (prefix, row) in ["":"あいうえお", "k":"かきくけこ", "s":"さしすせそ", "t":"たちつてと",
                              "n":"なにぬねの", "h":"はひふへほ", "m":"まみむめも", "r":"らりるれろ",
                              "g":"がぎぐげご", "z":"ざじずぜぞ", "d":"だぢづでど", "b":"ばびぶべぼ",
                              "p":"ぱぴぷぺぽ", "x":"ぁぃぅぇぉ", "l":"ぁぃぅぇぉ"] {
            for (vowel, symbol) in zip("aiueo", row) { result[prefix + String(vowel)] = String(symbol) }
        }
        for (prefix, base) in ["ky":"き", "gy":"ぎ", "sh":"し", "sy":"し", "jy":"じ", "zy":"じ", "ch":"ち",
                               "ty":"ち", "ny":"に", "hy":"ひ", "by":"び", "py":"ぴ", "my":"み", "ry":"り",
                               "xy":"", "ly":""] {
            for (vowel, symbol) in zip("auo", "ゃゅょ") { result[prefix + String(vowel)] = base + String(symbol) }
        }
        return result
    }()

    static func candidates(_ code: String) -> [String] {
        var rest = code[...]
        var hira = ""
        while let c = rest.first {
            let after = rest.dropFirst()
            if c == "n", after.first.map({ !"aiueoy".contains($0) }) ?? true {
                hira += "ん"
                rest = after == "n" ? after.dropFirst() : after
            } else if c == after.first && !"aiueon".contains(c) {
                hira += "っ"
                rest = after
            } else if let key = (1...min(4, rest.count)).reversed().first(where: { kana[String(rest.prefix($0))] != nil }) {
                hira += kana[String(rest.prefix(key))] ?? ""
                rest = rest.dropFirst(key)
            } else {
                return []
            }
        }
        return conversions(hira)
    }

    static func conversions(_ hira: String) -> [String] {
        guard !hira.isEmpty else { return [] }
        let kata = hira.unicodeScalars.reduce(into: "") { result, scalar in
            if let value = UnicodeScalar(scalar.value + 0x60), (0x3041...0x3096).contains(scalar.value) {
                result.unicodeScalars.append(value)
            } else { result.unicodeScalars.append(scalar) }
        }
        let matches = words[hira]
        return hira.count > 1 ? matches + [hira, kata] : [hira, kata] + matches
    }
}

// Centre, left, up, right, down. Empty slots leave the centre key unchanged.
enum KanaPad {
    static let groups = ["あいうえお", "かきくけこ", "さしすせそ", "たちつてと", "なにぬねの",
                         "はひふへほ", "まみむめも", "や「ゆ」よ", "らりるれろ", "", wa, "、。？！"]
    static let wa = "わをんー〜"
    static let variants = ["あぁ","いぃ","うぅゔ","えぇ","おぉ","つっづ","やゃ","ゆゅ","よょ","わゎ",
                           "かが","きぎ","くぐ","けげ","こご","さざ","しじ","すず","せぜ","そぞ",
                           "ただ","ちぢ","てで","とど","はばぱ","ひびぴ","ふぶぷ","へべぺ","ほぼぽ"]

    static func flick(_ group: String, x: Double, y: Double) -> String {
        let slot: Int
        if max(abs(x), abs(y)) < 8 { slot = 0 }
        else if abs(x) > abs(y) { slot = x < 0 ? 1 : 3 }
        else { slot = y < 0 ? 2 : 4 }
        return String(group.dropFirst(slot < group.count ? slot : 0).prefix(1))
    }
}

extension TextEditorState {
    mutating func modifyKana() {
        let offset = cursor - cursorRange.lowerBound
        guard offset > 0, let previous = composition.prefix(offset).last,
              let group = KanaPad.variants.first(where: { $0.contains(previous) }),
              let index = group.firstIndex(of: previous) else { return }
        let next = group.index(after: index)
        deleteBackward()
        insert(String(group[next == group.endIndex ? group.startIndex : next]), using: .jaKana)
    }
}
