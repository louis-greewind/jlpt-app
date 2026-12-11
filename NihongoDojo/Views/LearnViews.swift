import SwiftUI

struct LearnHubView: View {
    var body: some View {
        NavigationStack {
            List {
                NavigationLink { KanaView() } label: {
                    NavRow(title: "Hiragana & Katakana", subtitle: "Charts, sound, writing practice, quiz", icon: "textformat")
                }
                NavigationLink { VocabListView() } label: {
                    NavRow(title: "Vocabulary", subtitle: "\(Content.vocab.count) \(Content.level.title) words with audio and examples", icon: "text.book.closed.fill")
                }
                NavigationLink { KanjiListView() } label: {
                    NavRow(title: "Kanji", subtitle: "\(Content.kanji.count) kanji with stroke order and writing", icon: "character.book.closed.fill")
                }
                NavigationLink { LessonListView() } label: {
                    NavRow(title: "Grammar", subtitle: "\(Content.lessons.count) lessons with examples", icon: "list.bullet.rectangle.fill")
                }
            }
            .navigationTitle("Learn")
        }
    }
}

// MARK: - Kana

struct KanaView: View {
    @State private var katakana = false
    @State private var group = "Basic"
    private var groups: [String] { ["Basic", "Dakuten", "Combinations"] }
    private var items: [KanaPair] { Content.kana.filter { $0.group == group } }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Picker("Script", selection: $katakana) {
                    Text("ひらがな").tag(false)
                    Text("カタカナ").tag(true)
                }.pickerStyle(.segmented)
                Picker("Group", selection: $group) {
                    ForEach(groups, id: \.self) { Text($0).tag($0) }
                }.pickerStyle(.segmented)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                    ForEach(items) { k in
                        NavigationLink { KanaDetail(pair: k, katakana: katakana) } label: {
                            VStack(spacing: 2) {
                                Text(katakana ? k.kata : k.hira).font(.title.bold())
                                Text(k.romaji).font(.caption).foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity).padding(.vertical, 10)
                            .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                        }.buttonStyle(.plain)
                    }
                }
                NavigationLink { KanaQuiz(katakana: katakana) } label: {
                    Label("Quiz: \(katakana ? "katakana" : "hiragana")", systemImage: "questionmark.circle.fill")
                        .frame(maxWidth: .infinity).padding()
                        .background(Color.red, in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(.white)
                }
            }
            .padding()
        }
        .navigationTitle("Kana")
        .navigationBarTitleDisplayModeInline()
    }
}

struct KanaDetail: View {
    let pair: KanaPair
    let katakana: Bool
    private var char: String { katakana ? pair.kata : pair.hira }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text(char).font(.system(size: 110, weight: .bold))
                Text(pair.romaji).font(.title2).foregroundStyle(.secondary)
                SpeakButton(text: pair.hira, rate: 0.35)
                if char.count == 1, let cp = char.unicodeScalars.first.map({ String(format: "%05x", $0.value) }),
                   let strokes = Content.strokes[cp], !strokes.isEmpty {
                    Text("Stroke order").font(.headline)
                    StrokeAnimationView(strokes: strokes.map(StrokePath.init(svg:)))
                        .frame(width: 220, height: 220)
                    Text("Write it").font(.headline)
                    WritingPad(strokes: strokes.map(StrokePath.init(svg:)))
                } else {
                    Text("Combination kana: write the two small characters one after the other.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .navigationTitle(char)
        .navigationBarTitleDisplayModeInline()
    }
}

struct KanaQuiz: View {
    let katakana: Bool
    var body: some View {
        let pool = Content.kana
        let qs: [MockQuestion] = Array(pool.shuffled().prefix(15)).map { k in
            let correct = katakana ? k.kata : k.hira
            let wrong = pool.filter { $0.id != k.id }.shuffled().prefix(3).map { katakana ? $0.kata : $0.hira }
            let choices = ([correct] + wrong).shuffled()
            return MockQuestion(type: "kana", passage: nil, script: nil,
                                prompt: "Which one is “\(k.romaji)”?",
                                choices: choices, answer: choices.firstIndex(of: correct)!, why: "\(correct) = \(k.romaji)")
        }
        QuizRunner(title: katakana ? "Katakana quiz" : "Hiragana quiz", kind: "Kana", questions: qs)
    }
}

// MARK: - Vocabulary

struct VocabListView: View {
    @Environment(ProgressStore.self) private var store
    @State private var search = ""

    private var items: [Vocab] {
        guard !search.isEmpty else { return Content.vocab }
        return Content.vocab.filter {
            $0.word.contains(search) || $0.reading.contains(search) || $0.meaning.localizedCaseInsensitiveContains(search)
        }
    }

    var body: some View {
        List {
            Section {
                NavigationLink { VocabFlashcards(onlyDue: false) } label: {
                    Label("Flashcards (spaced repetition)", systemImage: "rectangle.on.rectangle.angled").foregroundStyle(.red)
                }
            }
            Section("\(items.count) words") {
                ForEach(items) { v in
                    NavigationLink { VocabDetail(vocab: v) } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(v.word).font(.title3.bold())
                                Text(v.reading).font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(v.meaning).font(.subheadline).multilineTextAlignment(.trailing).lineLimit(2)
                            MasteryDots(box: store.box(of: v.id))
                        }
                    }
                }
            }
        }
        .searchable(text: $search)
        .navigationTitle("Vocabulary")
        .navigationBarTitleDisplayModeInline()
    }
}

struct MasteryDots: View {
    let box: Int
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<5, id: \.self) { i in
                Circle().fill(i < box ? Color.green : Color.gray.opacity(0.3)).frame(width: 6, height: 6)
            }
        }
    }
}

struct VocabDetail: View {
    let vocab: Vocab
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(vocab.word).font(.system(size: 52, weight: .bold))
                    Spacer()
                    SpeakButton(text: vocab.reading)
                }
                Text(vocab.reading).font(.title2).foregroundStyle(.secondary)
                Text(vocab.meaning).font(.title3)
                if !vocab.pos.isEmpty { Text(vocab.pos).font(.subheadline).foregroundStyle(.secondary) }
                if !vocab.examples.isEmpty {
                    Divider()
                    Text("Examples").font(.headline)
                    ForEach(vocab.examples, id: \.self) { ex in
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(ex.ja).font(.title3)
                                Text(ex.en).font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                            SpeakButton(text: ex.ja)
                        }
                    }
                }
            }.padding()
        }
        .navigationTitle(vocab.word)
        .navigationBarTitleDisplayModeInline()
    }
}

struct VocabFlashcards: View {
    @Environment(ProgressStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let onlyDue: Bool
    @State private var queue: [Vocab] = []
    @State private var flipped = false
    @State private var started = false
    @State private var total = 0

    var body: some View {
        VStack(spacing: 20) {
            if !started {
                ProgressView()
            } else if let card = queue.first {
                ProgressView(value: Double(total - queue.count), total: Double(max(total, 1))).tint(.red).padding(.horizontal)
                VStack(spacing: 12) {
                    Text(card.word).font(.system(size: 56, weight: .bold)).minimumScaleFactor(0.5)
                    if flipped {
                        Divider()
                        Text(card.reading).font(.title2).foregroundStyle(.secondary)
                        Text(card.meaning).font(.title2).multilineTextAlignment(.center)
                        if let ex = card.examples.first {
                            Text(ex.ja).font(.body); Text(ex.en).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 320).padding()
                .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 20))
                .padding(.horizontal)
                .contentShape(Rectangle())
                .onTapGesture { flipped = true; Speaker.shared.speak(card.reading) }
                if flipped {
                    HStack(spacing: 16) {
                        answer("Again", "xmark", .orange, false, card)
                        answer("Got it", "checkmark", .green, true, card)
                    }.padding(.horizontal)
                } else {
                    Text("Tap the card to reveal and hear it").foregroundStyle(.secondary)
                }
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 60)).foregroundStyle(.green)
                    Text(total == 0 ? "Nothing due right now" : "Session complete — \(total) cards").font(.title3)
                    Button("Done") { dismiss() }.buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(.vertical)
        .navigationTitle("Flashcards")
        .navigationBarTitleDisplayModeInline()
        .task {
            guard !started else { return }
            let all = Content.vocab.filter { !onlyDue || store.isDue($0.id) }
            queue = Array(all.filter { store.isDue($0.id) }.shuffled().prefix(30))
            total = queue.count
            started = true
        }
    }

    private func answer(_ title: String, _ icon: String, _ color: Color, _ knew: Bool, _ card: Vocab) -> some View {
        Button {
            store.review(card.id, knewIt: knew)
            flipped = false
            var q = queue
            let c = q.removeFirst()
            if !knew { q.append(c) }
            queue = q
        } label: {
            Label(title, systemImage: icon).frame(maxWidth: .infinity).padding()
                .background(color, in: RoundedRectangle(cornerRadius: 14)).foregroundStyle(.white).font(.headline)
        }
    }
}

// MARK: - Kanji

struct KanjiListView: View {
    private let cols = [GridItem(.adaptive(minimum: 64), spacing: 8)]
    var body: some View {
        ScrollView {
            LazyVGrid(columns: cols, spacing: 8) {
                ForEach(Content.kanji) { k in
                    NavigationLink { KanjiDetail(kanji: k) } label: {
                        VStack {
                            Text(k.kanji).font(.system(size: 34, weight: .bold))
                            Text(k.meanings.first ?? "").font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                        .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                    }.buttonStyle(.plain)
                }
            }.padding()
        }
        .navigationTitle("Kanji")
        .navigationBarTitleDisplayModeInline()
    }
}

struct KanjiDetail: View {
    let kanji: Kanji
    private var paths: [StrokePath] { (Content.strokes[kanji.codepoint] ?? []).map(StrokePath.init(svg:)) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    Text(kanji.kanji).font(.system(size: 90, weight: .bold))
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("\(kanji.strokes) strokes").font(.subheadline).foregroundStyle(.secondary)
                        Text(kanji.meanings.joined(separator: ", ")).font(.title3).multilineTextAlignment(.trailing)
                    }
                }
                Group {
                    if !kanji.on.isEmpty { Text("On: ").bold() + Text(kanji.on.joined(separator: "、")) }
                    if !kanji.kun.isEmpty { Text("Kun: ").bold() + Text(kanji.kun.joined(separator: "、")) }
                }.font(.title3)
                if !paths.isEmpty {
                    Text("Stroke order").font(.headline)
                    StrokeAnimationView(strokes: paths).frame(width: 240, height: 240).frame(maxWidth: .infinity)
                    Text("Write it").font(.headline)
                    WritingPad(strokes: paths).frame(maxWidth: .infinity)
                }
                if !kanji.words.isEmpty {
                    Divider()
                    Text("Words").font(.headline)
                    ForEach(kanji.words, id: \.self) { w in
                        HStack {
                            Text(w.word).font(.title3.bold())
                            Text(w.reading).foregroundStyle(.secondary)
                            Spacer()
                            Text(w.meaning).font(.subheadline).lineLimit(1)
                            SpeakButton(text: w.reading)
                        }
                    }
                }
            }.padding()
        }
        .navigationTitle(kanji.kanji)
        .navigationBarTitleDisplayModeInline()
    }
}

// MARK: - Grammar lessons

struct LessonListView: View {
    var body: some View {
        List {
            Section {
                NavigationLink { GrammarQuizView() } label: {
                    Label("Grammar quiz", systemImage: "questionmark.circle.fill").foregroundStyle(.red)
                }
            }
            Section("Lessons") {
                ForEach(Array(Content.lessons.enumerated()), id: \.element.id) { i, l in
                    NavigationLink { LessonDetail(lesson: l) } label: {
                        VStack(alignment: .leading) {
                            Text("\(i + 1). \(l.title)").font(.headline)
                            Text(l.meaning).font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Grammar")
        .navigationBarTitleDisplayModeInline()
    }
}

struct LessonDetail: View {
    let lesson: Lesson
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(lesson.meaning).font(.title3)
                Card { VStack(alignment: .leading) { Text("Formation").font(.headline); Text(lesson.formation) } }
                Text("Examples").font(.headline)
                ForEach(lesson.examples, id: \.self) { ex in
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ex.ja).font(.title3)
                            if ex.reading != ex.ja { Text(ex.reading).font(.subheadline).foregroundStyle(.secondary) }
                            Text(ex.en).font(.subheadline)
                        }
                        Spacer()
                        SpeakButton(text: ex.reading)
                    }
                }
                if !lesson.note.isEmpty { Card { Text(lesson.note) } }
            }.padding()
        }
        .navigationTitle(lesson.title)
        .navigationBarTitleDisplayModeInline()
    }
}

struct GrammarQuizView: View {
    var body: some View {
        let qs = Content.grammarQuestions.shuffled().prefix(15).map { g -> MockQuestion in
            let choices = ([g.correct] + g.wrong).shuffled()
            return MockQuestion(type: "grammar", passage: nil, script: nil, prompt: g.prompt, choices: choices,
                                answer: choices.firstIndex(of: g.correct)!, why: g.why)
        }
        QuizRunner(title: "Grammar quiz", kind: "Grammar", questions: Array(qs))
    }
}

// MARK: - Small helper so the code compiles on every platform

extension View {
    @ViewBuilder func navigationBarTitleDisplayModeInline() -> some View {
#if os(iOS)
        self.navigationBarTitleDisplayMode(.inline)
#else
        self
#endif
    }
}
