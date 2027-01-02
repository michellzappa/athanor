import CoreGraphics
import Foundation

/// Runs one scene at a time: construct, hold, dissolve, then pick the next
/// figure. Owns the renderer and the timeline; a host just hands it a context.
final class Director {
    /// How a host wants time to pass.
    struct Tempo {
        /// Seconds at pace 1; drawing time is also scaled by the figure's pacing.
        var construct: TimeInterval
        var hold: TimeInterval
        var dissolve: TimeInterval
        /// Turn, breathe and swell once the figure is complete.
        var drifts = true
        /// Show the compass and straightedge while they work.
        var showsTools = false
        /// Multiplies the line weight, for a screen across the room.
        var ink: CGFloat = 1
        /// 1 is full brightness. Lower calms the glow, the brightest inks and,
        /// most of all, the dots, which glare on a large screen.
        var shine: CGFloat = 1

        static let standard = Tempo(construct: 42, hold: 30, dissolve: 4)
        /// For thumbnails and previews.
        static let preview = Tempo(construct: 14, hold: 3, dissolve: 1.5)
        /// For a screen you live with: seven minutes to draw, three to rest.
        static let slow = Tempo(construct: 420, hold: 180, dissolve: 20,
                                drifts: false, showsTools: true, ink: 1.6, shine: 0.55)
    }

    private enum Phase { case constructing, holding, dissolving }

    private struct Item {
        let stroke: Stroke
        let start: CGFloat
        var committed: Bool
    }

    private let renderer = InkRenderer()
    private let compact: Bool
    private let tempo: Tempo
    /// Follows the daylight when set; nil keeps every scene on its night ground.
    private var sky: Sky?
    private let settingsProvider: () -> RenderSettings
    private var rng: SeededRandom

    private var settings: RenderSettings = .default
    private var lineWeight: CGFloat { settings.lineWeight * tempo.ink }
    private var glow: CGFloat { settings.glow * tempo.shine }
    private var items: [Item] = []
    private var totalUnits: CGFloat = 1
    private var palette: Palette = .bone
    private var rotationRate: CGFloat = 0

    private var phase: Phase = .constructing
    private var phaseStart: TimeInterval = 0
    private var driftTime: CGFloat = 0
    private var lastFrame: TimeInterval = 0
    private var lastFigureID: String?
    private var needsScene = true

    private var constructDuration: TimeInterval = 40
    private var holdDuration: TimeInterval = 30
    private var dissolveDuration: TimeInterval = 4

    private var backdrop: Backdrop = .flat
    private var scene = 0
    private let backdropPainter = BackdropPainter()
    private var ground: (CGFloat, CGFloat, CGFloat) = (0, 0, 0)

    /// Title of the figure currently on screen, for hosts that want to show it.
    private(set) var currentTitle: String = ""

    /// Called at the start of each figure chosen here. Only with a sky.
    var onShowing: ((Showing) -> Void)?
    private var showing: Showing?
    private var sceneStart: TimeInterval = 0
    /// Draws only what `mirror` hands over, and never picks a figure itself.
    private let mirrors: Bool

    /// `compact` is for thumbnails and previews: tighter inset, quicker cycle.
    init(compact: Bool = false,
         tempo: Tempo? = nil,
         sky: Sky? = nil,
         mirrors: Bool = false,
         seed: UInt64 = UInt64.random(in: 1...UInt64.max),
         settings: @escaping () -> RenderSettings = { .default }) {
        self.compact = compact
        self.tempo = tempo ?? (compact ? .preview : .standard)
        self.sky = sky
        self.mirrors = mirrors
        self.settingsProvider = settings
        rng = SeededRandom(seed: seed)
    }

    func configure(size: CGSize, backingScale: CGFloat) {
        let changed = size != renderer.size
        renderer.configure(size: size, backingScale: backingScale, inset: compact ? 0.40 : 0.43)
        // A resize invalidates the baked bitmap; replay what has already been drawn.
        if changed, !needsScene { replayCommitted() }
    }

    func reset() {
        needsScene = true
        lastFrame = 0
    }

    /// Abandon the current figure and begin another.
    func skip() {
        needsScene = true
    }

    /// The figure on screen and its age, on the same clock as `draw`.
    func current(at time: TimeInterval) -> (showing: Showing, elapsed: TimeInterval)? {
        guard !needsScene, let showing else { return nil }
        return (showing, time - sceneStart)
    }

    /// Joins a figure that another screen began at `start`, on the clock of `draw`.
    func mirror(_ showing: Showing, startedAt start: TimeInterval) {
        if showing == self.showing, abs(start - sceneStart) < 1 { return }
        guard let kind = FigureCatalog.kind(id: showing.figure),
              let ink = Palette.named(showing.palette) else { return }
        settings = .default
        settings.pace = CGFloat(showing.pace)
        settings.lineWeight = CGFloat(showing.lineWeight)
        settings.glow = CGFloat(showing.glow)
        settings.showConstruction = showing.showConstruction
        sky = Sky(latitude: showing.latitude, longitude: showing.longitude)
        backdrop = showing.backdrop
        self.showing = showing
        begin(kind, seed: showing.seed, ink: ink, at: start)
        palette = (showing.onPaper ? ink.daylit : ink).calmed(to: tempo.shine)
    }

    /// Something on screen changes from frame to frame.
    var isMoving: Bool { phase != .holding }

    // MARK: - Scene lifecycle

    private func startScene(at time: TimeInterval) {
        settings = settingsProvider()
        var pool = FigureCatalog.enabled(ids: settings.enabledFigureIDs)
        if pool.count > 1, let last = lastFigureID {
            pool.removeAll { $0.id == last }
        }
        let kind = rng.pick(pool)
        lastFigureID = kind.id

        var ink = settings.palette(using: &rng)
        if sky != nil {
            // Neither the colour nor the backdrop comes up twice running.
            for _ in 0..<8 where ink.id == palette.id { ink = settings.palette(using: &rng) }
            backdrop = rng.pick(Backdrop.allCases.filter { $0 != backdrop })
        }
        let seed = rng.next()
        begin(kind, seed: seed, ink: ink, at: time)

        // Bright or dark ink is settled once, for the light halfway through the
        // figure's life. Changing it mid-figure would pass through invisible.
        let middle = (constructDuration + holdDuration) / 2
        let paper = sky.map { $0.ground(for: ink, at: Date(timeIntervalSinceNow: middle)).luminance > 0.2 } ?? false
        palette = (paper ? ink.daylit : ink).calmed(to: tempo.shine)

        if let sky {
            let showing = Showing(title: kind.title, figure: kind.id, seed: seed, palette: ink.id,
                                  onPaper: paper, backdrop: backdrop,
                                  latitude: sky.latitude, longitude: sky.longitude,
                                  pace: Double(settings.pace), lineWeight: Double(settings.lineWeight),
                                  glow: Double(settings.glow), showConstruction: settings.showConstruction)
            self.showing = showing
            onShowing?(showing)
        }
    }

    /// Lays out a figure. All that is random in it comes from `seed` alone, so a
    /// mirror can build the same one.
    private func begin(_ kind: FigureKind, seed: UInt64, ink: Palette, at time: TimeInterval) {
        scene += 1
        currentTitle = kind.title
        var rng = SeededRandom(seed: seed)
        var drawing = kind.build(&rng)
        if !settings.showConstruction {
            drawing.strokes.removeAll { $0.role == .construction }
        }
        drawing.strokes = drawing.strokes.map { $0.role == .mark ? $0.calmed(to: tempo.shine) : $0 }
        rotationRate = tempo.drifts ? drawing.rotationRate : 0

        buildTimeline(drawing)

        let pace = max(0.2, settings.pace)
        constructDuration = tempo.construct * TimeInterval(drawing.pacing) / TimeInterval(pace)
        holdDuration = tempo.hold / TimeInterval(pace)
        dissolveDuration = tempo.dissolve / TimeInterval(pace)

        renderer.clearCanvas()
        phase = .constructing
        phaseStart = time
        sceneStart = time
        driftTime = 0
        needsScene = false
    }

    private func buildTimeline(_ drawing: Drawing) {
        let groups = Dictionary(grouping: drawing.strokes, by: \.group)
        var cursor: CGFloat = 0
        var out: [Item] = []
        for key in groups.keys.sorted() {
            let strokes = groups[key] ?? []
            var span: CGFloat = 0
            for stroke in strokes {
                out.append(Item(stroke: stroke, start: cursor, committed: false))
                span = max(span, stroke.length / stroke.role.drawSpeed)
            }
            // A breath between groups keeps the construction from reading as one
            // continuous scribble.
            cursor += span + max(0.012, span * 0.08)
        }
        items = out
        totalUnits = max(cursor, 0.001)
    }

    private func replayCommitted() {
        renderer.clearCanvas()
        for i in items.indices where items[i].committed {
            renderer.commit(items[i].stroke, palette: palette,
                            weight: lineWeight, glow: glow)
        }
    }

    // MARK: - Frame

    func draw(in ctx: CGContext, bounds: CGRect, time: TimeInterval) {
        // After a long sleep the light can be wrong for the ink; start afresh.
        if !mirrors, let light = sky?.ground(for: palette, at: Date()).luminance,
           palette.onPaper ? light < 0.06 : light > 0.5 { needsScene = true }
        if needsScene {
            guard !mirrors else { return }
            startScene(at: time)
        }
        // A mirror can join late, so it may have to skip whole phases.
        if mirrors { catchUp(to: time) }
        let dt = lastFrame == 0 ? 0 : min(CGFloat(time - lastFrame), 0.25)
        lastFrame = time

        let elapsed = time - phaseStart
        var progress: CGFloat = 1
        var alpha: CGFloat = 1
        var extraScale: CGFloat = 1

        switch phase {
        case .constructing:
            progress = clamp(CGFloat(elapsed / constructDuration), 0, 1)
            if elapsed >= constructDuration {
                phase = .holding
                phaseStart = time
            }
        case .holding:
            driftTime += dt
            if elapsed >= holdDuration {
                phase = .dissolving
                phaseStart = time
            }
        case .dissolving:
            driftTime += dt
            let t = easeInOut(CGFloat(elapsed / dissolveDuration))
            alpha = 1 - t
            if tempo.drifts { extraScale = 1 + 0.06 * t }
            if elapsed >= dissolveDuration {
                // A mirror waits on the bare ground for the next showing.
                guard !mirrors else { break }
                startScene(at: time)
                return draw(in: ctx, bounds: bounds, time: time)
            }
        }

        drawBackground(in: ctx, bounds: bounds, dt: dt)
        guard alpha > 0.001 else { return }

        let pos = progress * totalUnits

        // Bake anything that finished since the last frame.
        for i in items.indices where !items[i].committed {
            let s = items[i].stroke
            if (pos - items[i].start) * s.role.drawSpeed >= s.length {
                renderer.commit(s, palette: palette,
                                weight: lineWeight, glow: glow)
                items[i].committed = true
            }
        }

        // Slow drift, eased in so the figure settles rather than lurches.
        let angle = rotationRate * driftTime * smoothstep(driftTime / 3)
        let breath = tempo.drifts ? 1 + 0.004 * sin(driftTime * 0.32) : 1
        let c = CGPoint(x: bounds.midX, y: bounds.midY)

        ctx.saveGState()
        ctx.translateBy(x: c.x, y: c.y)
        ctx.rotate(by: angle)
        ctx.scaleBy(x: breath * extraScale, y: breath * extraScale)
        ctx.translateBy(x: -c.x, y: -c.y)
        ctx.setAlpha(alpha)

        if let image = renderer.canvasImage {
            ctx.saveGState()
            ctx.setBlendMode(InkRenderer.blend(for: palette))
            ctx.draw(image, in: CGRect(origin: .zero, size: renderer.size))
            ctx.restoreGState()
        }

        if tempo.showsTools, phase == .constructing {
            let live = items.filter {
                !$0.committed && $0.stroke.role != .mark && pos > $0.start
            }
            // Many hands at once would fill the figure with spokes, so they dim.
            let toolAlpha = 0.34 / sqrt(CGFloat(max(1, live.count)))
            for item in live {
                let advance = (pos - item.start) * item.stroke.role.drawSpeed
                renderer.drawTool(item.stroke, fraction: advance / max(item.stroke.length, 0.0001),
                                  in: ctx, palette: palette, weight: lineWeight, alpha: toolAlpha)
            }
        }

        for item in items where !item.committed {
            let s = item.stroke
            let advance = (pos - item.start) * s.role.drawSpeed
            guard advance > 0 else { continue }
            renderer.drawLive(s, fraction: advance / max(s.length, 0.0001), in: ctx,
                              palette: palette, weight: lineWeight, glow: glow)
        }
        ctx.restoreGState()
    }

    private func catchUp(to time: TimeInterval) {
        if phase == .constructing, time - phaseStart >= constructDuration {
            phase = .holding
            phaseStart += constructDuration
        }
        if phase == .holding, time - phaseStart >= holdDuration {
            phase = .dissolving
            phaseStart += holdDuration
        }
    }

    /// Palettes carry their own near-black ground; fade between them so a scene
    /// change never flashes.
    private func drawBackground(in ctx: CGContext, bounds: CGRect, dt: CGFloat) {
        if let sky {
            backdropPainter.draw(backdrop, scene: scene, sky: sky, palette: palette, in: ctx,
                                 bounds: bounds, pixels: renderer.pixels, time: lastFrame)
            return
        }
        let target = palette.background.components ?? [0, 0, 0, 1]
        let k = min(1, dt * 0.9)
        ground.0 = lerp(ground.0, target[0], k)
        ground.1 = lerp(ground.1, target.count > 1 ? target[1] : target[0], k)
        ground.2 = lerp(ground.2, target.count > 2 ? target[2] : target[0], k)
        ctx.setFillColor(red: ground.0, green: ground.1, blue: ground.2, alpha: 1)
        ctx.fill(bounds)
    }
}
