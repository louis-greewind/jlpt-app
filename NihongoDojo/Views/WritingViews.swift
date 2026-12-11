import SwiftUI

/// A stroke drawn from a KanjiVG path, revealed from 0...1.
struct StrokeShape: Shape {
    let path: StrokePath
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let s = rect.width / StrokePath.viewBox
        var p = Path()
        guard let first = path.segments.first else { return p }
        p.move(to: CGPoint(x: first.p0.x * s, y: first.p0.y * s))
        for seg in path.segments {
            p.addCurve(to: CGPoint(x: seg.p1.x * s, y: seg.p1.y * s),
                       control1: CGPoint(x: seg.c1.x * s, y: seg.c1.y * s),
                       control2: CGPoint(x: seg.c2.x * s, y: seg.c2.y * s))
        }
        return p.trimmedPath(from: 0, to: progress)
    }
}

/// Plays the strokes one after another, in order.
struct StrokeAnimationView: View {
    let strokes: [StrokePath]
    @State private var shown: [CGFloat] = []
    @State private var playing = false

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                grid
                GeometryReader { geo in
                    ZStack {
                        ForEach(strokes.indices, id: \.self) { i in
                            StrokeShape(path: strokes[i], progress: i < shown.count ? shown[i] : 0)
                                .stroke(Color.primary, style: StrokeStyle(lineWidth: geo.size.width / 24, lineCap: .round, lineJoin: .round))
                        }
                    }
                }
            }
            .aspectRatio(1, contentMode: .fit)
            Button { play() } label: { Label(playing ? "Playing…" : "Play stroke order", systemImage: "play.fill") }
                .buttonStyle(.bordered).disabled(playing)
        }
        .onAppear { shown = Array(repeating: 1, count: strokes.count) }
    }

    private var grid: some View {
        ZStack {
            Rectangle().stroke(Color.secondary.opacity(0.4), lineWidth: 1)
            Path { p in
                p.move(to: CGPoint(x: 0, y: 0)); p.addLine(to: CGPoint(x: 1, y: 1))
            }.stroke(Color.clear)
            GeometryReader { g in
                Path { p in
                    p.move(to: CGPoint(x: g.size.width / 2, y: 0)); p.addLine(to: CGPoint(x: g.size.width / 2, y: g.size.height))
                    p.move(to: CGPoint(x: 0, y: g.size.height / 2)); p.addLine(to: CGPoint(x: g.size.width, y: g.size.height / 2))
                }.stroke(Color.secondary.opacity(0.25), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
        }
    }

    private func play() {
        playing = true
        shown = Array(repeating: 0, count: strokes.count)
        Task { @MainActor in
            for i in strokes.indices {
                withAnimation(.linear(duration: 0.7)) { shown[i] = 1 }
                try? await Task.sleep(nanoseconds: 850_000_000)
            }
            playing = false
        }
    }
}

/// Free-hand writing pad that checks stroke starts, ends and order against the reference.
struct WritingPad: View {
    let strokes: [StrokePath]
    @State private var drawn: [[CGPoint]] = []
    @State private var current: [CGPoint] = []
    @State private var result: StrokeChecker.Result?
    @State private var showGuide = true

    var body: some View {
        VStack(spacing: 10) {
            GeometryReader { geo in
                let side = geo.size.width
                ZStack {
                    Rectangle().fill(Color.secondary.opacity(0.08))
                    Rectangle().stroke(Color.secondary.opacity(0.4), lineWidth: 1)
                    if showGuide {
                        ForEach(strokes.indices, id: \.self) { i in
                            StrokeShape(path: strokes[i], progress: 1)
                                .stroke(Color.secondary.opacity(0.22), style: StrokeStyle(lineWidth: side / 24, lineCap: .round, lineJoin: .round))
                        }
                    }
                    Canvas { ctx, size in
                        let k = size.width / StrokePath.viewBox
                        for stroke in drawn + [current] where stroke.count > 1 {
                            var p = Path()
                            p.move(to: CGPoint(x: stroke[0].x * k, y: stroke[0].y * k))
                            for pt in stroke.dropFirst() { p.addLine(to: CGPoint(x: pt.x * k, y: pt.y * k)) }
                            ctx.stroke(p, with: .color(.red), style: StrokeStyle(lineWidth: size.width / 26, lineCap: .round, lineJoin: .round))
                        }
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { v in
                            let k = StrokePath.viewBox / side
                            current.append(CGPoint(x: v.location.x * k, y: v.location.y * k))
                        }
                        .onEnded { _ in
                            if current.count > 1 { drawn.append(current) }
                            current = []
                            result = nil
                        }
                )
            }
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: 320)

            HStack {
                Button("Clear") { drawn = []; current = []; result = nil }.buttonStyle(.bordered)
                Button("Undo") { if !drawn.isEmpty { drawn.removeLast() }; result = nil }.buttonStyle(.bordered)
                Toggle("Guide", isOn: $showGuide).toggleStyle(.button)
                Button("Check") { result = StrokeChecker.check(drawn: drawn, reference: strokes) }.buttonStyle(.borderedProminent)
            }
            if let r = result {
                VStack(spacing: 4) {
                    Text("Score: \(r.score)%").font(.headline).foregroundStyle(r.score >= 70 ? .green : .orange)
                    Text(r.perStroke.enumerated().map { "\($0.offset + 1)\($0.element ? "✓" : "✗")" }.joined(separator: "  "))
                        .font(.subheadline).foregroundStyle(.secondary)
                    if drawn.count != strokes.count {
                        Text("This character has \(strokes.count) strokes; you drew \(drawn.count).").font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}
