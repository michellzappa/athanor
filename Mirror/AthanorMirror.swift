import CoreGraphics
import Foundation
import Network
import QuartzCore

/// Finds the Apple TV app on the home network and draws the figure it shows.
/// For other apps, through the `AthanorMirror` package; no target here uses it.
@MainActor
public final class AthanorMirror {
    /// The figure on the TV, or nil when Athanor is not on its screen.
    public private(set) var showing: Showing? {
        didSet { if showing != oldValue { onChange?(showing) } }
    }
    public var onChange: ((Showing?) -> Void)?

    /// False while a finished figure rests. Only the light behind it still changes
    /// then, so a frame now and again is enough.
    public var isMoving: Bool { director.isMoving || CACurrentMediaTime() < settled }

    private let director = Director(tempo: .slow, mirrors: true)
    /// Until the backdrop of a new figure has been painted and has faded in.
    private var settled: TimeInterval = 0
    private let canvas: CGContext?
    private static let size = CGSize(width: 1280, height: 720)

    private var browser: NWBrowser?
    private var found: NWEndpoint?
    private var connection: NWConnection?
    private var buffer = Data()
    private var silence: Timer?

    public init() {
        canvas = CGColorSpace(name: CGColorSpace.sRGB).flatMap {
            CGContext(data: nil, width: Int(Self.size.width), height: Int(Self.size.height), bitsPerComponent: 8,
                      bytesPerRow: 0, space: $0,
                      bitmapInfo: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.noneSkipFirst.rawValue)
        }
        director.configure(size: Self.size, backingScale: 1)
    }

    /// The TV's screen at this moment.
    public func frame() -> CGImage? {
        guard showing != nil, let canvas else { return nil }
        director.draw(in: canvas, bounds: CGRect(origin: .zero, size: Self.size), time: CACurrentMediaTime())
        return canvas.makeImage()
    }

    // MARK: - Finding the TV

    public func start() {
        guard browser == nil else { return }
        let browser = NWBrowser(for: .bonjour(type: ShowingUpdate.service, domain: nil), using: .tcp)
        browser.browseResultsChangedHandler = { [weak self] results, _ in
            MainActor.assumeIsolated {
                self?.found = results.map(\.endpoint).min { "\($0)" < "\($1)" }
                self?.connect()
            }
        }
        browser.stateUpdateHandler = { [weak self] state in
            MainActor.assumeIsolated {
                guard case .failed = state, let self else { return }
                self.stop()
                DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in self?.start() }
            }
        }
        browser.start(queue: .main)
        self.browser = browser
    }

    public func stop() {
        browser?.cancel()
        browser = nil
        found = nil
        drop()
    }

    private func connect() {
        guard connection == nil, let found else { return }
        let connection = NWConnection(to: found, using: .tcp)
        self.connection = connection
        connection.stateUpdateHandler = { [weak self, weak connection] state in
            MainActor.assumeIsolated {
                guard let self, let connection, connection === self.connection else { return }
                if case .failed = state { self.lost() }
            }
        }
        listen(to: connection)
        connection.start(queue: .main)
        expectNews()
    }

    private func listen(to connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 4096) { [weak self] data, _, ended, error in
            MainActor.assumeIsolated {
                guard let self, connection === self.connection else { return }
                if let data { self.read(data) }
                if ended || error != nil { self.lost() } else { self.listen(to: connection) }
            }
        }
    }

    private func read(_ data: Data) {
        buffer.append(data)
        while let end = buffer.firstIndex(of: 10) {
            let line = buffer[buffer.startIndex..<end]
            if let update = try? JSONDecoder().decode(ShowingUpdate.self, from: line) { take(update) }
            buffer = Data(buffer[buffer.index(after: end)...])
        }
        if buffer.count > 4096 { lost() }
    }

    private func take(_ update: ShowingUpdate) {
        expectNews()
        guard update.showing.isDrawable, (0...86400).contains(update.elapsed) else {
            showing = nil
            return
        }
        let now = CACurrentMediaTime()
        director.mirror(update.showing, startedAt: now - update.elapsed)
        if update.showing != showing { settled = now + 8 }
        showing = update.showing
    }

    /// A TV that goes to sleep can leave the connection open and say nothing more.
    private func expectNews() {
        silence?.invalidate()
        silence = Timer.scheduledTimer(withTimeInterval: ShowingUpdate.heartbeat * 2.5, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.lost() }
        }
    }

    private func drop() {
        silence?.invalidate()
        silence = nil
        connection?.cancel()
        connection = nil
        buffer = Data()
        showing = nil
    }

    private func lost() {
        drop()
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in self?.connect() }
    }
}
