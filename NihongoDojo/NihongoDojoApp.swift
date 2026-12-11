import SwiftUI

@main
struct NihongoDojoApp: App {
    @State private var store = ProgressStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .tint(.red)
        }
    }
}

struct RootView: View {
    @AppStorage("nihongodojo.level") private var levelRaw = JLPTLevel.n5.rawValue

    var body: some View {
        let _ = (Content.level = JLPTLevel(rawValue: levelRaw) ?? .n5)
        tabs.id(levelRaw)
    }

    private var tabs: some View {
        TabView {
            HomeView().tabItem { Label("Home", systemImage: "house.fill") }
            LearnHubView().tabItem { Label("Learn", systemImage: "book.fill") }
            PracticeHubView().tabItem { Label("Practice", systemImage: "headphones") }
            ExamListView().tabItem { Label("Mock Exam", systemImage: "doc.text.fill") }
            ProgressTabView().tabItem { Label("Progress", systemImage: "chart.bar.fill") }
        }
    }
}
