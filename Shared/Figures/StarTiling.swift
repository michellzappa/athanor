import CoreGraphics
import Foundation

/// Islamic star pattern by polygons in contact: lay down a tiling, and from the
/// midpoint of every edge send out two lines at one fixed angle. Where they meet
/// inside each tile they make its star, and because the angle is shared, every
/// line runs straight on into the next tile. The angle is chosen so that in the
/// largest tiles the lines cross right through and land on another midpoint.
enum StarTiling {
    private struct Tile {
        let centre: CGPoint
        let sides: Int
        let apothem: CGFloat
        /// Direction from the centre to the middle of one edge.
        let facing: CGFloat
    }

    static let kind = FigureKind(
        id: "star-tiling",
        title: "Star Tiling",
        collection: .tilings
    ) { rng in
        let b = DrawingBuilder()
        let R: CGFloat = 0.95
        let family = rng.int(0...2)
        // Lines in a large tile join each midpoint to the one `step` further on.
        let sides = family == 0 ? 8 : 12
        let step = family == 0 ? 3 : rng.int(4...5)
        let contact = CGFloat(step) * .pi / CGFloat(sides)
        let spacing = R / rng.pick([1.0, 1.25, 1.5])
        let tiles = patch(family: family, spacing: spacing, reach: R)

        b.circle(centre: .zero, radius: R, .construction)
        b.advance()

        // Tiles arrive in rings about the centre, equal distances together.
        var rings: [Int: [Tile]] = [:]
        for tile in tiles { rings[Int((tile.centre.length * 1000).rounded()), default: []].append(tile) }
        let ordered = rings.keys.sorted().map { rings[$0] ?? [] }

        // The compass sets out the circle each tile is drawn about.
        for ring in ordered {
            for tile in ring {
                let points = DrawingBuilder.arcPoints(centre: tile.centre, radius: tile.apothem,
                                                      from: tile.facing, to: tile.facing + tau)
                for run in Geo.clip(points, toRadius: R) {
                    b.add(run, .construction, weight: 0.8, pivot: tile.centre)
                }
            }
            b.advance()
        }
        for ring in ordered {
            for tile in ring {
                let corner = tile.apothem / cos(.pi / CGFloat(tile.sides))
                let outline = (0...tile.sides).map {
                    CGPoint(angle: tile.facing + tau * (CGFloat($0) + 0.5) / CGFloat(tile.sides),
                            radius: corner, around: tile.centre)
                }
                for run in Geo.clipEdges(outline, toRadius: R) {
                    b.add(run, .construction, weight: 0.8)
                }
            }
            b.advance()
        }

        for ring in ordered {
            for tile in ring {
                let whole = tile.sides == sides
                for path in whole ? throughStar(tile, step: step) : [star(tile, contact: contact)] {
                    for run in Geo.clipEdges(path, toRadius: R) {
                        b.add(run, whole ? .accent : .primary, weight: whole ? 0.8 : 1,
                              tone: whole ? 0.84 : 0.52)
                    }
                }
            }
            b.advance()
        }

        b.circle(centre: .zero, radius: R, .accent)
        if rng.chance(0.6) {
            b.circle(centre: .zero, radius: R * 1.035, .accent, weight: 0.7)
        }
        return b.build(pacing: 1.25, rotationRate: rng.value(-0.006, 0.006))
    }

    private static func midpoint(_ tile: Tile, _ i: Int) -> CGPoint {
        CGPoint(angle: tile.facing + tau * CGFloat(i) / CGFloat(tile.sides),
                radius: tile.apothem, around: tile.centre)
    }

    /// The star polygon through every midpoint, as one path or as several when
    /// the step divides the tile evenly.
    private static func throughStar(_ tile: Tile, step: Int) -> [[CGPoint]] {
        let loops = Geo.gcd(tile.sides, step)
        return (0..<loops).map { first in
            (0...(tile.sides / loops)).map { midpoint(tile, first + $0 * step) }
        }
    }

    /// The outline star of a small tile, its lines stopping where they first meet.
    private static func star(_ tile: Tile, contact: CGFloat) -> [CGPoint] {
        let half = CGFloat.pi / CGFloat(tile.sides)
        let valley = tile.apothem * cos(contact) / cos(contact - half)
        var path: [CGPoint] = []
        for i in 0..<tile.sides {
            path.append(midpoint(tile, i))
            path.append(CGPoint(angle: tile.facing + half * CGFloat(2 * i + 1), radius: valley,
                                around: tile.centre))
        }
        path.append(path[0])
        return path
    }

    /// `spacing` is the distance between the centres of neighbouring large tiles.
    private static func patch(family: Int, spacing: CGFloat, reach: CGFloat) -> [Tile] {
        var out: [Tile] = []
        let span = Int((reach / spacing).rounded(.up)) + 2
        for i in -span...span {
            for j in -span...span {
                if family == 0 {
                    // Octagons and squares.
                    let c = CGPoint(x: CGFloat(i) * spacing, y: CGFloat(j) * spacing)
                    let a = spacing / 2
                    out.append(Tile(centre: c, sides: 8, apothem: a, facing: 0))
                    out.append(Tile(centre: c + CGPoint(x: a, y: a), sides: 4,
                                    apothem: a * (CGFloat(2).squareRoot() - 1), facing: .pi / 4))
                    continue
                }
                let c = CGPoint(x: (CGFloat(i) + CGFloat(j) / 2) * spacing,
                                y: CGFloat(j) * spacing * root3 / 2)
                let far = spacing / root3
                if family == 1 {
                    // Dodecagons and triangles.
                    let a = spacing / 2
                    out.append(Tile(centre: c, sides: 12, apothem: a, facing: 0))
                    for up in [CGFloat.pi / 6, -.pi / 6] {
                        out.append(Tile(centre: CGPoint(angle: up, radius: far, around: c), sides: 3,
                                        apothem: far - a, facing: up + .pi))
                    }
                } else {
                    // Dodecagons, hexagons and squares, all on one edge length.
                    let edge = spacing / (3 + root3)
                    let a = edge * (2 + root3) / 2
                    out.append(Tile(centre: c, sides: 12, apothem: a, facing: 0))
                    for up in [CGFloat.pi / 6, -.pi / 6] {
                        out.append(Tile(centre: CGPoint(angle: up, radius: far, around: c), sides: 6,
                                        apothem: far - a, facing: up + .pi))
                    }
                    for k in 0..<3 {
                        let turn = CGFloat.pi / 3 * CGFloat(k)
                        out.append(Tile(centre: CGPoint(angle: turn, radius: spacing / 2, around: c),
                                        sides: 4, apothem: edge / 2, facing: turn))
                    }
                }
            }
        }
        return out.filter { $0.centre.length - $0.apothem < reach * 0.98 }
    }
}
