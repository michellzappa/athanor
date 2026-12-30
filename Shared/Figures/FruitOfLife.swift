import CoreGraphics
import Foundation

/// The Seed of Life grown outwards until the Fruit appears in it. Seven circles
/// come first, then the lattice they imply, and at the end the thirteen circles
/// of that lattice which touch without crossing are gone over in bright ink.
enum FruitOfLife {
    static let kind = FigureKind(
        id: "fruit-of-life",
        title: "Fruit of Life",
        collection: .core
    ) { rng in
        let b = DrawingBuilder()
        // The outermost centres stand at 2√3 r, and the boundary encloses their circles.
        let r = 0.97 / (2 * root3 + 1)
        let reach = 2 * root3 * r
        let spin = rng.chance(0.5) ? CGFloat.pi / 6 : 0
        let lattice = Geo.hexLattice(rings: 4, spacing: r)
            .filter { $0.point.length < reach + r * 0.01 }
            .map { (point: $0.point.rotated(by: spin), ring: $0.ring) }

        b.circle(centre: .zero, radius: reach + r, .construction)
        b.advance()

        // The seed: one circle, then six more, each opened from the one before.
        b.circle(centre: .zero, radius: r, .primary, tone: 0.62)
        b.advance()
        for (i, item) in lattice.filter({ $0.ring == 1 }).enumerated() {
            b.circle(centre: item.point, radius: r, .primary, tone: 0.56, clockwise: i % 2 == 1)
            b.advance()
        }

        // Growth, fainter the further it gets from the seed.
        for ring in 2...4 {
            let circles = lattice.filter { $0.ring == ring }
            for hand in 0..<3 {
                for (i, item) in circles.enumerated() where i % 3 == hand {
                    b.circle(centre: item.point, radius: r, .primary, weight: 0.8,
                             tone: lerp(0.26, 0.06, CGFloat(ring - 2) / 2), clockwise: hand == 1)
                }
                b.advance()
            }
        }

        // The fruit: thirteen circles that touch and never cross.
        b.circle(centre: .zero, radius: r, .accent)
        b.advance()
        for (distance, turn) in [(2 * r, CGFloat(0)), (reach, CGFloat.pi / 6)] {
            for k in 0..<3 {
                for side in 0..<2 {
                    let a = spin + turn + tau * CGFloat(k + side * 3) / 6
                    b.circle(centre: CGPoint(angle: a, radius: distance), radius: r, .accent)
                }
                b.advance()
            }
        }

        b.circle(centre: .zero, radius: reach + r, .accent, weight: 0.7)
        if rng.chance(0.5) {
            b.circle(centre: .zero, radius: (reach + r) * 1.03, .accent, weight: 0.5)
        }
        return b.build(pacing: 1.2, rotationRate: rng.value(-0.012, 0.012))
    }
}
