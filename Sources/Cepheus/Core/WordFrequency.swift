import Foundation

// A session buffers selections. Only a submitted, nonsecure draft updates the store.
struct WordFrequency {
    static let key = "CepheusWordFrequency"
    static let limit = 256
    private let defaults: UserDefaults
    private var scores: [String: Int]?
    private var changes: [String: Int] = [:]

    private let generation: Int

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        generation = defaults.integer(forKey: ChoiceMemory.generationKey)
    }

    private mutating func load() {
        if scores == nil { scores = defaults.dictionary(forKey: Self.key) as? [String: Int] ?? [:] }
    }

    mutating func record(_ word: String, for code: String) {
        load()
        let key = code + ":" + word
        if changes.count < Self.limit || changes[key] != nil {
            changes[key, default: 0] += 1
        }
    }

    mutating func rank(_ words: [String], for code: String) -> [String] {
        guard words.count > 1 else { return words }
        load()
        guard scores?.isEmpty == false || !changes.isEmpty else { return words }
        var preferred: [(String, Int)] = []
        var others: [String] = []
        let prefix = code + ":"
        for word in words {
            let key = prefix + word
            let score = (scores?[key] ?? 0) + (changes[key] ?? 0)
            if score > 0 { preferred.append((word, score)) }
            else { others.append(word) }
        }
        return preferred.sorted { $0.1 > $1.1 }.map(\.0) + others
    }

    mutating func save() {
        guard !changes.isEmpty, defaults.object(forKey: ChoiceMemory.key) as? Bool != false,
              generation == defaults.integer(forKey: ChoiceMemory.generationKey) else { return }
        var merged = defaults.dictionary(forKey: Self.key) as? [String: Int] ?? [:]
        for (key, count) in changes { merged[key] = min(255, merged[key, default: 0] + count) }
        if merged.count > Self.limit {
            let top = merged.sorted { $0.value > $1.value }.prefix(Self.limit)
            merged = Dictionary(uniqueKeysWithValues: top.map { ($0.key, max(1, $0.value / 2)) })
        }
        defaults.set(merged, forKey: Self.key)
        scores = merged
        changes = [:]
    }
}
