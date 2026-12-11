import SwiftUI

struct FlashcardSession: View {
    @Environment(ProgressStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let level: JLPTLevel
    let section: Topic?

    @State private var queue: [Card] = []
    @State private var flipped = false
    @State private var started = false
    @State private var total = 0

    var body: some View {
        VStack(spacing: 20) {
            if !started {
                ProgressView()
            } else if let card = queue.first {
                ProgressView(value: Double(total - queue.count), total: Double(max(total, 1)))
                    .tint(.red).padding(.horizontal)
                cardView(card)
                if flipped {
                    HStack(spacing: 16) {
                        answerButton("Again", "xmark", .orange, knew: false, card)
                        answerButton("Got it", "checkmark", .green, knew: true, card)
                    }.padding(.horizontal)
                } else {
                    Text("Tap the card to reveal").foregroundStyle(.secondary)
                }
            } else {
                ContentUnavailableView {
                    Label(total == 0 ? "Nothing due" : "Session complete", systemImage: "checkmark.circle.fill")
                } description: {
                    Text(total == 0 ? "No cards are due right now. Come back later!" : "You reviewed \(total) cards.")
                } actions: {
                    Button("Done") { dismiss() }.buttonStyle(.borderedProminent)
                }
            }
        }
        .padding(.vertical)
        .navigationTitle("\(level.rawValue) \(section?.rawValue ?? "Review")")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard !started else { return }
            let sections = section.map { [$0] } ?? Topic.allCases
            let all = sections.flatMap { QuizEngine.cards(level: level, section: $0) }
            queue = all.filter { store.isDue($0) }.shuffled().prefix(30).map { $0 }
            total = queue.count
            started = true
        }
    }

    private func cardView(_ card: Card) -> some View {
        VStack(spacing: 12) {
            Text(card.front).font(.system(size: card.section == .grammar ? 34 : 64, weight: .bold))
                .minimumScaleFactor(0.5).multilineTextAlignment(.center)
            if flipped {
                Divider()
                Text(card.sub).font(.title3).foregroundStyle(.secondary).multilineTextAlignment(.center)
                Text(card.back).font(.title2).multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 320).padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal)
        .contentShape(Rectangle())
        .onTapGesture { withAnimation(.spring) { flipped = true } }
    }

    private func answerButton(_ title: String, _ icon: String, _ color: Color, knew: Bool, _ card: Card) -> some View {
        Button {
            store.review(card, knewIt: knew)
            flipped = false
            var q = queue
            let c = q.removeFirst()
            if !knew { q.append(c) }   // repeat missed cards this session
            queue = q
        } label: {
            Label(title, systemImage: icon).frame(maxWidth: .infinity).padding()
                .background(color, in: RoundedRectangle(cornerRadius: 14))
                .foregroundStyle(.white).font(.headline)
        }
    }
}
