import SwiftUI

struct ExamListView: View {
    @Environment(ProgressStore.self) private var store
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Original practice exams in the JLPT \(Content.level.title) format. They are written for this app and are not copies of official papers.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if Content.mockTests.isEmpty {
                    Text("Practice exams for \(Content.level.title) are not available yet.").foregroundStyle(.secondary)
                }
                ForEach(Content.mockTests) { t in
                    NavigationLink { ExamRunner(test: t) } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(t.title).font(.headline)
                            let n = t.sections.map(\.questions.count).reduce(0, +)
                            Text("\(n) questions · \(t.sections.map(\.minutes).reduce(0, +)) min").font(.subheadline).foregroundStyle(.secondary)
                            if let best = store.exams.filter({ $0.testID == t.id && ($0.level ?? "n5") == Content.level.rawValue }).map(\.total).max() {
                                Text("Best score: \(best) / 180").font(.caption).foregroundStyle(.green)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Mock Exams")
        }
    }
}

struct ExamRunner: View {
    @Environment(ProgressStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let test: MockTest

    enum Phase { case intro, running(Int), review }
    @State private var phase: Phase = .intro
    @State private var answers: [String: Int] = [:]
    @State private var index = 0
    @State private var remaining = 0
    @State private var plays: [String: Int] = [:]
    @State private var record: ExamRecord?
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Group {
            switch phase {
            case .intro: intro
            case .running(let s): section(s)
            case .review: review
            }
        }
        .navigationTitle(test.title)
        .navigationBarTitleDisplayModeInline()
        .onReceive(ticker) { _ in
            guard case .running(let s) = phase else { return }
            remaining -= 1
            if remaining <= 0 { endSection(s) }
        }
    }

    // MARK: intro
    private var intro: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Before you start").font(.title2.bold())
                ForEach(Array(test.sections.enumerated()), id: \.offset) { _, s in
                    Card { VStack(alignment: .leading) {
                        Text(s.name).font(.headline)
                        Text("\(s.questions.count) questions · \(s.minutes) minutes").foregroundStyle(.secondary)
                    } }
                }
                Text("Each section is timed and cannot be reopened once finished. Listening audio can be played twice per question. No feedback is shown until the end.")
                    .font(.subheadline).foregroundStyle(.secondary)
                Button { start(0) } label: {
                    Text("Start exam").font(.headline).frame(maxWidth: .infinity).padding()
                        .background(Color.red, in: RoundedRectangle(cornerRadius: 14)).foregroundStyle(.white)
                }
            }.padding()
        }
    }

    private func start(_ s: Int) {
        index = 0
        remaining = test.sections[s].minutes * 60
        phase = .running(s)
    }

    // MARK: running
    private func section(_ s: Int) -> some View {
        let sec = test.sections[s]
        let q = sec.questions[index]
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("\(sec.name) · \(index + 1)/\(sec.questions.count)").font(.subheadline).foregroundStyle(.secondary)
                    Spacer()
                    Label(String(format: "%d:%02d", remaining / 60, remaining % 60), systemImage: "timer")
                        .monospacedDigit().foregroundStyle(remaining < 120 ? .red : .primary)
                }
                ProgressView(value: Double(index + 1), total: Double(sec.questions.count)).tint(.red)
                if let passage = q.passage { Card { Text(passage) } }
                if let script = q.script {
                    let used = plays[q.id] ?? 0
                    Button {
                        guard used < 2 else { return }
                        plays[q.id] = used + 1
                        Speaker.shared.speak(script: script)
                    } label: {
                        Label(used >= 2 ? "No plays left" : "Play audio (\(2 - used) left)", systemImage: "play.circle.fill")
                            .font(.headline).frame(maxWidth: .infinity).padding()
                            .background(Color.red.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
                    }.buttonStyle(.plain).disabled(used >= 2)
                }
                Text(q.prompt).font(.title3.bold())
                ChoiceList(choices: q.choices, answer: q.answer, selected: answers[q.id], reveal: false) { i in answers[q.id] = i }
                HStack {
                    Button("Previous") { if index > 0 { index -= 1 } }.disabled(index == 0).buttonStyle(.bordered)
                    Spacer()
                    if index + 1 < sec.questions.count {
                        Button("Next") { Speaker.shared.stop(); index += 1 }.buttonStyle(.borderedProminent)
                    } else {
                        Button(s + 1 < test.sections.count ? "Finish section" : "Finish exam") { endSection(s) }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }.padding()
        }
    }

    private func endSection(_ s: Int) {
        Speaker.shared.stop()
        if s + 1 < test.sections.count {
            start(s + 1)
        } else {
            finishExam()
        }
    }

    // MARK: scoring
    private func fraction(_ sections: [MockSection]) -> Double {
        let qs = sections.flatMap(\.questions)
        let correct = qs.filter { answers[$0.id] == $0.answer }.count
        return MockScoring.fraction(correct: correct, of: qs.count)
    }

    private func finishExam() {
        let knowledge = fraction(test.sections.filter { $0.name != "Listening" })
        let listening = fraction(test.sections.filter { $0.name == "Listening" })
        let r = MockScoring.score(knowledgeFraction: knowledge, listeningFraction: listening)
        let rec = ExamRecord(date: Date(), testID: test.id, knowledgeScore: r.knowledge, listeningScore: r.listening, passed: r.passed, level: Content.level.rawValue)
        record = rec
        store.recordExam(rec)
        for q in test.sections.flatMap(\.questions) { store.noteQuestion(q.id, correct: answers[q.id] == q.answer) }
        phase = .review
    }

    // MARK: review
    private var review: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let r = record {
                    VStack(spacing: 8) {
                        Text(r.passed ? "PASS" : "NOT YET").font(.system(size: 44, weight: .heavy)).foregroundStyle(r.passed ? .green : .orange)
                        Text("Total \(r.total) / 180 (pass mark \(MockScoring.passTotal))").font(.headline)
                        Text("Vocabulary, Grammar & Reading: \(r.knowledgeScore) / 120 (minimum \(MockScoring.passKnowledge))")
                        Text("Listening: \(r.listeningScore) / 60 (minimum \(MockScoring.passListening))")
                        Text("Scores are scaled estimates; real JLPT scoring uses equating that can differ.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }.frame(maxWidth: .infinity)
                }
                Divider()
                Text("Review").font(.title3.bold())
                ForEach(Array(test.sections.enumerated()), id: \.offset) { _, sec in
                    Text(sec.name).font(.headline)
                    ForEach(sec.questions) { q in
                        let mine = answers[q.id]
                        VStack(alignment: .leading, spacing: 4) {
                            if let p = q.passage { Text(p).font(.footnote).foregroundStyle(.secondary) }
                            Text(q.prompt).font(.subheadline.bold())
                            Text("Your answer: \(mine.map { q.choices[$0] } ?? "—")").foregroundStyle(mine == q.answer ? .green : .red)
                            if mine != q.answer { Text("Correct: \(q.choices[q.answer])").foregroundStyle(.green) }
                            if !q.why.isEmpty { Text(q.why).font(.footnote).foregroundStyle(.secondary) }
                            if let script = q.script {
                                Text(script.map { "\($0.who == "N" ? "" : ($0.who == "F" ? "女: " : "男: "))\($0.text)" }.joined(separator: "\n"))
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                        .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                    }
                }
                Button("Close") { dismiss() }.buttonStyle(.borderedProminent)
            }.padding()
        }
    }
}
