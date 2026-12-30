import CoreGraphics
import Foundation

/// Gothic tracery. Every piece is tangent to its neighbours: foiled roundels
/// packed against the rim, round-headed lights packed against the roundels, and
/// a foiled hub where the mullions meet.
enum RoseWindow {
    static let kind = FigureKind(
        id: "rose-window",
        title: "Rose Window",
        collection: .core
    ) { rng in
        let b = DrawingBuilder()
        let n = rng.pick([8, 10, 12, 16])
        let doubled = n == 8 && rng.chance(0.6)
        let foils = rng.pick([3, 4, 5, 6])
        let hubFoils = rng.pick([6, 8])
        let rim: CGFloat = 0.90
        let top = CGFloat.pi / 2

        // Roundels: n equal circles, tangent to each other and to the rim.
        let half = CGFloat.pi / CGFloat(n)
        let seat = rim / (1 + sin(half))
        let roundel = seat * sin(half)
        let inner = seat - roundel

        // Lights: one or two to a roundel, their heads tangent the same way.
        let lights = doubled ? n * 2 : n
        let halfLight = CGFloat.pi / CGFloat(lights)
        let headSeat = inner * 0.97 / (1 + sin(halfLight))
        let hub = headSeat * (lights > 12 ? 0.40 : 0.44)

        func roundelAngle(_ i: Int) -> CGFloat { top + tau * CGFloat(i) / CGFloat(n) }

        // Setting out.
        b.circle(centre: .zero, radius: rim, .construction)
        b.advance()
        for i in 0..<n {
            b.line(.zero, CGPoint(angle: roundelAngle(i), radius: rim), .construction, weight: 0.7)
        }
        b.advance()
        b.circle(centre: .zero, radius: seat, .construction)
        b.circle(centre: .zero, radius: headSeat, .construction)
        b.advance()

        // Opposite roundels go in together.
        for i in 0..<(n / 2) {
            for j in [i, i + n / 2] {
                b.circle(centre: CGPoint(angle: roundelAngle(j), radius: seat), radius: roundel,
                         .primary, tone: 0.62, clockwise: i % 2 == 1)
            }
            b.advance()
        }

        // An eyelet in each gap at the rim, tangent to it and to both roundels.
        let k = roundel + rim
        let eyeSeat = (k * k - seat * seat) / (2 * (k - seat * cos(half)))
        for i in 0..<n {
            b.circle(centre: CGPoint(angle: roundelAngle(i) + half, radius: eyeSeat),
                     radius: (rim - eyeSeat) * 0.86, .primary, weight: 0.8, tone: 0.45)
        }
        b.advance()

        for i in 0..<(n / 2) {
            for j in [i, i + n / 2] {
                let a = roundelAngle(j)
                foil(b, centre: CGPoint(angle: a, radius: seat), radius: roundel * 0.86,
                     lobes: foils, facing: a, .accent, weight: 0.8, tone: 0.86)
            }
            b.advance()
        }

        b.circle(centre: .zero, radius: inner, .primary, tone: 0.5)
        b.advance()

        // Mullions, then the round heads that spring from them.
        let offset = doubled ? halfLight : 0
        for i in 0..<lights {
            let a = top + offset + tau * CGFloat(i) / CGFloat(lights) + halfLight
            b.line(CGPoint(angle: a, radius: hub),
                   CGPoint(angle: a, radius: headSeat * cos(halfLight)), .primary, tone: 0.66)
        }
        b.advance()
        for hand in 0..<2 {
            for i in 0..<lights where i % 2 == hand {
                let a = top + offset + tau * CGFloat(i) / CGFloat(lights)
                let sweep = CGFloat.pi / 2 + halfLight
                b.arc(centre: CGPoint(angle: a, radius: headSeat),
                      radius: headSeat * sin(halfLight), from: a - sweep, to: a + sweep,
                      .primary, tone: 0.72)
            }
            b.advance()
        }

        b.circle(centre: .zero, radius: hub, .accent)
        b.advance()
        foil(b, centre: .zero, radius: hub * 0.88, lobes: hubFoils, facing: top,
             .accent, weight: 0.9, tone: 0.9)
        b.advance()
        b.circle(centre: .zero, radius: hub * 0.24, .accent, weight: 0.8)
        b.advance()

        b.circle(centre: .zero, radius: rim, .accent)
        b.advance()
        b.circle(centre: .zero, radius: rim * 1.075, .accent, weight: 0.8)
        if rng.chance(0.6) {
            b.advance()
            for i in 0..<(n * 4) {
                b.dot(CGPoint(angle: top + half / 4 + tau * CGFloat(i) / CGFloat(n * 4), radius: rim * 1.0375),
                      radius: 0.007)
            }
        }
        return b.build(pacing: 1.2, rotationRate: rng.value(-0.008, 0.008))
    }

    /// A ring of equal lobes inside a circle, each meeting the next in a cusp
    /// where the two are tangent.
    private static func foil(_ b: DrawingBuilder, centre: CGPoint, radius: CGFloat, lobes: Int,
                             facing: CGFloat, _ role: StrokeRole, weight: CGFloat, tone: CGFloat) {
        let half = CGFloat.pi / CGFloat(lobes)
        let seat = radius / (1 + sin(half))
        for i in 0..<lobes {
            let a = facing + tau * CGFloat(i) / CGFloat(lobes)
            let sweep = CGFloat.pi / 2 + half
            b.arc(centre: CGPoint(angle: a, radius: seat, around: centre), radius: seat * sin(half),
                  from: a - sweep, to: a + sweep, role, weight: weight, tone: tone)
        }
    }
}
