import Foundation

// MARK: - Content models (loaded from bundled JSON)

struct Example: Codable, Hashable { let ja: String; let en: String }

struct Vocab: Codable, Identifiable, Hashable {
    let id: String
    let word: String
    let reading: String
    let meaning: String
    let pos: String
    let examples: [Example]
}

struct KanjiWord: Codable, Hashable { let word: String; let reading: String; let meaning: String }

struct Kanji: Codable, Identifiable, Hashable {
    var id: String { kanji }
    let kanji: String
    let strokes: Int
    let grade: Int?
    let on: [String]
    let kun: [String]
    let meanings: [String]
    let words: [KanjiWord]
    let codepoint: String
}

struct Sentence: Codable, Identifiable, Hashable {
    var id: String { "t\(tatoeba_ja)-\(tatoeba_en)" }
    let ja: String
    let en: String
    let tatoeba_en: String
    let tatoeba_ja: String
    let author: String
}

struct KanaPair: Codable, Identifiable, Hashable {
    var id: String { hira }
    let group: String
    let hira: String
    let kata: String
    let romaji: String
}

struct LessonExample: Codable, Hashable { let ja: String; let reading: String; let en: String }

struct Lesson: Codable, Identifiable, Hashable {
    var id: String { title }
    let title: String
    let meaning: String
    let formation: String
    let examples: [LessonExample]
    let note: String
}

struct GrammarQuestion: Codable, Identifiable, Hashable {
    let id: String
    let prompt: String
    let correct: String
    let wrong: [String]
    let why: String
}

struct ScriptLine: Codable, Hashable { let who: String; let text: String }

struct MockQuestion: Codable, Identifiable, Hashable {
    var id: String { (passage ?? "") + prompt + choices.joined() }
    let type: String
    let passage: String?
    let script: [ScriptLine]?
    let prompt: String
    let choices: [String]
    let answer: Int
    let why: String
}

struct MockSection: Codable, Hashable {
    let name: String
    let minutes: Int
    let questions: [MockQuestion]
}

struct MockTest: Codable, Identifiable, Hashable {
    let id: Int
    let title: String
    let sections: [MockSection]
}

// MARK: - Levels

enum JLPTLevel: String, CaseIterable, Identifiable, Codable {
    case n5, n4, n3, n2, n1
    var id: String { rawValue }
    var title: String { rawValue.uppercased() }
    var blurb: String {
        switch self {
        case .n5: return "Beginner"
        case .n4: return "Elementary"
        case .n3: return "Intermediate"
        case .n2: return "Upper intermediate"
        case .n1: return "Advanced"
        }
    }
    /// Pass marks: (total, knowledge minimum, listening minimum). Published N5/N4 values; others approximate.
    var passMarks: (total: Int, knowledge: Int, listening: Int) {
        switch self {
        case .n5: return (80, 38, 19)
        case .n4: return (90, 38, 19)
        default: return (95, 19, 19)
        }
    }

    private static let key = "nihongodojo.level"
    static var saved: JLPTLevel {
        get { UserDefaults.standard.string(forKey: key).flatMap(JLPTLevel.init(rawValue:)) ?? .n5 }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: key) }
    }
}

// MARK: - Loader

/// All level-dependent content is read through `Content`; change `Content.level` and rebuild the view tree.
/// Resources that do not exist yet for a level (e.g. grammar lessons for N3) load as empty arrays.
enum Content {
    nonisolated(unsafe) static var level: JLPTLevel = JLPTLevel.saved
    nonisolated(unsafe) private static var cache: [String: Any] = [:]

    static func load<T: Decodable>(_ name: String, as type: T.Type = T.self) -> T {
        guard let value: T = loadIfPresent(name) else { fatalError("Missing or invalid resource \(name).json") }
        return value
    }

    static func loadIfPresent<T: Decodable>(_ name: String) -> T? {
        if let hit = cache[name] as? T { return hit }
        guard let url = Bundle.module.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let value = try? JSONDecoder().decode(T.self, from: data) else { return nil }
        cache[name] = value
        return value
    }

    private static func items<T: Decodable>(_ suffix: String) -> [T] {
        loadIfPresent("\(level.rawValue)_\(suffix)") ?? []
    }

    static var vocab: [Vocab] { items("vocab") }
    static var kanji: [Kanji] { items("kanji") }
    static var sentences: [Sentence] { items("sentences") }
    static var lessons: [Lesson] { items("lessons") }
    static var grammarQuestions: [GrammarQuestion] { items("grammar_questions") }
    static var mockTests: [MockTest] { items("mock_tests") }
    static let kana: [KanaPair] = load("n5_kana")
    /// codepoint (e.g. "04e8c") -> SVG path strings, one per stroke, in writing order (KanjiVG).
    static var strokes: [String: [String]] { loadIfPresent("\(level.rawValue)_strokes") ?? [:] }
}
