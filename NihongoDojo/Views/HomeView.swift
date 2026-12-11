import SwiftUI

struct HomeView: View {
    @Environment(ProgressStore.self) private var store

    private var dueCount: Int {
        Content.vocab.filter { store.isDue($0.id) }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Card {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("JLPT \(Content.level.title)").font(.title.bold())
                            Text("\(Content.level.blurb) · \(Content.vocab.count) words · \(Content.kanji.count) kanji · \(Content.lessons.count) grammar lessons")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                    dailyGoalCard
                    HStack(spacing: 12) {
                        StatTile(title: "Streak", value: "\(store.streak)", icon: "flame.fill", color: .orange)
                        StatTile(title: "XP", value: "\(store.xp)", icon: "star.fill", color: .yellow)
                        if let d = store.daysToExam {
                            StatTile(title: "Exam in", value: "\(max(d, 0))d", icon: "calendar", color: .blue)
                        } else {
                            StatTile(title: "Learned", value: "\(store.learnedCount)", icon: "brain.head.profile", color: .green)
                        }
                    }
                    NavigationLink {
                        VocabFlashcards(onlyDue: true)
                    } label: {
                        Label("Review due words (\(dueCount) due)", systemImage: "rectangle.on.rectangle.angled")
                            .frame(maxWidth: .infinity).padding()
                            .background(Color.red, in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(.white).font(.headline)
                    }
                    Card {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Study plan").font(.headline)
                            Text("1. Learn hiragana and katakana\n2. Work through vocabulary, kanji and grammar\n3. Practise listening, speaking, reading and writing daily\n4. Take the five mock exams in order and review every mistake")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("日本語 Dojo")
            .toolbar {
                LevelMenu()
                NavigationLink { SettingsView() } label: { Image(systemName: "gearshape") }
            }
        }
    }

    private var dailyGoalCard: some View {
        let progress = min(Double(store.reviewedToday) / Double(max(store.dailyGoal, 1)), 1)
        return Card {
            VStack(alignment: .leading, spacing: 8) {
                Text("Daily goal").font(.headline)
                ProgressView(value: progress).tint(.red)
                Text("\(store.reviewedToday) / \(store.dailyGoal) cards today")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
}
