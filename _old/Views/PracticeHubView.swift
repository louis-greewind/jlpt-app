import SwiftUI

struct PracticeHubView: View {
    @Environment(ProgressStore.self) private var store

    var body: some View {
        NavigationStack {
            List {
                Section { LevelPicker().listRowBackground(Color.clear) }
                Section("Quick quiz") {
                    ForEach(Topic.allCases) { sec in
                        NavigationLink {
                            QuizView(level: store.level, section: sec, count: 10, timed: false)
                        } label: { Label(sec.rawValue, systemImage: sec.icon) }
                    }
                }
                Section("Mock exam") {
                    NavigationLink {
                        QuizView(level: store.level, section: nil, count: 20, timed: true)
                    } label: {
                        VStack(alignment: .leading) {
                            Label("\(store.level.rawValue) mock test", systemImage: "timer")
                            Text("Mixed sections · \(store.level.mockMinutes) min · no hints")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Practice")
        }
    }
}
