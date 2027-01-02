import Foundation

/// One figure on a screen, complete enough for another device to draw the same
/// one: the engine is deterministic, so the choices and the seed are all it takes.
public struct Showing: Codable, Sendable, Equatable {
    public let title: String
    let figure: String
    let seed: UInt64
    let palette: String
    /// Dark ink on a light ground. Settled by the screen that chose the figure.
    let onPaper: Bool
    let backdrop: Backdrop
    let latitude: Double
    let longitude: Double
    let pace: Double
    let lineWeight: Double
    let glow: Double
    let showConstruction: Bool

    /// Every name is known here and every number is in range. A showing comes off
    /// the network, and an older build can also meet a figure it does not have.
    var isDrawable: Bool {
        FigureCatalog.kind(id: figure) != nil && Palette.named(palette) != nil
            && (-90...90).contains(latitude) && (-180...180).contains(longitude)
            && (0.05...20).contains(pace) && (0...10).contains(lineWeight) && (0...10).contains(glow)
    }
}

/// What the Apple TV sends, one JSON object to a line.
struct ShowingUpdate: Codable {
    let showing: Showing
    /// Seconds since the figure began. An age, not a date, so clocks need not agree.
    let elapsed: Double

    /// Bonjour type. Also in `NSBonjourServices` of every app that looks for it.
    static let service = "_athanor._tcp"
    /// Sent this often even when nothing changed, so a viewer can tell when it stops.
    static let heartbeat: TimeInterval = 10
}
