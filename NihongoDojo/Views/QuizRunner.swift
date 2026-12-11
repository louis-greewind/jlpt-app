import SwiftUI

/// Untimed practice with instant feedback. Used by all the quick drills.
struct QuizRunner: View {
    @Environment(ProgressStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let title: String
    let kind: String
    let questions: [MockQuestion]

    @State private var index = 0
    @State private var selected: Int?
    @State private var correct = 0
    @State private var finished = false
    @State private var recorded = false

    var body: some View {
        Group {
            if questions.isEmpty {
                Text("Not enough content for this drill yet.").foregroundStyle(.secondary).padding()
            } else if finished {
                result
            } else {
                question(questions[index])
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayModeInline()
    }

    private func question(_ q: MockQuestion) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Question \(index + 1) / \(questions.count)").font(.subheadline).foregroundStyle(.secondary)
                ProgressView(value: Double(index), total: Double(questions.count)).tint(.red)
                if let passage = q.passage { Card { Text(passage).font(.body) } }
                if let script = q.script {
                    Button { Speaker.shared.speak(script: script) } label: {
                        Label("Play audio", systemImage: "play.circle.fill").font(.headline)
                            .frame(maxWidth: .infinity).padding()
                            .background(Color.red.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
                    }.buttonStyle(.plain)
                }
                Text(q.prompt).font(.title3.bold())
                ChoiceList(choices: q.choices, answer: q.answer, selected: selected, reveal: selected != nil) { i in
                    selected = i
                    if i == q.answer { correct += 1 }
                    store.noteQuestion(q.id, correct: i == q.answer)
                }
                if let s = selected {
                    Text(s == q.answer ? "Correct! 🎉" : "Not quite.").font(.headline)
                    if !q.why.isEmpty { Text(q.why).foregroundStyle(.secondary) }
                    if let script = q.script, s != q.answer || true {
                        DisclosureGroup("Transcript") {
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(script, id: \.self) { Text($0.who == "N" ? $0.text : "\($0.who == "F" ? "女" : "男"): \($0.text)") }
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    Button(index + 1 == questions.count ? "Finish" : "Next") { advance() }
                        .buttonStyle(.borderedProminent).frame(maxWidth: .infinity)
                }
            }.padding()
        }
        .onAppear { if let script = q.script { Speaker.shared.speak(script: script) } }
    }

    private func advance() {
        Speaker.shared.stop()
        selected = nil
        if index + 1 >= questions.count { finish() } else { index += 1 }
    }

    private func finish() {
        finished = true
        guard !recorded else { return }
        recorded = true
        store.recordDrill(kind: kind, correct: correct, total: questions.count)
    }

    private var result: some View {
        let pct = Int(Double(correct) / Double(max(questions.count, 1)) * 100)
        return VStack(spacing: 16) {
            Text("\(pct)%").font(.system(size: 72, weight: .heavy)).foregroundStyle(pct >= 60 ? .green : .orange)
            Text("\(correct) of \(questions.count) correct").font(.title3)
            Button("Done") { dismiss() }.buttonStyle(.borderedProminent)
        }.padding()
    }
}
