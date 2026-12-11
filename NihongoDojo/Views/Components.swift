import SwiftUI

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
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
        .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
    }
}

struct SpeakButton: View {
    let text: String
    var who = "N"
    var rate: Float = 0.45
    var body: some View {
        Button { Speaker.shared.speak(text, who: who, rate: rate) } label: {
            Image(systemName: "speaker.wave.2.fill")
        }
        .buttonStyle(.bordered)
        .accessibilityLabel("Listen")
    }
}

struct NavRow: View {
    let title: String, subtitle: String, icon: String
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title2).frame(width: 36).foregroundStyle(.red)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
}

/// Lays out choice buttons that show right / wrong feedback.
struct ChoiceList: View {
    let choices: [String]
    let answer: Int
    let selected: Int?
    let reveal: Bool
    let onPick: (Int) -> Void

    var body: some View {
        VStack(spacing: 10) {
            ForEach(choices.indices, id: \.self) { i in
                Button { onPick(i) } label: {
                    HStack {
                        Text(choices[i]).multilineTextAlignment(.leading)
                        Spacer()
                        if reveal {
                            if i == answer { Image(systemName: "checkmark.circle.fill") }
                            else if i == selected { Image(systemName: "xmark.circle.fill") }
                        } else if i == selected {
                            Image(systemName: "circle.inset.filled")
                        }
                    }
                    .padding().frame(maxWidth: .infinity)
                    .background(color(i), in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .disabled(reveal)
            }
        }
    }

    private func color(_ i: Int) -> Color {
        if reveal {
            if i == answer { return .green.opacity(0.3) }
            if i == selected { return .red.opacity(0.3) }
        } else if i == selected {
            return .red.opacity(0.18)
        }
        return Color.secondary.opacity(0.12)
    }
}

// MARK: - Level switcher

extension JLPTLevel {
    /// Levels with bundled vocabulary data.
    static var allCreated: [JLPTLevel] { allCases }
}

struct LevelMenu: View {
    @AppStorage("nihongodojo.level") private var levelRaw = JLPTLevel.n5.rawValue
    var body: some View {
        Menu {
            Picker("Level", selection: $levelRaw) {
                ForEach(JLPTLevel.allCreated) { Text("\($0.title) · \($0.blurb)").tag($0.rawValue) }
            }
        } label: {
            Text((JLPTLevel(rawValue: levelRaw) ?? .n5).title).font(.subheadline.bold())
        }
    }
}
