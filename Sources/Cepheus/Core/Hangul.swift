// Standard two-set Korean keyboard. Work only on the active run of jamo.
enum Hangul {
    private static let initial = Array("ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ")
    private static let vowel = Array("ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ")
    private static let final = Array(" ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ")
    private static let pairs: [String: Character] = [
        "ㅗㅏ":"ㅘ", "ㅗㅐ":"ㅙ", "ㅗㅣ":"ㅚ", "ㅜㅓ":"ㅝ", "ㅜㅔ":"ㅞ", "ㅜㅣ":"ㅟ", "ㅡㅣ":"ㅢ",
        "ㄱㅅ":"ㄳ", "ㄴㅈ":"ㄵ", "ㄴㅎ":"ㄶ", "ㄹㄱ":"ㄺ", "ㄹㅁ":"ㄻ", "ㄹㅂ":"ㄼ", "ㄹㅅ":"ㄽ",
        "ㄹㅌ":"ㄾ", "ㄹㅍ":"ㄿ", "ㄹㅎ":"ㅀ", "ㅂㅅ":"ㅄ"
    ]

    static func compose(_ keys: String) -> String {
        composition(keys).text
    }

    static func composition(_ keys: String) -> (text: String, lastStart: Int) {
        let array = Array(keys)
        var output = ""
        var i = 0
        var lastStart = 0
        func at(_ index: Int) -> Character { index < array.count ? array[index] : " " }
        while i < array.count {
            lastStart = i
            guard let lead = initial.firstIndex(of: at(i)), var middle = vowel.firstIndex(of: at(i + 1)) else {
                output.append(array[i])
                i += 1
                continue
            }
            i += 2
            if let combined = pairs[String([at(i - 1), at(i)])], let v = vowel.firstIndex(of: combined) {
                middle = v
                i += 1
            }
            var tail = 0
            if i < array.count, let t = final.firstIndex(of: at(i)), !vowel.contains(at(i + 1)) {
                tail = t
                i += 1
                if let combined = pairs[String([at(i - 1), at(i)])],
                   let t = final.firstIndex(of: combined), !vowel.contains(at(i + 1)) {
                    tail = t
                    i += 1
                }
            }
            if let scalar = UnicodeScalar(0xAC00 + (lead * 21 + middle) * 28 + tail) {
                output.unicodeScalars.append(scalar)
            }
        }
        return (output, lastStart)
    }
}
