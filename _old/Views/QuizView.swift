import SwiftUI

struct QuizView: View {
    @Environment(ProgressStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let level: JLPTLevel
    let section: Topic?
    let count: Int
    let timed: Bool

    @State private var questions: [Question] = []
    @State private var index = 0
    @State private var selected: Int?
    @State private var correct = 0
    @State private var finished = false
    @State private var remaining = 0
    @State private var loaded = false
    @State private var recorded = false

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Group {
            if !loaded {
                ProgressView()
            } else if questions.isEmpty {
                ContentUnavailableView("Not enough content", systemImage: "tray",
                    description: Text("Add more \(level.rawValue) items to unlock this quiz."))
            } else if finished {
                resultView
            } else {
                questionView(questions[index])
            }
        }
        .navigationTitle(section?.rawValue ?? "Mock test")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard !loaded else { return }
            questions = QuizEngine.questions(level: level, section: section, count: count)
            remaining = level.mockMinutes * 60
            loaded = true
        }
        .onReceive(ticker) { _ in
            guard timed, loaded, !finished, !questions.isEmpty else { return }
            remaining -= 1
            if remaining <= 0 { finish() }
        }
    }

    private func questionView(_ q: Question) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Question \(index + 1) / \(questions.count)").font(.subheadline).foregroundStyle(.secondary)
                    Spacer()
                    if timed {
                        Label(String(format: "%d:%02d", remaining / 60, remaining % 60), systemImage: "timer")
                            .monospacedDigit().foregroundStyle(remaining < 60 ? .red : .primary)
                    }
                }
                ProgressView(value: Double(index), total: Double(questions.count)).tint(.red)
                Text(q.prompt).font(.title3.bold()).padding(.vertical, 8)
                ForEach(q.choices.indices, id: \.self) { i in
                    Button { choose(i, q) } label: {
                        HStack {
                            Text(q.choices[i]).multilineTextAlignment(.leading)
                            Spacer()
                            if let s = selected, !timed {
                                if i == q.answer { Image(systemName: "checkmark.circle.fill") }
                                else if i == s { Image(systemName: "xmark.circle.fill") }
                            }
                        }
                        .padding().frame(maxWidth: .infinity)
                        .background(background(for: i, q), in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .disabled(selected != nil)
                }
                if let s = selected, !timed {
                    Text(s == q.answer ? "Correct! 🎉" : "Not quite.").font(.headline)
                    Text(q.explanation).foregroundStyle(.secondary)
                }
                if selected != nil {
                    Button(index + 1 == questions.count ? "Finish" : "Next") { advance() }
                        .buttonStyle(.borderedProminent).frame(maxWidth: .infinity)
                }
            }
            .padding()
        }
    }

    private func background(for i: Int, _ q: Question) -> Color {
        guard let s = selected else { return Color(.secondarySystemBackground) }
        if timed { return i == s ? Color.red.opacity(0.2) : Color(.secondarySystemBackground) }
        if i == q.answer { return .green.opacity(0.3) }
        if i == s { return .red.opacity(0.3) }
        return Color(.secondarySystemBackground)
    }

    private func choose(_ i: Int, _ q: Question) {
        selected = i
        if i == q.answer { correct += 1 }
    }

    private func advance() {
        selected = nil
        if index + 1 >= questions.count { finish() } else { index += 1 }
    }

    private func finish() {
        guard !recorded else { return }
        recorded = true
        finished = true
        store.record(QuizResult(date: Date(), level: level, section: section?.rawValue ?? "Mock test",
                                correct: correct, total: questions.count))
    }

    private var resultView: some View {
        let pct = questions.isEmpty ? 0 : Int(Double(correct) / Double(questions.count) * 100)
        return VStack(spacing: 16) {
            Text("\(pct)%").font(.system(size: 72, weight: .heavy)).foregroundStyle(pct >= 60 ? .green : .orange)
            Text("\(correct) of \(questions.count) correct").font(.title3)
            Text(pct >= 80 ? "素晴らしい! Excellent." : pct >= 60 ? "Good — keep going!" : "Keep practicing — you'll get there.")
                .foregroundStyle(.secondary)
            Button("Done") { dismiss() }.buttonStyle(.borderedProminent)
        }.padding()
    }
}
