import Foundation

enum QuizEngine {
    static func cards(level: JLPTLevel, section: Topic) -> [Card] {
        switch section {
        case .vocabulary:
            return SeedData.vocab.filter { $0.level == level }
                .map { Card(id: $0.id, front: $0.word, sub: $0.reading, back: $0.meaning, section: .vocabulary) }
        case .kanji:
            return SeedData.kanji.filter { $0.level == level }
                .map { Card(id: $0.id, front: $0.kanji,
                            sub: "音 \($0.onyomi)  訓 \($0.kunyomi)", back: $0.meaning, section: .kanji) }
        case .grammar:
            return SeedData.grammar.filter { $0.level == level }
                .map { Card(id: $0.id, front: $0.pattern, sub: $0.example,
                            back: "\($0.meaning)\n\($0.translation)", section: .grammar) }
        }
    }

    static func questions(level: JLPTLevel, section: Topic?, count: Int) -> [Question] {
        var pool: [Question] = []
        if section == nil || section == .vocabulary { pool += vocabQuestions(level) }
        if section == nil || section == .kanji { pool += kanjiQuestions(level) }
        if section == nil || section == .grammar {
            pool += SeedData.grammarQuestions.filter { $0.level == level }.map(shuffledChoices)
        }
        return Array(pool.shuffled().prefix(count))
    }

    private static func shuffledChoices(_ q: Question) -> Question {
        let correct = q.choices[q.answer]
        let c = q.choices.shuffled()
        return Question(level: q.level, section: q.section, prompt: q.prompt, choices: c,
                        answer: c.firstIndex(of: correct)!, explanation: q.explanation)
    }

    private static func vocabQuestions(_ level: JLPTLevel) -> [Question] {
        let items = SeedData.vocab.filter { $0.level == level }
        guard items.count >= 4 else { return [] }
        return items.map { item in
            let wrong = items.filter { $0 != item }.shuffled().prefix(3).map(\.meaning)
            let choices = (wrong + [item.meaning]).shuffled()
            return Question(level: level, section: .vocabulary,
                            prompt: "What does 「\(item.word)」 (\(item.reading)) mean?",
                            choices: choices, answer: choices.firstIndex(of: item.meaning)!,
                            explanation: "\(item.word) (\(item.reading)) = \(item.meaning)")
        }
    }

    private static func kanjiQuestions(_ level: JLPTLevel) -> [Question] {
        let items = SeedData.kanji.filter { $0.level == level }
        guard items.count >= 4 else { return [] }
        return items.map { item in
            let wrong = items.filter { $0 != item }.shuffled().prefix(3).map(\.meaning)
            let choices = (wrong + [item.meaning]).shuffled()
            return Question(level: level, section: .kanji,
                            prompt: "What is the meaning of the kanji 「\(item.kanji)」?",
                            choices: choices, answer: choices.firstIndex(of: item.meaning)!,
                            explanation: "\(item.kanji): on \(item.onyomi) / kun \(item.kunyomi) — \(item.meaning)")
        }
    }
}
