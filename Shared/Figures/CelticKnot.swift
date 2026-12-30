import CoreGraphics
import Foundation

/// Interlace made only of compass arcs. Each strand is a ribbon with two edges,
/// and it goes over, under, over, under all the way round, which any closed
/// tangle on a flat page allows. Either a pointed knot in one unbroken strand,
/// sometimes with a ring woven through it, or a garland of linked rings.
enum CelticKnot {
    /// One arc of a strand. A pointed arc ends in a tip it shares with its
    /// neighbour, `gap` being the distance between the two compass points.
    private struct Arc {
        let centre: CGPoint
        let radius: CGFloat
        /// Direction from the centre to the middle of the arc.
        let facing: CGFloat
        /// Nil for a whole circle.
        let gap: CGFloat?
        let strand: Int

        /// Half the sweep of the arc at `r` from the same compass point.
        func reach(at r: CGFloat, half: CGFloat) -> CGFloat {
            guard let gap else { return .pi }
            // From the arc's middle round to its neighbour's centre, then on to the tip.
            return .pi / 2 - half + acos(min(1, gap / 2 / r))
        }
    }

    private struct Crossing {
        let first: Int
        let second: Int
        let point: CGPoint
        /// Where along each strand it falls, used only for ordering.
        let firstAt: CGFloat
        let secondAt: CGFloat
        var firstOver = false
    }

    static let kind = FigureKind(
        id: "celtic-knot",
        title: "Celtic Knot",
        collection: .core
    ) { rng in
        rng.chance(0.65) ? pointed(&rng) : garland(&rng)
    }

    private static func pointed(_ rng: inout SeededRandom) -> Drawing {
        let n = rng.int(3...5)
        let ringed = rng.chance(0.65)
        let half = CGFloat.pi / CGFloat(n)
        // How far each compass point stands from the centre, for an arc of radius 1.
        let stand: CGFloat = n == 3 ? 1 / root3 : (n == 4 ? CGFloat(0.5).squareRoot() : 0.80)
        let tip = stand * cos(half) + (1 - pow(stand * sin(half), 2)).squareRoot()
        let r = 0.86 / tip
        let width = r * [3: 0.052, 4: 0.054, 5: 0.050][n, default: 0.05]
        // Turned so that one tip points straight up.
        let first = CGFloat.pi / 2 + half
        var arcs = (0..<n).map { k -> Arc in
            let a = first + tau * CGFloat(k) / CGFloat(n)
            return Arc(centre: CGPoint(angle: a, radius: stand * r), radius: r, facing: a + .pi,
                       gap: 2 * stand * r * sin(half), strand: 0)
        }
        if ringed {
            let ring = r * [3: 0.88, 4: 1.04, 5: 1.16][n, default: 1]
            arcs.append(Arc(centre: .zero, radius: ring, facing: .pi / 2, gap: nil, strand: 1))
        }
        return weave(arcs, half: half, width: width, &rng)
    }

    private static func garland(_ rng: inout SeededRandom) -> Drawing {
        let (n, step) = rng.pick([(5, 1), (6, 1), (7, 1), (8, 1), (12, 2)])
        let half = CGFloat.pi / CGFloat(n)
        let stand = 0.8 / sin(half * CGFloat(step))
        let r = 0.88 / (stand + 1)
        let arcs = (0..<n).map { k -> Arc in
            let a = CGFloat.pi / 2 + tau * CGFloat(k) / CGFloat(n)
            return Arc(centre: CGPoint(angle: a, radius: stand * r), radius: r, facing: a,
                       gap: nil, strand: k)
        }
        return weave(arcs, half: half, width: r * (step == 1 ? 0.06 : 0.048), &rng)
    }

    private static func weave(_ arcs: [Arc], half: CGFloat, width w: CGFloat,
                              _ rng: inout SeededRandom) -> Drawing {
        let b = DrawingBuilder()
        let crossings = alternate(findCrossings(arcs, half: half), arcs: arcs)

        // The compass goes round every centre once before any ribbon is inked.
        b.circle(centre: .zero, radius: 0.97, .construction)
        b.advance()
        for arc in arcs { b.dot(arc.centre, radius: 0.010, .construction) }
        b.advance()
        for arc in arcs {
            let start = DrawingBuilder.startAngle(for: arc.centre)
            let points = DrawingBuilder.arcPoints(centre: arc.centre, radius: arc.radius,
                                                  from: start, to: start + tau)
            for run in Geo.clip(points, toRadius: 0.97) {
                b.add(run, .construction, pivot: arc.centre)
            }
            b.advance()
        }

        for (index, arc) in arcs.enumerated() {
            let ring = arc.gap == nil && arcs[0].gap != nil
            // Both edges of the ribbon advance together, lifting where it dives.
            let edges = [arc.radius + w, arc.radius - w].map { r -> [[CGPoint]] in
                let reach = arc.reach(at: r, half: half)
                let samples = max(48, Int(reach / .pi * 1440))
                let points = (0...samples).map {
                    CGPoint(angle: arc.facing - reach + 2 * reach * CGFloat($0) / CGFloat(samples),
                            radius: r, around: arc.centre)
                }
                return visible(points, of: index, arcs: arcs, crossings: crossings, width: w)
            }
            for i in 0..<max(edges[0].count, edges[1].count) {
                for runs in edges where i < runs.count {
                    b.add(runs[i], ring ? .primary : .accent, weight: 0.9,
                          tone: ring ? 0.55 : 0.86, pivot: arc.centre)
                }
                b.advance()
            }
        }

        b.circle(centre: .zero, radius: 0.97, .accent, weight: 0.8)
        if rng.chance(0.5) {
            b.circle(centre: .zero, radius: 1.0, .accent, weight: 0.6)
        }
        return b.build(pacing: 1.1, rotationRate: rng.value(-0.008, 0.008))
    }

    private static func findCrossings(_ arcs: [Arc], half: CGFloat) -> [Crossing] {
        /// Where on the arc a point falls, 0 to 1, or nil when it is off the end.
        func along(_ arc: Arc, _ p: CGPoint) -> CGFloat? {
            let reach = arc.reach(at: arc.radius, half: half)
            var d = (p - arc.centre).angle - arc.facing
            while d > .pi { d -= tau }
            while d < -.pi { d += tau }
            guard arc.gap == nil || abs(d) < reach - 0.02 else { return nil }
            return (d + reach) / (2 * reach)
        }
        var out: [Crossing] = []
        for i in arcs.indices {
            for j in arcs.indices where j > i {
                for p in Geo.circleIntersections(arcs[i].centre, arcs[i].radius,
                                                 arcs[j].centre, arcs[j].radius) {
                    guard let s = along(arcs[i], p), let t = along(arcs[j], p) else { continue }
                    // A pointed strand runs from each arc into the one before it.
                    out.append(Crossing(first: i, second: j, point: p,
                                        firstAt: s - CGFloat(i), secondAt: t - CGFloat(j)))
                }
            }
        }
        return out
    }

    /// Walks each strand and hands out over and under in turn, taking its start
    /// from any crossing an earlier strand has already settled.
    private static func alternate(_ found: [Crossing], arcs: [Arc]) -> [Crossing] {
        var out = found
        var settled = Set<Int>()
        for strand in 0...(arcs.map(\.strand).max() ?? 0) {
            var visits: [(crossing: Int, isFirst: Bool, at: CGFloat)] = []
            for (i, c) in found.enumerated() {
                if arcs[c.first].strand == strand { visits.append((i, true, c.firstAt)) }
                if arcs[c.second].strand == strand { visits.append((i, false, c.secondAt)) }
            }
            visits.sort { $0.at < $1.at }
            var flip = false
            if let k = visits.firstIndex(where: { settled.contains($0.crossing) }) {
                let over = out[visits[k].crossing].firstOver == visits[k].isFirst
                flip = over != (k % 2 == 0)
            }
            for (k, visit) in visits.enumerated() where !settled.contains(visit.crossing) {
                let over = (k % 2 == 0) != flip
                out[visit.crossing].firstOver = over == visit.isFirst
                settled.insert(visit.crossing)
            }
        }
        return out
    }

    /// The parts of one ribbon edge that are not hidden under another strand.
    private static func visible(_ points: [CGPoint], of index: Int, arcs: [Arc],
                                crossings: [Crossing], width w: CGFloat) -> [[CGPoint]] {
        let clear = w * 1.5
        let dives = crossings.compactMap { c -> (over: Arc, point: CGPoint, near: CGFloat)? in
            guard (c.first == index && !c.firstOver) || (c.second == index && c.firstOver)
            else { return nil }
            let over = arcs[c.first == index ? c.second : c.first]
            let a = c.point - arcs[index].centre, o = c.point - over.centre
            let slant = abs(a.x * o.y - a.y * o.x) / (a.length * o.length)
            return (over, c.point, 1.3 * (clear + w) / max(slant, 0.2))
        }
        var runs: [[CGPoint]] = []
        var current: [CGPoint] = []
        for p in points {
            let hidden = dives.contains {
                p.distance(to: $0.point) < $0.near
                    && abs(p.distance(to: $0.over.centre) - $0.over.radius) < clear
            }
            if !hidden {
                current.append(p)
            } else if !current.isEmpty {
                runs.append(current)
                current = []
            }
        }
        if !current.isEmpty { runs.append(current) }
        return runs.filter { $0.count > 1 }
    }
}
