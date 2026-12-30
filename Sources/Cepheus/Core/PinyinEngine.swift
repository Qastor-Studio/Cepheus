// Original pinyin support by 雷美淳.
import Foundation

enum PinyinEngine {
    static let dictionary: [String: [String]] = loadDictionary("PinyinDictionary")
    static let syllables = Set(dictionary.keys)
    private static let maxLength = dictionary.keys.map(\.count).max() ?? 1

    // Index short prefixes once. Interleave popular readings before offering homophones.
    private static let completions: [String: [String]] = {
        let common = "wo wang wei wen wan ni neng na shi shang shuo shui zhong zhe zai zen de dao da bu ba bei you yao yi ye ta tian hai hao hui he ren ru guo ge ke lai le ma mei ming jiu jia qu qi xiao xi chu chang cong ai an er"
            .split(separator: " ").map(String.init)
        let preferred = Set(common)
        var index: [String: [String]] = [:]
        for code in common + syllables.subtracting(preferred).sorted() {
            for size in 1..<code.count {
                index[String(code.prefix(size)), default: []].append(code)
            }
        }
        return index
    }()

    static func partial(_ input: String, lookup: (String) -> [String]) -> [String] {
        guard let codes = completions[input] else { return [] }
        let groups = codes.prefix(12).map(lookup)
        var result: [String] = []
        for index in 0..<3 {
            for group in groups where group.indices.contains(index) {
                let value = group[index]
                if !result.contains(value) { result.append(value) }
                if result.count == 18 { return result }
            }
        }
        return result
    }

    // Prefer fewer unmatched letters, then fewer syllables, then the longest first match.
    static func firstSyllable(in input: String, syllables: Set<String> = syllables) -> String {
        let letters = Array(input.lowercased())
        guard !letters.isEmpty else { return "" }
        var cost = Array(repeating: 0, count: letters.count + 1)
        var first = ""
        for i in letters.indices.reversed() {
            cost[i] = cost[i + 1] + letters.count + 1
            var key = ""
            if i == 0 { first = String(letters[i]) }
            for j in i..<min(i + maxLength, letters.count) {
                key.append(letters[j])
                if syllables.contains(key), cost[j + 1] + 1 <= cost[i] {
                    cost[i] = cost[j + 1] + 1
                    if i == 0 { first = key }
                }
            }
        }
        return first
    }
}

struct CandidatePage {
    let items: ArraySlice<String>
    let hasNext: Bool

    init(_ values: [String], offset: Int, size: Int = 6) {
        items = values.dropFirst(max(0, offset)).prefix(size)
        hasNext = items.endIndex < values.endIndex
    }
}

// Each session reuses the previous prefix matches. Appending a letter only
// searches one new code. Deletion or editing in the middle rebuilds the short list.
struct PhraseLookup {
    private static let phrases = CodeTable("Phrases")
    private static let flyWords = CodeTable("FlyWords")
    private var lastCode = ""
    private var lastMethod: CepheusInputMethods?
    private var matches: [(String, [String])] = []

    private func localized(_ entries: [String], method: CepheusInputMethods) -> [String] {
        entries.map { pair in
            guard let delimiter = pair.firstIndex(of: "|") else { return pair }
            return method == .zhHantPinyin
                ? String(pair[pair.index(after: delimiter)...]) : String(pair[..<delimiter])
        }
    }

    mutating func words(in input: String, method: CepheusInputMethods, first: String) -> [(String, [String])] {
        let fly = method == .zhHansFlypyShuangpin
        var code = String(input.prefix(fly ? 12 : 24)).lowercased()
        if fly && !code.count.isMultiple(of: 2) { code.removeLast() }
        let reuse = method == lastMethod && code.hasPrefix(lastCode)
        let cachedLength = reuse ? lastCode.count : 0
        if fly && reuse && code == lastCode { return matches }
        lastMethod = method
        lastCode = code
        var updated: [(String, [String])] = []
        while code.count > cachedLength && code.count >= (fly ? 4 : 2) && updated.count < 3 {
            let entries = fly ? Self.flyWords[code] : Self.phrases[code]
            if !entries.isEmpty {
                updated.append((code, localized(entries, method: method)))
            }
            code.removeLast(fly ? 2 : 1)
        }
        if reuse { updated.append(contentsOf: matches.prefix(3 - updated.count)) }
        matches = updated
        // Predictions consume only the typed letters and must never be cached as exact matches.
        if !fly, lastCode.count >= 3, first.count < lastCode.count,
           updated.first?.0 != lastCode, PinyinEngine.syllables.contains(first) {
            let predictions = Self.phrases.lookup(lastCode, completing: true)
            if !predictions.isEmpty {
                updated.insert((lastCode, localized(predictions, method: method)), at: 0)
            }
        }
        return updated
    }
}
