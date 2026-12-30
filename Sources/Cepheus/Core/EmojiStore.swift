import Foundation

func loadDictionary<Value: Decodable>(_ name: String) -> [String: Value] {
    guard let url = Bundle.module.url(forResource: name, withExtension: "plist"),
          let data = try? Data(contentsOf: url),
          let result = try? PropertyListDecoder().decode([String: Value].self, from: data)
    else { return [:] }
    return result
}

enum EmojiStore {
    struct Subgroup: Identifiable {
        let id: Int
        let items: [String]
    }

    struct Group: Identifiable {
        let id: Int
        let subgroups: [Subgroup]
        let items: [String]
    }

    static let recentKey = "Cepheus-recentUsedEmoji"
    static let groups: [Group] = {
        let data: [String: [String: [String]]] = loadDictionary("EmojiDictionary")
        return data.keys.compactMap(Int.init).sorted().map { id in
            let entries = data[String(id)] ?? [:]
            let subgroups = entries.keys.compactMap(Int.init).sorted().map {
                Subgroup(id: $0, items: entries[String($0)] ?? [])
            }
            return Group(id: id, subgroups: subgroups, items: subgroups.flatMap(\.items))
        }
    }()

    static func record(_ emoji: String, in previous: [String]) -> [String] {
        [emoji] + previous.filter { $0 != emoji }
    }
}
