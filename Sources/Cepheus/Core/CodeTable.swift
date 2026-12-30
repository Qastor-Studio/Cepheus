import Foundation

// Sorted UTF-8 rows allow binary search without allocating a dictionary of 99k Wubi keys.
struct CodeTable {
    private let data: Data

    init(_ resource: String) {
        if let url = Bundle.module.url(forResource: resource, withExtension: "tsv"),
           let bytes = try? Data(contentsOf: url, options: .mappedIfSafe) {
            data = bytes
        } else {
            data = Data()
        }
    }

    var keys: Set<String> {
        Set(String(decoding: data, as: UTF8.self).split(separator: "\n").map {
            String($0.prefix { $0 != "\t" })
        })
    }

    subscript(key: String) -> [String] { lookup(key) }

    func lookup(_ key: String, completing: Bool = false) -> [String] {
        guard !key.isEmpty else { return [] }
        let target = Array(key.utf8)
        return data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) -> [String] in
            var low = 0
            var high = bytes.count
            while low < high {
                var start = (low + high) / 2
                while start > low && bytes[start - 1] != 10 { start -= 1 }
                var end = start
                while end < high && bytes[end] != 9 && bytes[end] != 10 { end += 1 }
                let code = bytes[start..<end]
                if code.elementsEqual(target) {
                    guard end < high, bytes[end] == 9 else { return [] }
                    let first = end + 1
                    while end < high && bytes[end] != 10 { end += 1 }
                    return String(decoding: bytes[first..<end], as: UTF8.self)
                        .split(separator: "\t").map(String.init)
                }
                if target.lexicographicallyPrecedes(code) {
                    high = start
                } else {
                    while end < high && bytes[end] != 10 { end += 1 }
                    low = end + 1
                }
            }
            // On a miss, low points at the first possible completion. Bound the
            // scan and prefer short continuations without materializing the table.
            guard completing else { return [] }
            var best = 4
            var result: [String] = []
            for _ in 0..<12 {
                guard low + target.count < bytes.count,
                      bytes[low..<(low + target.count)].elementsEqual(target) else { break }
                var end = low + target.count
                while end < bytes.count && bytes[end] != 9 && bytes[end] != 10 { end += 1 }
                let extra = end - low - target.count
                guard end < bytes.count, bytes[end] == 9 else { break }
                low = end + 1
                while low < bytes.count && bytes[low] != 10 { low += 1 }
                if extra <= best {
                    if extra < best { result.removeAll(keepingCapacity: true); best = extra }
                    if result.count < 3 {
                        let row = String(decoding: bytes[(end + 1)..<low], as: UTF8.self)
                        result.append(contentsOf: row.split(separator: "\t").prefix(3 - result.count).map(String.init))
                    }
                }
                low += 1
            }
            return result
        }
    }
}

extension CepheusInputMethods {
    private static let wubiTable = CodeTable("Wubi86")
    private static let flyTable = CodeTable("Flypy")
    private static let traditionalTable = CodeTable("Traditional")
    private static let traditionalSyllables = traditionalTable.keys
    private static let zhuyinTable = CodeTable("Zhuyin")
    private static let cangjieTable = CodeTable("Cangjie")
    private static let quickTable = CodeTable("Quick")

    var hasCandidates: Bool {
        switch self {
        case .zhHansPinyin, .zhHansWubi, .zhHansFlypyShuangpin, .zhHantPinyin,
             .zhHantZhuyin, .zhHantQuick, .zhHantCangjie, .jaRomaji, .jaKana: return true
        default: return false
        }
    }

    var usesPinyin: Bool {
        self == .zhHansPinyin || self == .zhHantPinyin || self == .zhHansFlypyShuangpin
    }

    func match(_ input: String) -> (String, [String]) {
        let lower = input.lowercased()
        let key: String
        let values: [String]
        switch self {
        case .jaKana: return (input, Japanese.conversions(input))
        case .jaRomaji: return (lower, Japanese.candidates(lower))
        case .enABC, .koDubeolsik, .frAZERTY, .deQWERTZ, .esQWERTY, .ruJCUKEN, .arArabic: return ("", [])
        case .zhHansPinyin, .zhHantPinyin:
            key = PinyinEngine.firstSyllable(in: lower, syllables: self == .zhHantPinyin ? Self.traditionalSyllables : PinyinEngine.syllables)
            func lookup(_ code: String) -> [String] {
                self == .zhHansPinyin ? PinyinEngine.dictionary[code] ?? [] : Self.traditionalTable[code]
            }
            values = lookup(key)
            if lower.count < 6, key != lower || values.isEmpty {
                let partial = PinyinEngine.partial(lower, lookup: lookup)
                if !partial.isEmpty { return (lower, partial) }
            }
        case .zhHansFlypyShuangpin:
            key = String(lower.prefix(2))
            values = Self.flyTable[key]
        case .zhHansWubi:
            key = String(lower.prefix(4))
            values = Self.wubiTable[key]
        case .zhHantCangjie:
            key = String(lower.prefix(5))
            values = Self.cangjieTable[key]
        case .zhHantQuick:
            key = String(lower.prefix(2))
            values = Self.quickTable[key]
        case .zhHantZhuyin:
            key = String(lower.prefix(4))
            values = Self.zhuyinTable[key]
        }
        return (key, values)
    }
}
