import CoreGraphics
import Foundation

/// The ways the daylight can fall across the ground behind a figure. Each is built
/// around the sky's one ground colour, so the figure's ink suits all of them.
enum Backdrop: String, CaseIterable, Codable, Sendable {
    /// One colour, edge to edge.
    case flat
    /// Warm light low on the screen, cooler above.
    case horizon
    /// One soft light that crosses the screen with the sun.
    case sun
    /// Heat behind the figure, darker towards the edges.
    case furnace
    /// Three colour fields that move very slowly.
    case drift

    typealias RGB = SIMD3<Double>

    /// The colour at any point. `u` and `v` run 0...1 from the top left; `aspect` is
    /// height over width. Everything that depends on the light is worked out once.
    func field(palette: Palette, altitude: Double, evening: Double, time: Double,
               aspect: Double) -> (_ u: Double, _ v: Double) -> RGB {
        let sky = { (a: Double) in RGB(Sky.ground(for: palette, altitude: a, evening: evening)) }
        let base = sky(altitude)
        let day = RGB(palette.day)
        let night = ramp(altitude, -6, -12)
        // Around sunset ink and ground are closest, so the spread of light narrows.
        let calm = 1 - 0.45 * nearHorizon(altitude + 2, 4)

        switch self {
        case .flat:
            return { _, _ in base }

        case .horizon:
            let high = ramp(altitude, 4, 12)
            var top = mix(base, sky(altitude - 4), 0.6)
            top = mix(top, RGB(206, 218, 226), 0.3 * ramp(altitude, 4, 24))
            top = mix(top, RGB(246, 246, 240), 0.55 * high)
            let warm = mix(RGB(228, 132, 104), RGB(240, 142, 72), evening)
            var low = mix(mix(base, sky(altitude + 3), 0.45), warm, 0.5 * nearHorizon(altitude, 10))
            low = mix(low, mix(day * 0.9, RGB(244, 178, 120), 0.3), 0.6 * high)
            low = mix(low, mix(base, RGB(30, 22, 34), 0.7), night)
            top = mix(base, top, calm)
            low = mix(base, low, calm)
            let upper = mix(top, base, 0.75), lower = mix(base, low, 0.35)
            return { _, v in
                v < 0.45 ? mix(top, upper, v / 0.45)
                    : v < 0.7 ? mix(upper, lower, (v - 0.45) / 0.25)
                    : mix(lower, low, (v - 0.7) / 0.3)
            }

        case .sun:
            let x = 0.08 + 0.84 * evening
            let y = 1.02 - min(1, max(-0.1, (altitude + 6) / 50)) * 0.95
            let warm = mix(RGB(255, 186, 164), RGB(255, 176, 100), evening)
            var core = mix(mix(base, sky(altitude + 9), 0.55), warm, 0.45 * nearHorizon(altitude, 12))
            core = mix(core, RGB(252, 248, 236), 0.7 * ramp(altitude, 6, 14))
            core = mix(core, mix(base, RGB(34, 30, 48), 0.7), night)
            core = mix(base, core, calm)
            let edge = mix(base, mix(mix(base, sky(altitude - 5), 0.4), mix(base, day * 0.76, 0.55),
                                     ramp(altitude, -1, 2)), calm)
            return { u, v in
                mix(core, edge, ease(distance(u - x, (v - y) * aspect) / 0.95))
            }

        case .furnace:
            let lit = ramp(altitude, -8, 6)
            let core = mix(mix(base, RGB(74, 38, 20), 0.62), mix(base, RGB(255, 250, 240), 0.62), lit)
            let edge = mix(base * 0.5, mix(base, day * 0.74, 0.62), lit)
            return { u, v in
                mix(core, edge, ease(distance(u - 0.5, (v - 0.5) * aspect) / 0.6))
            }

        case .drift:
            let lit = ramp(altitude, -2, 8)
            let dusk = [RGB(150, 84, 110), RGB(62, 66, 110), RGB(190, 110, 80)]
            let bright = [RGB(240, 170, 190), RGB(160, 200, 230), RGB(252, 214, 130)]
            let dark = [RGB(40, 26, 50), RGB(18, 30, 44), RGB(46, 28, 16)]
            let blobs = (0..<3).map { i -> (RGB, Double, Double) in
                let colour = mix(mix(mix(base, dusk[i], 0.5), mix(base, bright[i], 0.55), lit),
                                 dark[i], night)
                // About half an hour a lap: seen only if you look away and back.
                let a = time * 0.004 * (1 + Double(i) * 0.3) + Double(i) * 2.1
                return (colour, 0.5 + 0.42 * cos(a), 0.5 + 0.45 * sin(a * 1.3 + Double(i)))
            }
            return { u, v in
                blobs.reduce(base) { under, blob in
                    let d = distance(u - blob.1, (v - blob.2) * aspect) / 0.55
                    return mix(under, blob.0, 0.85 * (1 - ease(d)))
                }
            }
        }
    }

    /// Paints the field as an opaque bitmap. The field is sampled on a coarse grid
    /// and interpolated in 16.16 fixed point, then a fixed grain of about one level
    /// breaks up the bands that eight bits would show on a large dark screen.
    static func image(width: Int, height: Int, field: (Double, Double) -> RGB) -> CGImage? {
        guard width > 0, height > 0 else { return nil }
        let cols = 96, rows = 54
        let low = RGB(repeating: 0.5), high = RGB(repeating: 253.5)
        var grid: [RGB] = []
        grid.reserveCapacity((cols + 1) * (rows + 1))
        for r in 0...rows {
            for c in 0...cols {
                // Kept inside the range so the grain cannot wrap a channel round.
                grid.append(field(Double(c) / Double(cols), Double(r) / Double(rows))
                    .clamped(lowerBound: low, upperBound: high) * 65536)
            }
        }

        let info = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.noneSkipFirst.rawValue
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                  bytesPerRow: 0, space: space, bitmapInfo: info),
              let data = ctx.data else { return nil }
        let stride = ctx.bytesPerRow
        let edges = (0...cols).map { $0 * width / cols }
        grain.withUnsafeBufferPointer { grain in
            var shuffle: UInt32 = 0x9E3779B9
            for y in 0..<height {
                let line = (data + y * stride).assumingMemoryBound(to: UInt32.self)
                let gy = Double(y * rows) / Double(height), r = min(rows - 1, Int(gy))
                let a = r * (cols + 1), b = a + cols + 1, ty = gy - Double(r)
                // Each row starts elsewhere in the grain, so its repeat never lines up.
                shuffle ^= shuffle << 13; shuffle ^= shuffle >> 17; shuffle ^= shuffle << 5
                let offset = Int(shuffle & 4095)
                for c in 0..<cols where edges[c + 1] > edges[c] {
                    let from = mix(grid[a + c], grid[b + c], ty)
                    let step = (mix(grid[a + c + 1], grid[b + c + 1], ty) - from) / Double(edges[c + 1] - edges[c])
                    let r0 = Int32(from.x), g0 = Int32(from.y), b0 = Int32(from.z)
                    let dr = Int32(step.x), dg = Int32(step.y), db = Int32(step.z)
                    for x in edges[c]..<edges[c + 1] {
                        let i = Int32(truncatingIfNeeded: x - edges[c])
                        let n = grain[(x &+ offset) & 4095]
                        let red = UInt32(truncatingIfNeeded: r0 &+ dr &* i &+ n) & 0xFF0000
                        let green = (UInt32(truncatingIfNeeded: g0 &+ dg &* i &+ n) >> 8) & 0xFF00
                        let blue = UInt32(truncatingIfNeeded: b0 &+ db &* i &+ n) >> 16
                        line[x] = 0xFF000000 | red | green | blue
                    }
                }
            }
        }
        return ctx.makeImage()
    }

    /// Two uniform draws added, from -0.5 to 1.5 levels: rounding down then lands on
    /// the true colour on average.
    private static let grain: [Int32] = {
        var rng = SeededRandom(seed: 7)
        return (0..<4096).map { _ in Int32(rng.int(0...65535) + rng.int(0...65535) - 32768) }
    }()
}

/// Keeps the picture behind the figure up to date. The light moves by less than one
/// level between repaints, so they are rare and happen off the main thread; a frame
/// only blits the latest one. A new scene fades in over the old.
final class BackdropPainter {
    private static let interval: TimeInterval = 5
    private static let fade: TimeInterval = 5

    private let queue = DispatchQueue(label: "athanor.backdrop", qos: .utility)
    private var busy = false
    private var painted: TimeInterval = -.infinity
    private var paintedScene = -1
    private var paintedSize = CGSize.zero

    private var current: CGImage?
    private var previous: CGImage?
    private var currentScene = -1
    private var fadeStart: TimeInterval?

    func draw(_ backdrop: Backdrop, scene: Int, sky: Sky, palette: Palette, in ctx: CGContext,
              bounds: CGRect, pixels: CGSize, time: TimeInterval) {
        if !busy, scene != paintedScene || pixels != paintedSize || time - painted >= Self.interval {
            busy = true
            painted = time
            paintedScene = scene
            paintedSize = pixels
            let light = sky.sun(at: Date())
            queue.async { [weak self] in
                let field = backdrop.field(palette: palette, altitude: light.altitude,
                                           evening: light.evening, time: Date().timeIntervalSince1970,
                                           aspect: Double(pixels.height / max(1, pixels.width)))
                let image = Backdrop.image(width: Int(pixels.width), height: Int(pixels.height), field: field)
                DispatchQueue.main.async { self?.finish(image, scene: scene) }
            }
        }

        ctx.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1))
        guard let current else { return ctx.fill(bounds) }
        if fadeStart == nil { fadeStart = time }
        let t = smoothstep(CGFloat((time - (fadeStart ?? time)) / Self.fade))
        ctx.saveGState()
        ctx.interpolationQuality = .none
        if t < 1 {
            if let previous { ctx.draw(previous, in: bounds) } else { ctx.fill(bounds) }
            ctx.setAlpha(t)
        } else {
            previous = nil
            ctx.setBlendMode(.copy)
        }
        ctx.draw(current, in: bounds)
        ctx.restoreGState()
    }

    private func finish(_ image: CGImage?, scene: Int) {
        busy = false
        guard let image else { return }
        if scene != currentScene {
            previous = current
            currentScene = scene
            fadeStart = nil
        }
        current = image
    }
}

private func mix(_ a: Backdrop.RGB, _ b: Backdrop.RGB, _ t: Double) -> Backdrop.RGB { a + (b - a) * t }

/// 0 at `from`, 1 at `to`, straight between; `from` may be the larger.
private func ramp(_ v: Double, _ from: Double, _ to: Double) -> Double {
    min(1, max(0, (v - from) / (to - from)))
}

private func ease(_ t: Double) -> Double {
    let t = min(1, max(0, t))
    return t * t * (3 - 2 * t)
}

private func distance(_ x: Double, _ y: Double) -> Double { (x * x + y * y).squareRoot() }

/// 1 with the sun on the horizon, 0 once it is `spread` degrees away.
private func nearHorizon(_ altitude: Double, _ spread: Double) -> Double {
    max(0, 1 - abs(altitude - 1) / spread)
}

private extension SIMD3 where Scalar == Double {
    init(_ colour: CGColor) {
        let c = colour.components ?? []
        self = c.count >= 3 ? SIMD3(Double(c[0]), Double(c[1]), Double(c[2])) * 255 : .zero
    }
}
