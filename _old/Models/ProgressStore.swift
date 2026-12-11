import Foundation
import Observation

@Observable
final class ProgressStore {
    var level: JLPTLevel { didSet { save() } }
    var dailyGoal: Int { didSet { save() } }
    private(set) var cards: [String: CardState] = [:]
    private(set) var results: [QuizResult] = []
    private(set) var xp: Int = 0
    private(set) var streak: Int = 0
    private(set) var lastStudyDay: Date?
    private(set) var reviewedToday: Int = 0
    private(set) var reviewedDay: Date?
    var examDate: Date? { didSet { save() } }

    private struct Snapshot: Codable {
        var level: JLPTLevel, dailyGoal: Int
        var cards: [String: CardState], results: [QuizResult]
        var xp: Int, streak: Int, lastStudyDay: Date?
        var reviewedToday: Int, reviewedDay: Date?, examDate: Date?
    }
    private let key = "nihongodojo.snapshot.v1"
    private static let intervals = [0, 1, 2, 4, 8, 16] // days per Leitner box

    init() {
        level = .n5; dailyGoal = 20
        if let data = UserDefaults.standard.data(forKey: key),
           let s = try? JSONDecoder().decode(Snapshot.self, from: data) {
            level = s.level; dailyGoal = s.dailyGoal; cards = s.cards; results = s.results
            xp = s.xp; streak = s.streak; lastStudyDay = s.lastStudyDay
            reviewedToday = s.reviewedToday; reviewedDay = s.reviewedDay; examDate = s.examDate
        }
        rollDayIfNeeded()
    }

    private func save() {
        let s = Snapshot(level: level, dailyGoal: dailyGoal, cards: cards, results: results,
                         xp: xp, streak: streak, lastStudyDay: lastStudyDay,
                         reviewedToday: reviewedToday, reviewedDay: reviewedDay, examDate: examDate)
        if let data = try? JSONEncoder().encode(s) { UserDefaults.standard.set(data, forKey: key) }
    }

    private func rollDayIfNeeded() {
        let cal = Calendar.current
        if let d = reviewedDay, !cal.isDateInToday(d) { reviewedToday = 0 }
        if let last = lastStudyDay, !cal.isDateInToday(last), !cal.isDateInYesterday(last) { streak = 0 }
    }

    private func markStudied() {
        let cal = Calendar.current
        rollDayIfNeeded()
        if let last = lastStudyDay, cal.isDateInToday(last) {
            // already counted today
        } else {
            streak += 1
            lastStudyDay = Date()
        }
        reviewedDay = Date()
    }

    // MARK: SRS
    func isDue(_ card: Card) -> Bool { (cards[card.id]?.due ?? .distantPast) <= Date() }
    func box(of card: Card) -> Int { cards[card.id]?.box ?? 0 }

    func review(_ card: Card, knewIt: Bool) {
        var st = cards[card.id] ?? CardState()
        st.box = knewIt ? min(st.box + 1, 5) : 0
        let days = Self.intervals[st.box]
        st.due = knewIt
            ? Calendar.current.date(byAdding: .day, value: days, to: Date()) ?? Date()
            : Date().addingTimeInterval(60 * 10)
        cards[card.id] = st
        reviewedToday += 1
        xp += knewIt ? 10 : 2
        markStudied()
        save()
    }

    var learnedCount: Int { cards.values.filter { $0.box >= 3 }.count }
    var seenCount: Int { cards.count }

    func record(_ r: QuizResult) {
        results.append(r)
        xp += r.correct * 5
        markStudied()
        save()
    }

    var averageScore: Int {
        guard !results.isEmpty else { return 0 }
        return results.map(\.percent).reduce(0, +) / results.count
    }

    var daysToExam: Int? {
        guard let d = examDate else { return nil }
        return Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()),
                                               to: Calendar.current.startOfDay(for: d)).day
    }

    func resetAll() {
        cards = [:]; results = []; xp = 0; streak = 0; lastStudyDay = nil
        reviewedToday = 0; reviewedDay = nil; save()
    }
}
