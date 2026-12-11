import SwiftUI

/// Builds drill questions from the bundled content.
enum QuizBuilder {
    static func mc(_ correct: String, _ wrong: [String]) -> (choices: [String], answer: Int) {
        let c = ([correct] + wrong).shuffled()
        return (c, c.firstIndex(of: correct)!)
    }

    static func vocabMeaning(_ n: Int) -> [MockQuestion] {
        let pool = Content.vocab.filter { !$0.word.contains("～") && !$0.pos.isEmpty }
        return pool.shuffled().prefix(n).map { v in
            let first = { (s: String) in s.split(separator: ",").first.map(String.init) ?? s }
            let correct = first(v.meaning)
            let wrong = pool.filter { $0.id != v.id && first($0.meaning) != correct }.shuffled().prefix(3).map { first($0.meaning) }
            let m = mc(correct, Array(wrong))
            return MockQuestion(type: "vocab", passage: nil, script: nil,
                                prompt: "What does 「\(v.word)」(\(v.reading)) mean?",
                                choices: m.choices, answer: m.answer, why: "\(v.word) (\(v.reading)) = \(v.meaning)")
        }
    }

    static func kanjiReading(_ n: Int) -> [MockQuestion] {
        let pool = Content.vocab.filter { v in v.word.unicodeScalars.contains { $0.value >= 0x4E00 && $0.value <= 0x9FFF } && !v.word.contains("～") }
        return pool.shuffled().prefix(n).map { v in
            let wrong = pool.filter { $0.reading != v.reading && abs($0.reading.count - v.reading.count) <= 1 }.shuffled().prefix(3).map(\.reading)
            let m = mc(v.reading, Array(wrong))
            return MockQuestion(type: "kanji_reading", passage: nil, script: nil,
                                prompt: "How do you read 「\(v.word)」?", choices: m.choices, answer: m.answer,
                                why: "\(v.word) = \(v.reading) (\(v.meaning))")
        }
    }

    static func kanjiMeaning(_ n: Int) -> [MockQuestion] {
        let pool = Content.kanji
        return pool.shuffled().prefix(n).map { k in
            let correct = k.meanings.first ?? ""
            let wrong = pool.filter { $0.kanji != k.kanji }.shuffled().prefix(3).map { $0.meanings.first ?? "" }
            let m = mc(correct, Array(wrong))
            return MockQuestion(type: "kanji", passage: nil, script: nil, prompt: "What does the kanji 「\(k.kanji)」 mean?",
                                choices: m.choices, answer: m.answer,
                                why: "\(k.kanji): on \(k.on.joined(separator: "・")) / kun \(k.kun.joined(separator: "・"))")
        }
    }

    /// Listening: you hear a sentence and pick the one you heard.
    static func sentenceListening(_ n: Int) -> [MockQuestion] {
        let short = Content.sentences.filter { $0.ja.count <= 14 }
        return short.shuffled().prefix(n).map { s in
            let wrong = short.filter { $0.ja != s.ja && abs($0.ja.count - s.ja.count) <= 3 }.shuffled().prefix(3).map(\.ja)
            let m = mc(s.ja, Array(wrong))
            return MockQuestion(type: "listening_sentence", passage: nil, script: [ScriptLine(who: "N", text: s.ja)],
                                prompt: "Which sentence did you hear?", choices: m.choices, answer: m.answer, why: "\(s.ja) — \(s.en)")
        }
    }

    static var allExamListening: [MockQuestion] {
        Content.mockTests.flatMap { $0.sections.filter { $0.name == "Listening" }.flatMap(\.questions) }
    }

    static var allReading: [MockQuestion] {
        Content.mockTests.flatMap { $0.sections.flatMap(\.questions) }.filter { $0.type == "reading" }
    }

    static var allQuestions: [MockQuestion] { Content.mockTests.flatMap { $0.sections.flatMap(\.questions) } }
}

struct PracticeHubView: View {
    @Environment(ProgressStore.self) private var store
    var body: some View {
        NavigationStack {
            List {
                Section("Listening") {
                    NavigationLink {
                        QuizRunner(title: "Dialogue listening", kind: "Listening", questions: Array(QuizBuilder.allExamListening.shuffled().prefix(10)))
                    } label: { NavRow(title: "Dialogues", subtitle: "Conversations, tasks and quick replies", icon: "headphones") }
                    NavigationLink {
                        QuizRunner(title: "Sentence listening", kind: "Listening", questions: QuizBuilder.sentenceListening(10))
                    } label: { NavRow(title: "Sentences", subtitle: "Hear a sentence, pick what you heard", icon: "ear.fill") }
                }
                Section("Speaking") {
                    NavigationLink { SpeakingView() } label: {
                        NavRow(title: "Shadowing", subtitle: "Listen, repeat, and get a pronunciation score", icon: "mic.fill")
                    }
                }
                Section("Reading") {
                    NavigationLink {
                        QuizRunner(title: "Reading", kind: "Reading", questions: Array(QuizBuilder.allReading.shuffled().prefix(8)))
                    } label: { NavRow(title: "Short passages", subtitle: "Notices, notes and short stories", icon: "doc.plaintext.fill") }
                }
                Section("Vocabulary, kanji and grammar") {
                    NavigationLink { QuizRunner(title: "Word meanings", kind: "Vocabulary", questions: QuizBuilder.vocabMeaning(15)) } label: {
                        NavRow(title: "Word meanings", subtitle: "Pick the right meaning", icon: "text.book.closed.fill")
                    }
                    NavigationLink { QuizRunner(title: "Kanji readings", kind: "Kanji", questions: QuizBuilder.kanjiReading(15)) } label: {
                        NavRow(title: "Kanji readings", subtitle: "Read words written in kanji", icon: "character.book.closed.fill")
                    }
                    NavigationLink { QuizRunner(title: "Kanji meanings", kind: "Kanji", questions: QuizBuilder.kanjiMeaning(15)) } label: {
                        NavRow(title: "Kanji meanings", subtitle: "What does each kanji mean?", icon: "questionmark.circle.fill")
                    }
                    NavigationLink { GrammarQuizView() } label: {
                        NavRow(title: "Grammar", subtitle: "\(Content.grammarQuestions.count) fill-in-the-blank questions", icon: "list.bullet.rectangle.fill")
                    }
                }
                Section("Weak spots") {
                    NavigationLink {
                        QuizRunner(title: "Review mistakes", kind: "Review",
                                   questions: QuizBuilder.allQuestions.filter { store.weakIDs.contains($0.id) }.shuffled().prefix(15).map { $0 })
                    } label: { NavRow(title: "Review my mistakes", subtitle: "\(store.weakIDs.count) questions to revisit", icon: "arrow.counterclockwise") }
                }
            }
            .navigationTitle("Practice")
        }
    }
}

// MARK: - Speaking

struct SpeakingView: View {
    @Environment(ProgressStore.self) private var store
    @State private var sentences: [Sentence] = Array(Content.sentences.filter { $0.ja.count <= 16 }.shuffled().prefix(10))
    @State private var index = 0
    @State private var listener = Listener()
    @State private var scores: [Int] = []
    @State private var showEnglish = false

    var body: some View {
        let s = sentences[min(index, sentences.count - 1)]
        ScrollView {
            VStack(spacing: 16) {
                Text("Sentence \(index + 1) / \(sentences.count)").font(.subheadline).foregroundStyle(.secondary)
                Card {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(s.ja).font(.system(size: 30, weight: .bold))
                        if showEnglish { Text(s.en).foregroundStyle(.secondary) }
                    }
                }
                HStack {
                    Button { Speaker.shared.speak(s.ja, rate: 0.35) } label: { Label("Slow", systemImage: "tortoise.fill") }.buttonStyle(.bordered)
                    Button { Speaker.shared.speak(s.ja, rate: 0.5) } label: { Label("Normal", systemImage: "speaker.wave.2.fill") }.buttonStyle(.bordered)
                    Toggle("English", isOn: $showEnglish).toggleStyle(.button)
                }
                Button {
                    if listener.state == .listening { listener.stop() } else { Speaker.shared.stop(); listener.start() }
                } label: {
                    Label(listener.state == .listening ? "Stop" : "Hold to speak: tap and say it", systemImage: listener.state == .listening ? "stop.circle.fill" : "mic.circle.fill")
                        .font(.headline).frame(maxWidth: .infinity).padding()
                        .background(listener.state == .listening ? Color.orange : Color.red, in: RoundedRectangle(cornerRadius: 14))
                        .foregroundStyle(.white)
                }
                switch listener.state {
                case .denied: Text("Microphone or speech recognition permission was denied. Enable it in Settings > Nihongo Dojo.").font(.footnote).foregroundStyle(.red)
                case .unavailable: Text("Speech recognition is not available right now (it may need an internet connection).").font(.footnote).foregroundStyle(.red)
                default: EmptyView()
                }
                if listener.state == .done || !listener.transcript.isEmpty {
                    let score = TextMatch.similarity(expected: s.ja, actual: listener.transcript)
                    Card {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("I heard:").font(.caption).foregroundStyle(.secondary)
                            Text(listener.transcript.isEmpty ? "(nothing)" : listener.transcript).font(.title3)
                            Text("Match: \(score)%").font(.headline).foregroundStyle(score >= 80 ? .green : .orange)
                        }
                    }
                    if listener.state == .done {
                        Button(index + 1 >= sentences.count ? "Finish" : "Next sentence") { next(score) }
                            .buttonStyle(.borderedProminent)
                    }
                }
                Text("Tip: the recognizer may write kanji instead of kana, so the score is a rough guide. Aim to match rhythm and pronunciation.")
                    .font(.footnote).foregroundStyle(.secondary)
            }.padding()
        }
        .navigationTitle("Shadowing")
        .navigationBarTitleDisplayModeInline()
    }

    private func next(_ score: Int) {
        scores.append(score)
        listener.reset()
        if index + 1 >= sentences.count {
            let good = scores.filter { $0 >= 70 }.count
            store.recordDrill(kind: "Speaking", correct: good, total: scores.count)
            scores = []; index = 0
            sentences = Array(Content.sentences.filter { $0.ja.count <= 16 }.shuffled().prefix(10))
        } else {
            index += 1
        }
    }
}
