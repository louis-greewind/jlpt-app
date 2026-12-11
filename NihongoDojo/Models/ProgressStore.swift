import Foundation
import Observation

struct CardState: Codable {
    var box: Int = 0
    var due: Date = .distantPast
}

struct ExamRecord: Codable, Identifiable {
    var id = UUID()
    let date: Date
    let testID: Int
    var level: String? = nil  // nil = N5 (records saved before level support)
    let knowledgeScore: Int   // 0...120
    let listeningScore: Int   // 0...60
    let passed: Bool
    var total: Int { knowledgeScore + listeningScore }
}

struct DrillRecord: Codable, Identifiable {
    var id = UUID()
    let date: Date
    let kind: String          // e.g. "Grammar", "Listening", "Speaking"
    let correct: Int
    let total: Int
}

@Observable
final class ProgressStore {
    var dailyGoal: Int { didSet { save() } }
    var examDate: Date? { didSet { save() } }
    private(set) var cards: [String: CardState] = [:]
    private(set) var exams: [ExamRecord] = []
    private(set) var drills: [DrillRecord] = []
    private(set) var xp = 0
    private(set) var streak = 0
    private(set) var lastStudyDay: Date?
    private(set) var reviewedToday = 0
    private(set) var reviewedDay: Date?
    private(set) var weakIDs: Set<String> = []     // question ids answered wrong recently

    private struct Snapshot: Codable {
        var dailyGoal: Int
        var examDate: Date?
        var cards: [String: CardState]
        var exams: [ExamRecord]
        var drills: [DrillRecord]
        var xp: Int, streak: Int
        var lastStudyDay: Date?
        var reviewedToday: Int
        var reviewedDay: Date?
        var weakIDs: Set<String>
    }

    private let key = "nihongodojo.n5.snapshot.v1"
    static let intervals = [0, 1, 2, 4, 8, 16]

    init() {
        dailyGoal = 20
        if let data = UserDefaults.standard.data(forKey: key),
           let s = try? JSONDecoder().decode(Snapshot.self, from: data) {
            dailyGoal = s.dailyGoal; examDate = s.examDate; cards = s.cards; exams = s.exams
            drills = s.drills; xp = s.xp; streak = s.streak; lastStudyDay = s.lastStudyDay
            reviewedToday = s.reviewedToday; reviewedDay = s.reviewedDay; weakIDs = s.weakIDs
        }
        rollDay()
    }

    private func save() {
        let s = Snapshot(dailyGoal: dailyGoal, examDate: examDate, cards: cards, exams: exams, drills: drills,
                         xp: xp, streak: streak, lastStudyDay: lastStudyDay, reviewedToday: reviewedToday,
                         reviewedDay: reviewedDay, weakIDs: weakIDs)
        if let data = try? JSONEncoder().encode(s) { UserDefaults.standard.set(data, forKey: key) }
    }

    private func rollDay() {
        let cal = Calendar.current
        if let d = reviewedDay, !cal.isDateInToday(d) { reviewedToday = 0 }
        if let last = lastStudyDay, !cal.isDateInToday(last), !cal.isDateInYesterday(last) { streak = 0 }
    }

    private func markStudied() {
        rollDay()
        if let last = lastStudyDay, Calendar.current.isDateInToday(last) {} else {
            streak += 1
            lastStudyDay = Date()
        }
        reviewedDay = Date()
    }

    // MARK: Spaced repetition
    func isDue(_ id: String) -> Bool { (cards[id]?.due ?? .distantPast) <= Date() }
    func box(of id: String) -> Int { cards[id]?.box ?? 0 }

    func review(_ id: String, knewIt: Bool) {
        var st = cards[id] ?? CardState()
        st.box = knewIt ? min(st.box + 1, 5) : 0
        st.due = knewIt
            ? Calendar.current.date(byAdding: .day, value: Self.intervals[st.box], to: Date()) ?? Date()
            : Date().addingTimeInterval(600)
        cards[id] = st
        reviewedToday += 1
        xp += knewIt ? 10 : 2
        markStudied()
        save()
    }

    var learnedCount: Int { cards.values.filter { $0.box >= 3 }.count }
    var seenCount: Int { cards.count }

    // MARK: Drills and exams
    func recordDrill(kind: String, correct: Int, total: Int) {
        drills.append(DrillRecord(date: Date(), kind: kind, correct: correct, total: total))
        xp += correct * 5
        markStudied()
        save()
    }

    func recordExam(_ r: ExamRecord) {
        exams.append(r)
        xp += r.total
        markStudied()
        save()
    }

    func noteQuestion(_ id: String, correct: Bool) {
        if correct { weakIDs.remove(id) } else { weakIDs.insert(id) }
        save()
    }

    func drillAverage(_ kind: String) -> Int? {
        let d = drills.filter { $0.kind == kind && $0.total > 0 }
        guard !d.isEmpty else { return nil }
        return d.map { Int(Double($0.correct) / Double($0.total) * 100) }.reduce(0, +) / d.count
    }

    var daysToExam: Int? {
        guard let d = examDate else { return nil }
        let cal = Calendar.current
        return cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: cal.startOfDay(for: d)).day
    }

    func resetAll() {
        cards = [:]; exams = []; drills = []; xp = 0; streak = 0
        lastStudyDay = nil; reviewedToday = 0; reviewedDay = nil; weakIDs = []
        save()
    }
}
