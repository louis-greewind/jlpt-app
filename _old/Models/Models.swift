import Foundation

enum JLPTLevel: String, CaseIterable, Codable, Identifiable {
    case n5 = "N5", n4 = "N4", n3 = "N3", n2 = "N2", n1 = "N1"
    var id: String { rawValue }
    var blurb: String {
        switch self {
        case .n5: "Beginner"
        case .n4: "Elementary"
        case .n3: "Intermediate"
        case .n2: "Upper-intermediate"
        case .n1: "Advanced"
        }
    }
    /// Official-style mock exam length in minutes (scaled-down for the app).
    var mockMinutes: Int {
        switch self {
        case .n5: 15
        case .n4: 20
        case .n3: 25
        case .n2: 30
        case .n1: 35
        }
    }
}

enum Topic: String, CaseIterable, Codable, Identifiable {
    case vocabulary = "Vocabulary", kanji = "Kanji", grammar = "Grammar"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .vocabulary: "textformat.abc"
        case .kanji: "character.book.closed.fill"
        case .grammar: "text.book.closed.fill"
        }
    }
}

struct VocabItem: Identifiable, Hashable {
    var id: String { "v-\(word)" }
    let level: JLPTLevel
    let word: String
    let reading: String
    let meaning: String
}

struct KanjiItem: Identifiable, Hashable {
    var id: String { "k-\(kanji)" }
    let level: JLPTLevel
    let kanji: String
    let onyomi: String
    let kunyomi: String
    let meaning: String
}

struct GrammarItem: Identifiable, Hashable {
    var id: String { "g-\(pattern)" }
    let level: JLPTLevel
    let pattern: String
    let meaning: String
    let example: String
    let translation: String
}

struct Question: Identifiable, Hashable {
    let id = UUID()
    let level: JLPTLevel
    let section: Topic
    let prompt: String
    let choices: [String]
    let answer: Int
    let explanation: String
}

/// A flashcard that can be reviewed with spaced repetition.
struct Card: Identifiable, Hashable {
    let id: String
    let front: String
    let sub: String       // reading
    let back: String      // meaning
    let section: Topic
}

struct CardState: Codable {
    var box: Int = 0          // Leitner box 0...5
    var due: Date = .distantPast
}

struct QuizResult: Codable, Identifiable {
    var id = UUID()
    let date: Date
    let level: JLPTLevel
    let section: String
    let correct: Int
    let total: Int
    var percent: Int { total == 0 ? 0 : Int((Double(correct) / Double(total) * 100).rounded()) }
}
