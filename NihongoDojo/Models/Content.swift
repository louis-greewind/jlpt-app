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

// MARK: - Loader

enum Content {
    static func load<T: Decodable>(_ name: String, as type: T.Type = T.self) -> T {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let value = try? JSONDecoder().decode(T.self, from: data) else {
            fatalError("Missing or invalid resource \(name).json")
        }
        return value
    }

    static let vocab: [Vocab] = load("n5_vocab")
    static let kanji: [Kanji] = load("n5_kanji")
    static let sentences: [Sentence] = load("n5_sentences")
    static let kana: [KanaPair] = load("n5_kana")
    static let lessons: [Lesson] = load("n5_lessons")
    static let grammarQuestions: [GrammarQuestion] = load("n5_grammar_questions")
    static let mockTests: [MockTest] = load("n5_mock_tests")
    /// codepoint (e.g. "04e8c") -> SVG path strings, one per stroke, in writing order (KanjiVG).
    static let strokes: [String: [String]] = load("n5_strokes")
}
