import SwiftUI

struct HomeView: View {
    @Environment(ProgressStore.self) private var store

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    LevelPicker()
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
                        FlashcardSession(level: store.level, section: nil)
                    } label: {
                        Label("Review due cards", systemImage: "rectangle.on.rectangle.angled")
                            .frame(maxWidth: .infinity).padding()
                            .background(.red, in: RoundedRectangle(cornerRadius: 14))
                            .foregroundStyle(.white).font(.headline)
                    }
                }
                .padding()
            }
            .navigationTitle("日本語 Dojo")
        }
    }

    private var dailyGoalCard: some View {
        let progress = min(Double(store.reviewedToday) / Double(max(store.dailyGoal, 1)), 1)
        return VStack(alignment: .leading, spacing: 10) {
            Text("Daily goal").font(.headline)
            ProgressView(value: progress).tint(.red)
            Text("\(store.reviewedToday) / \(store.dailyGoal) cards today")
                .font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))
    }
}

struct LevelPicker: View {
    @Environment(ProgressStore.self) private var store
    var body: some View {
        @Bindable var store = store
        VStack(alignment: .leading, spacing: 8) {
            Text("JLPT level").font(.headline)
            Picker("Level", selection: $store.level) {
                ForEach(JLPTLevel.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            Text(store.level.blurb).font(.subheadline).foregroundStyle(.secondary)
        }
    }
}

struct StatTile: View {
    let title: String, value: String, icon: String, color: Color
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon).foregroundStyle(color).font(.title3)
            Text(value).font(.title2.bold())
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 12)
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))
    }
}
