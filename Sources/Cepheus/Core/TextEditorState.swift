import Foundation

struct TextEditorState {
    private(set) var text: String
    private(set) var cursor: Int
    private(set) var composition = ""
    private(set) var syllable = ""
    private(set) var candidates: [String] = []
    private var method = CepheusInputMethods.enABC
    private var start = 0
    private var length: Int

    private var lookup = PhraseLookup()
    private var wordCodes: [String: String] = [:]
    private var frequency: WordFrequency?
    private var jamo = ""
    private var hangulLength = 0

    init(_ value: String, frequency: WordFrequency? = nil) {
        self.frequency = frequency
        text = value
        length = value.count
        cursor = length
    }

    var cursorRange: ClosedRange<Int> {
        composition.isEmpty ? 0...length : start...(start + composition.count)
    }

    func display(masked: Bool) -> String {
        masked ? String(repeating: "•", count: length) : text
    }

    mutating func setLearning(_ enabled: Bool) {
        frequency = enabled ? WordFrequency() : nil
        if !composition.isEmpty { refresh(length: composition.count) }
    }

    mutating func saveLearning() {
        frequency?.save()
    }

    mutating func move(to position: Int) {
        lastTap = nil
        if position != cursor { jamo = ""; hangulLength = 0 }
        let range = cursorRange
        cursor = min(max(position, range.lowerBound), range.upperBound)
    }

    mutating func finish() {
        lastTap = nil
        composition = ""
        syllable = ""
        highlighted = nil
        candidateOffset = 0
        candidates = []
        wordCodes = [:]
        lookup = PhraseLookup()
        jamo = ""
        hangulLength = 0
    }

    mutating func insert(_ value: String, using method: CepheusInputMethods = .enABC) {
        lastTap = nil
        guard !value.isEmpty else { return }
        if method == .koDubeolsik {
            if self.method != method { finish() }
            self.method = method
            for key in value {
                jamo.append(key)
                replaceHangul()
            }
            return
        }
        if !method.hasCandidates || method != self.method { finish() }
        self.method = method
        if composition.isEmpty { start = cursor }
        let index = cursor == length ? text.endIndex : text.index(text.startIndex, offsetBy: cursor)
        let suffixLength = text.utf8.distance(from: index, to: text.endIndex)
        text.insert(contentsOf: value, at: index)
        // Inserting a combining mark or ZWJ can merge adjacent graphemes.
        let boundary = text.utf8.index(text.endIndex, offsetBy: -suffixLength)
        let first = text.utf8.index(boundary, offsetBy: -value.utf8.count)
        if first.samePosition(in: text) != nil, boundary.samePosition(in: text) != nil {
            let added = value.count
            length += added
            cursor += added
        } else {
            length = text.count
            cursor = min(length, text[..<boundary].count)
        }
        if method.hasCandidates {
            refresh(length: composition.count + value.count)
        }
    }

    private mutating func replaceHangul() {
        let end = text.index(text.startIndex, offsetBy: cursor)
        let begin = text.index(end, offsetBy: -hangulLength)
        let (result, lastStart) = Hangul.composition(jamo)
        text.replaceSubrange(begin..<end, with: result)
        cursor += result.count - hangulLength
        length += result.count - hangulLength
        hangulLength = result.count
        // Keep the last syllable live across a window boundary, including a possible final consonant.
        if jamo.count >= 32 {
            jamo = String(jamo.dropFirst(lastStart))
            hangulLength = 1
        }
    }

    mutating func deleteBackward() {
        lastTap = nil
        if !jamo.isEmpty {
            jamo.removeLast()
            replaceHangul()
            return
        }
        guard cursor > cursorRange.lowerBound else { return }
        let index = text.index(text.startIndex, offsetBy: cursor - 1)
        text.remove(at: index)
        length = text.count
        cursor = min(length, cursor - 1)
        if !composition.isEmpty { refresh(length: composition.count - 1) }
    }

    private(set) var candidateOffset = 0
    private(set) var highlighted: Int?
    private var lastTap: (group: String, index: Int, time: TimeInterval)?

    mutating func nextKanaCandidate() {
        guard !candidates.isEmpty else { return }
        let index = ((highlighted ?? (candidateOffset - 1)) + 1) % candidates.count
        highlighted = index
        candidateOffset = index / pageSize * pageSize
        lastTap = nil
    }

    mutating func changePage(by pages: Int) {
        let offset = candidateOffset + pages * pageSize
        guard candidates.indices.contains(offset) else { return }
        candidateOffset = offset
        highlighted = nil
        lastTap = nil
    }

    mutating func confirmKana() {
        if let highlighted { select(candidates[highlighted]) }
        else { finish() }
    }

    mutating func tapGroup(_ group: String, kana: Bool, time: TimeInterval) {
        guard !group.isEmpty else { return }
        var index = 0
        if let tap = lastTap, tap.group == group, time - tap.time < 0.75, cursor > cursorRange.lowerBound {
            index = (tap.index + 1) % group.count
            deleteBackward()
        }
        let key = String(group.dropFirst(index).prefix(1))
        insert(key, using: kana && !"「」〜".contains(key) ? .jaKana : .enABC)
        lastTap = (group, index, time)
    }

    var candidatePage: CandidatePage {
        CandidatePage(candidates, offset: candidateOffset, size: pageSize)
    }

    var pageSize: Int { candidates.contains { $0.count > 1 } ? 3 : 6 }

    var markedRange: Range<Int>? {
        guard !composition.isEmpty else { return nil }
        let count = candidatePage.items.first.map { (wordCodes[$0] ?? syllable).count } ?? composition.count
        return start..<(start + count)
    }

    mutating func pressSpace() {
        if let choice = candidatePage.items.first { select(choice) }
        else { insert(" ") }
    }

    mutating func select(_ candidate: String) {
        guard !syllable.isEmpty, !candidate.isEmpty, candidates.contains(candidate) else { return }
        let code = wordCodes[candidate] ?? syllable
        if method.hasCandidates {
            frequency?.record(candidate, for: method.rawValue + ":" + code)
        }
        let lower = text.index(text.startIndex, offsetBy: start)
        let upper = text.index(lower, offsetBy: code.count)
        text.replaceSubrange(lower..<upper, with: candidate)
        length = text.count
        let remaining = composition.count - code.count
        cursor = min(length, max(cursor - code.count, start) + candidate.count)
        start += candidate.count
        refresh(length: remaining)
    }

    private mutating func refresh(length: Int) {
        lastTap = nil
        highlighted = nil
        candidateOffset = 0
        composition = String(text.dropFirst(start).prefix(length))
        wordCodes = [:]
        guard !composition.isEmpty else { finish(); return }
        let input = String(composition.prefix(method == .jaRomaji || method == .jaKana ? 32 : 24))
        (syllable, candidates) = method.match(input)
        let prefix = method.rawValue + ":"
        let singles = frequency?.rank(candidates, for: prefix + syllable) ?? candidates
        guard method.usesPinyin else {
            candidates = singles
            return
        }
        var words: [String] = []
        for (code, options) in lookup.words(in: input, method: method, first: syllable) {
            let ranked = frequency?.rank(options, for: prefix + code) ?? options
            for word in ranked where wordCodes[word] == nil {
                words.append(word)
                wordCodes[word] = code
            }
        }
        candidates = words + singles
    }
}
