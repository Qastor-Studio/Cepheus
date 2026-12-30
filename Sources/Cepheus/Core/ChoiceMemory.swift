import Foundation

enum ChoiceMemory {
    static let key = "CepheusRememberChoices"
    static let generationKey = "CepheusFrequencyReset"
    private static let oldKeys = ["CepheusLearnsWords", "CepheusRecentUsedEmojiCollectionsAllowed"]

    // A previous opt-out applies to the combined preference as well.
    static let initial = migrate(.standard)

    static func migrate(_ defaults: UserDefaults) -> Bool {
        if let value = defaults.object(forKey: key) as? Bool { return value }
        let enabled = !oldKeys.contains { defaults.object(forKey: $0) as? Bool == false }
        if !enabled { disable(in: defaults) }
        for old in oldKeys { defaults.removeObject(forKey: old) }
        return enabled
    }

    static func disable(in defaults: UserDefaults) {
        defaults.set(false, forKey: key)
        for name in [WordFrequency.key, EmojiStore.recentKey, KeyboardLanguage.historyKey] {
            defaults.removeObject(forKey: name)
        }
        // Invalidate pending selections, even if re-enabled before a draft closes.
        defaults.set(defaults.integer(forKey: generationKey) + 1, forKey: generationKey)
    }
}
