import CoreGraphics
import Foundation

/// The light outside, from the height of the sun. The sun's height carries both
/// the hour and the season: a December noon is low and amber, a June noon high
/// and pale, and no calendar rule has to say so.
struct Sky {
    /// Degrees, north and east positive.
    let latitude: Double
    let longitude: Double

    /// The sun's altitude in degrees, and how far the day leans towards evening:
    /// 0 with the sun in the east, 1 with it in the west.
    func sun(at date: Date) -> (altitude: Double, evening: Double) {
        let rad = Double.pi / 180
        // Days since J2000, then the Astronomical Almanac's low-precision sun.
        let n = date.timeIntervalSince1970 / 86400 - 10957.5
        let anomaly = (357.528 + 0.9856003 * n) * rad
        let along = (280.460 + 0.9856474 * n + 1.915 * sin(anomaly) + 0.020 * sin(2 * anomaly)) * rad
        let tilt = 23.439 * rad
        let declination = asin(sin(tilt) * sin(along))
        let ascension = atan2(cos(tilt) * sin(along), cos(along))
        let sidereal = (280.46062 + 360.98564737 * n + longitude) * rad
        let hour = sidereal - ascension
        let lat = latitude * rad
        let altitude = asin(sin(lat) * sin(declination) + cos(lat) * cos(declination) * cos(hour))
        return (altitude / rad, (1 + sin(hour)) / 2)
    }

    /// The ground to draw on. Below -12 degrees it is the palette's own night.
    func ground(for palette: Palette, at date: Date) -> CGColor {
        let (altitude, evening) = sun(at: date)
        let stops = Self.stops
        // The bright ink, also when the palette is already daylit.
        let tint = (Palette.named(palette.id) ?? palette).primary
        guard altitude > Self.night else { return palette.background }
        let next = stops.firstIndex { $0.altitude > altitude } ?? stops.count
        let colour = { (i: Int) -> CGColor in
            guard i >= 0 else { return palette.background }
            let stop = stops[i]
            // A trace of the ink in the ground, so each palette keeps its own day.
            return Palette.blend(Palette.blend(stop.morning, stop.evening, CGFloat(evening)),
                                 tint, 0.12)
        }
        guard next < stops.count else { return colour(stops.count - 1) }
        let low = next == 0 ? Self.night : stops[next - 1].altitude
        let t = (altitude - low) / (stops[next].altitude - low)
        return Palette.blend(colour(next - 1), colour(next), CGFloat(t))
    }

    private static let night = -12.0

    private static let stops: [(altitude: Double, morning: CGColor, evening: CGColor)] = [
        (-6, Palette.rgb(28, 27, 48), Palette.rgb(36, 24, 46)),
        (-2, Palette.rgb(84, 76, 108), Palette.rgb(104, 62, 84)),
        (1, Palette.rgb(180, 142, 150), Palette.rgb(190, 122, 94)),
        (6, Palette.rgb(226, 198, 182), Palette.rgb(228, 184, 134)),
        (15, Palette.rgb(232, 219, 198), Palette.rgb(234, 212, 178)),
        (35, Palette.rgb(236, 230, 215), Palette.rgb(236, 228, 210)),
        (60, Palette.rgb(240, 236, 226), Palette.rgb(240, 236, 226)),
    ]
}

extension CGColor {
    /// Relative luminance, 0 to 1.
    var luminance: CGFloat {
        guard let c = components, c.count >= 3 else { return 0 }
        let linear = { (v: CGFloat) in v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(c[0]) + 0.7152 * linear(c[1]) + 0.0722 * linear(c[2])
    }
}
