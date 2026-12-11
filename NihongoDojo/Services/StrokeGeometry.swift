import Foundation
import CoreGraphics

/// Parses the subset of SVG path syntax used by KanjiVG (M, C, S and their lowercase forms)
/// into cubic Bézier segments in a 109 x 109 coordinate space.
struct StrokePath {
    struct Cubic { var p0: CGPoint, c1: CGPoint, c2: CGPoint, p1: CGPoint }

    static let viewBox: CGFloat = 109
    let segments: [Cubic]

    init(svg: String) {
        var tokens: [String] = []
        var current = ""
        for ch in svg {
            if ch.isLetter {
                if !current.isEmpty { tokens.append(current); current = "" }
                tokens.append(String(ch))
            } else if ch == "," || ch == " " {
                if !current.isEmpty { tokens.append(current); current = "" }
            } else if ch == "-" {
                if !current.isEmpty { tokens.append(current); current = "" }
                current = "-"
            } else {
                current.append(ch)
            }
        }
        if !current.isEmpty { tokens.append(current) }

        var segs: [Cubic] = []
        var i = 0
        var cmd = "M"
        var cur = CGPoint.zero
        var lastC2: CGPoint?
        func num() -> CGFloat {
            defer { i += 1 }
            return i < tokens.count ? CGFloat(Double(tokens[i]) ?? 0) : 0
        }
        while i < tokens.count {
            if let f = tokens[i].first, f.isLetter { cmd = tokens[i]; i += 1 }
            switch cmd {
            case "M", "m":
                let x = num(), y = num()
                cur = cmd == "M" ? CGPoint(x: x, y: y) : CGPoint(x: cur.x + x, y: cur.y + y)
                lastC2 = nil
                cmd = cmd == "M" ? "L" : "l"
            case "L", "l":
                let x = num(), y = num()
                let p = cmd == "L" ? CGPoint(x: x, y: y) : CGPoint(x: cur.x + x, y: cur.y + y)
                segs.append(Cubic(p0: cur, c1: cur, c2: p, p1: p)); cur = p; lastC2 = nil
            case "C", "c":
                let rel = cmd == "c"
                var pts: [CGPoint] = []
                for _ in 0..<3 {
                    let x = num(), y = num()
                    pts.append(rel ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y))
                }
                segs.append(Cubic(p0: cur, c1: pts[0], c2: pts[1], p1: pts[2]))
                cur = pts[2]; lastC2 = pts[1]
            case "S", "s":
                let rel = cmd == "s"
                var pts: [CGPoint] = []
                for _ in 0..<2 {
                    let x = num(), y = num()
                    pts.append(rel ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y))
                }
                let c1 = lastC2.map { CGPoint(x: 2 * cur.x - $0.x, y: 2 * cur.y - $0.y) } ?? cur
                segs.append(Cubic(p0: cur, c1: c1, c2: pts[0], p1: pts[1]))
                cur = pts[1]; lastC2 = pts[0]
            default:
                i += 1
            }
        }
        segments = segs
    }

    /// Evenly sampled points along the stroke, in the 109 x 109 space.
    func sample(count: Int = 24) -> [CGPoint] {
        guard !segments.isEmpty else { return [] }
        let per = max(count / segments.count, 4)
        var out: [CGPoint] = []
        for s in segments {
            for k in 0..<per {
                let t = CGFloat(k) / CGFloat(per)
                out.append(Self.point(s, t))
            }
        }
        out.append(segments.last!.p1)
        return out
    }

    static func point(_ s: Cubic, _ t: CGFloat) -> CGPoint {
        let u = 1 - t
        let a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t
        return CGPoint(x: a * s.p0.x + b * s.c1.x + c * s.c2.x + d * s.p1.x,
                       y: a * s.p0.y + b * s.c1.y + c * s.c2.y + d * s.p1.y)
    }
}

/// Compares what the learner drew with the reference strokes.
enum StrokeChecker {
    struct Result { let perStroke: [Bool]; var score: Int { perStroke.isEmpty ? 0 : Int((Double(perStroke.filter { $0 }.count) / Double(perStroke.count) * 100).rounded()) } }

    /// `drawn` strokes are in the same 109 x 109 space. A stroke counts as correct if its start and end
    /// are near the reference and it goes in the right direction.
    static func check(drawn: [[CGPoint]], reference: [StrokePath], tolerance: CGFloat = 22) -> Result {
        var results: [Bool] = []
        for (i, ref) in reference.enumerated() {
            guard i < drawn.count, drawn[i].count >= 2, let rs = ref.sample().first, let re = ref.sample().last else {
                results.append(false); continue
            }
            let ds = drawn[i].first!, de = drawn[i].last!
            let startOK = dist(ds, rs) <= tolerance
            let endOK = dist(de, re) <= tolerance
            results.append(startOK && endOK)
        }
        return Result(perStroke: results)
    }

    static func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        let dx = a.x - b.x, dy = a.y - b.y
        return (dx * dx + dy * dy).squareRoot()
    }
}
