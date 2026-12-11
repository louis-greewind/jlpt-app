import SwiftUI

struct StudyHubView: View {
    @Environment(ProgressStore.self) private var store

    var body: some View {
        NavigationStack {
            List {
                Section { LevelPicker().listRowBackground(Color.clear) }
                Section("Study \(store.level.rawValue)") {
                    ForEach(Topic.allCases) { sec in
                        NavigationLink {
                            ContentListView(level: store.level, section: sec)
                        } label: {
                            HStack {
                                Label(sec.rawValue, systemImage: sec.icon)
                                Spacer()
                                Text("\(QuizEngine.cards(level: store.level, section: sec).count)")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Study")
        }
    }
}

struct ContentListView: View {
    @Environment(ProgressStore.self) private var store
    let level: JLPTLevel
    let section: Topic
    @State private var search = ""

    var cards: [Card] {
        let all = QuizEngine.cards(level: level, section: section)
        guard !search.isEmpty else { return all }
        return all.filter { $0.front.contains(search) || $0.sub.contains(search)
                            || $0.back.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        List {
            Section {
                NavigationLink {
                    FlashcardSession(level: level, section: section)
                } label: {
                    Label("Flashcards (spaced repetition)", systemImage: "rectangle.on.rectangle.angled")
                        .foregroundStyle(.red)
                }
            }
            Section {
                ForEach(cards) { card in
                    HStack(alignment: .top, spacing: 12) {
                        Text(card.front).font(section == .grammar ? .headline : .title2.bold())
                            .frame(minWidth: 56, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            if section != .grammar { Text(card.sub).font(.subheadline).foregroundStyle(.secondary) }
                            Text(card.back).font(.body)
                            if section == .grammar { Text(card.sub).font(.subheadline).foregroundStyle(.secondary) }
                        }
                        Spacer()
                        MasteryDots(box: store.box(of: card))
                    }
                }
            }
        }
        .searchable(text: $search)
        .navigationTitle("\(level.rawValue) \(section.rawValue)")
        .navigationBarTitleDisplayMode(.inline)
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
