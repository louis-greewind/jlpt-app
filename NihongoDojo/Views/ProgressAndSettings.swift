import SwiftUI
import Charts

struct ProgressTabView: View {
    @Environment(ProgressStore.self) private var store
    private var levelExams: [ExamRecord] { store.exams.filter { ($0.level ?? "n5") == Content.level.rawValue } }

    var body: some View {
        NavigationStack {
            List {
                Section("Overview") {
                    row("Words/cards seen", "\(store.seenCount)")
                    row("Cards learned", "\(store.learnedCount)")
                    row("Streak", "\(store.streak) days")
                    row("XP", "\(store.xp)")
                    row("Mock exams taken (\(Content.level.title))", "\(levelExams.count)")
                }
                Section("Skills (average drill score)") {
                    ForEach(["Vocabulary", "Kanji", "Grammar", "Reading", "Listening", "Speaking", "Kana"], id: \.self) { k in
                        HStack {
                            Text(k); Spacer()
                            if let a = store.drillAverage(k) { Text("\(a)%").bold() } else { Text("—").foregroundStyle(.secondary) }
                        }
                    }
                }
                Section("Mock exam scores") {
                    if levelExams.isEmpty {
                        Text("Take a mock exam to see your score trend.").foregroundStyle(.secondary)
                    } else {
                        Chart(Array(levelExams.enumerated()), id: \.element.id) { i, e in
                            LineMark(x: .value("Exam", i + 1), y: .value("Score", e.total))
                            PointMark(x: .value("Exam", i + 1), y: .value("Score", e.total))
                            RuleMark(y: .value("Pass", MockScoring.passTotal)).foregroundStyle(.green.opacity(0.5))
                        }
                        .chartYScale(domain: 0...180)
                        .frame(height: 180)
                        ForEach(levelExams.reversed().prefix(10)) { e in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text("Practice Exam \(e.testID)")
                                    Text(e.date, style: .date).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(e.total)/180").bold().foregroundStyle(e.passed ? .green : .orange)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Progress")
        }
    }

    private func row(_ t: String, _ v: String) -> some View {
        HStack { Text(t); Spacer(); Text(v).foregroundStyle(.secondary) }
    }
}

struct SettingsView: View {
    @Environment(ProgressStore.self) private var store
    @State private var confirmReset = false
    @AppStorage("nihongodojo.level") private var levelRaw = JLPTLevel.n5.rawValue

    var body: some View {
        @Bindable var store = store
        Form {
            Section("Level") {
                Picker("JLPT level", selection: $levelRaw) {
                    ForEach(JLPTLevel.allCreated) { Text("\($0.title) · \($0.blurb)").tag($0.rawValue) }
                }
            }
            Section("Study") {
                Stepper("Daily goal: \(store.dailyGoal) cards", value: $store.dailyGoal, in: 5...100, step: 5)
            }
            Section("Exam date") {
                Toggle("Set JLPT exam date", isOn: Binding(
                    get: { store.examDate != nil },
                    set: { store.examDate = $0 ? Calendar.current.date(byAdding: .month, value: 3, to: Date()) : nil }))
                if store.examDate != nil {
                    DatePicker("Date", selection: Binding(get: { store.examDate ?? Date() }, set: { store.examDate = $0 }),
                               displayedComponents: .date)
                }
            }
            Section {
                NavigationLink("Credits and licenses") { CreditsView() }
                Button("Reset all progress", role: .destructive) { confirmReset = true }
            }
        }
        .navigationTitle("Settings")
        .confirmationDialog("Erase all progress?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Erase", role: .destructive) { store.resetAll() }
        }
    }
}

struct CreditsView: View {
    var body: some View {
        List {
            Section("Dictionary and example data") {
                credit("JMdict / KANJIDIC2", "© Electronic Dictionary Research and Development Group (EDRDG), licensed CC BY-SA 4.0. Converted to JSON by the jmdict-simplified project (scriptin).")
                credit("Tatoeba", "Example sentences from tatoeba.org, contributed by its community, licensed CC BY 2.0 FR. Each sentence's original authors are credited on tatoeba.org.")
                credit("KanjiVG", "Stroke-order data © Ulrich Apel and contributors, licensed CC BY-SA 3.0.")
                credit("JLPT N5 word list", "N5 vocabulary selection from the community word list at github.com/elzup/jlpt-word-list (MIT), itself compiled from public JLPT study lists.")
            }
            Section("Original content") {
                credit("Lessons and exams", "The N5 and N4 grammar lessons, grammar questions, reading passages, listening scripts and practice exams were written for this app. They are not official JLPT questions.")
            }
            Section {
                Text("Nihongo Dojo is an independent study aid. It is not affiliated with or endorsed by the Japan Foundation or JEES, the organisers of the JLPT.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Credits")
    }

    private func credit(_ t: String, _ d: String) -> some View {
        VStack(alignment: .leading, spacing: 4) { Text(t).font(.headline); Text(d).font(.footnote).foregroundStyle(.secondary) }
    }
}
