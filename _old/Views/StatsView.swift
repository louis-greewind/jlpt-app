import SwiftUI
import Charts

struct StatsView: View {
    @Environment(ProgressStore.self) private var store

    var body: some View {
        NavigationStack {
            List {
                Section("Overview") {
                    row("Cards seen", "\(store.seenCount)")
                    row("Cards learned", "\(store.learnedCount)")
                    row("Average quiz score", "\(store.averageScore)%")
                    row("Tests taken", "\(store.results.count)")
                    row("Current streak", "\(store.streak) days")
                }
                Section("Recent scores") {
                    if store.results.isEmpty {
                        Text("Take a quiz to see your progress here.").foregroundStyle(.secondary)
                    } else {
                        Chart(Array(store.results.suffix(15).enumerated()), id: \.element.id) { i, r in
                            LineMark(x: .value("Attempt", i + 1), y: .value("Score", r.percent))
                            PointMark(x: .value("Attempt", i + 1), y: .value("Score", r.percent))
                        }
                        .chartYScale(domain: 0...100)
                        .foregroundStyle(.red)
                        .frame(height: 180)
                        ForEach(store.results.reversed().prefix(10)) { r in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text("\(r.level.rawValue) · \(r.section)")
                                    Text(r.date, style: .date).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(r.percent)%").bold()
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
