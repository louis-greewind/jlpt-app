import Foundation

/// Text helpers for the speaking and dictation checks.
enum TextMatch {
    /// Removes punctuation and spaces; converts katakana to hiragana so comparisons are script-insensitive.
    static func normalize(_ s: String) -> String {
        var out = ""
        for u in s.unicodeScalars {
            let v = u.value
            if CharacterSet.punctuationCharacters.contains(u) || CharacterSet.whitespacesAndNewlines.contains(u) { continue }
            if v >= 0x30A1 && v <= 0x30F6, let h = Unicode.Scalar(v - 0x60) { out.unicodeScalars.append(h) }
            else { out.unicodeScalars.append(u) }
        }
        return out
    }

    static func levenshtein(_ a: [Character], _ b: [Character]) -> Int {
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var prev = Array(0...b.count)
        for i in 1...a.count {
            var cur = [i] + Array(repeating: 0, count: b.count)
            for j in 1...b.count {
                cur[j] = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1))
            }
            prev = cur
        }
        return prev[b.count]
    }

    /// 0...100 similarity between what was expected and what was heard/typed.
    static func similarity(expected: String, actual: String) -> Int {
        let e = Array(normalize(expected)), a = Array(normalize(actual))
        guard !e.isEmpty else { return 0 }
        let d = levenshtein(e, a)
        return max(0, Int((1 - Double(d) / Double(max(e.count, a.count))) * 100))
    }
}
