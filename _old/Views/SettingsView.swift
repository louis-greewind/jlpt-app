import SwiftUI

struct SettingsView: View {
    @Environment(ProgressStore.self) private var store
    @State private var confirmReset = false

    var body: some View {
        @Bindable var store = store
        NavigationStack {
            Form {
                Section("Study") {
                    Stepper("Daily goal: \(store.dailyGoal) cards", value: $store.dailyGoal, in: 5...100, step: 5)
                    Picker("Level", selection: $store.level) {
                        ForEach(JLPTLevel.allCases) { Text("\($0.rawValue) – \($0.blurb)").tag($0) }
                    }
                }
                Section("Exam date") {
                    Toggle("Set JLPT exam date", isOn: Binding(
                        get: { store.examDate != nil },
                        set: { store.examDate = $0 ? Calendar.current.date(byAdding: .month, value: 3, to: Date()) : nil }))
                    if store.examDate != nil {
                        DatePicker("Date", selection: Binding(get: { store.examDate ?? Date() },
                                                              set: { store.examDate = $0 }),
                                   in: Date()..., displayedComponents: .date)
                    }
                }
                Section {
                    Button("Reset all progress", role: .destructive) { confirmReset = true }
                }
                Section { Text("Nihongo Dojo v1.0 — an independent JLPT study app.").font(.footnote).foregroundStyle(.secondary) }
            }
            .navigationTitle("Settings")
            .confirmationDialog("Erase all progress?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Erase", role: .destructive) { store.resetAll() }
            }
        }
    }
}
