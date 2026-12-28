import Foundation
import WorldCore

/// 0 is midday, 8 is peach sunset and 20 is midnight. Indexed levels let a
/// paused or real-time city keep using its textures for minutes at a time.
public struct Sunlight: Hashable, Sendable {
    public let level: Int
    let weather: Weather
    var neutral: Bool { level == 0 && weather == .clear }
    public static let day = Sunlight(level: 0)
    public var lamps: Double { min(1, max(0, Double(level - 4) / 11)) }
    public var night: Double { min(1, max(0, Double(level - 8) / 12)) }
    init(level: Int, weather: Weather = .clear) {
        self.level = min(20, max(0, level))
        self.weather = weather
    }
    public init(hour: Double, weather: Weather = .clear) {
        let s: Double
        switch hour {
        case 4.75..<6: s = 20 - (hour - 4.75) * 12 / 1.25
        case 6..<7.5: s = 8 - (hour - 6) * 8 / 1.5
        case 7.5..<17: s = 0
        case 17..<18.6: s = (hour - 17) * 8 / 1.6
        case 18.6..<20: s = 8 + (hour - 18.6) * 12 / 1.4
        default: s = 20
        }
        self.init(level: Int(s.rounded()), weather: weather)
    }
    func map(_ color: Ink, actor: Bool) -> Ink {
        let c = color & 0xffffff
        let (r, g, b) = channels(c)
        let brightness = (r + g * 2 + b) / 4
        let sunset = max(0, 1 - abs(Double(level - 8)) / (level < 8 ? 8 : 12))
        let dusk = rgb((r * 121) / 100 + 10, (g * 84) / 100 + r / 15, (b * 71) / 100 + r / 12 + 18)
        let tone = mix(c, dusk, sunset * (actor ? 0.67 : 1))
        let blue: Ink
        switch c {
        case inkLight: blue = 0xfff4a2
        case inkGlass: blue = 0xffad55
        case inkGleam: blue = 0x7ce5ec
        case 0xbaf8ef: blue = 0xffec92
        case inkSign: blue = 0x79ffe0
        case 0xf97f91: blue = 0xff7ba5
        case 0xff985f: blue = 0xff9267
        case 0x4a2545: blue = 0x562549
        case 0x1c3451: blue = 0x15284d
        case 0x3ec8d2, 0x32b4ce, 0x329fc6, 0x2db3d7: blue = 0x197fba
        default:
            if actor {
                blue = rgb((r * 74) / 100 + 6, (g * 69) / 100 + 12, (b * 88) / 100 + 24)
            } else {
                blue = rgb(
                    (r * 37 + brightness * 7) / 100 + 5, (g * 41 + b * 9) / 100 + 6,
                    (b * 58 + brightness * 24) / 100 + 24)
            }
        }
        let emissive = c == inkGlass || c == inkGleam || c == inkSign || c == inkLight || c == 0xbaf8ef
        var adjusted = mix(tone, blue, emissive ? lamps : night)
        if !emissive && weather != .clear {
            let cloudy = weather == .storm ? 0.41 : (weather == .snow ? 0.16 : 0.26)
            let cast =
                weather == .snow
                ? rgb(r * 4 / 5 + 44, g * 4 / 5 + 52, b * 3 / 4 + 79) : rgb(r / 3 + 14, g / 2 + 22, b * 3 / 4 + 45)
            adjusted = mix(adjusted, cast, cloudy * (1 - night * 0.92) * (actor ? 0.28 : 1))
        }
        return alpha(adjusted, Int(color >> 24))
    }
}

extension Pad {
    func trimmed() -> Pad {
        var x0 = w, x1 = 0, y0 = h, y1 = 0
        for i in pixels.indices where pixels[i] != 0 {
            let x = i % w, y = i / w
            x0 = min(x, x0)
            y0 = min(y, y0)
            x1 = max(x, x1)
            y1 = max(y, y1)
        }
        if x0 > x1 || y0 > y1 { return Pad(1, 1) }
        if x0 == 0 && y0 == 0 && x1 == w - 1 && y1 == h - 1 { return self }
        let pad = Pad(x1 - x0 + 1, y1 - y0 + 1, anchor.offset(-x0, -y0))
        for y in y0...y1 {
            for x in x0...x1 { pad.pixels[(y - y0) * pad.w + x - x0] = pixels[y * w + x] }
        }
        return pad
    }

    func illuminated(_ light: Sunlight, actor: Bool) -> Pad {
        guard !light.neutral else { return self }
        let a = Pad(w, h, anchor)
        var palette: [Ink: Ink] = [:]
        for i in pixels.indices {
            let c = pixels[i]
            if c == 0 { continue }
            if let mapped = palette[c] {
                a.pixels[i] = mapped
            } else {
                let mapped = light.map(c, actor: actor)
                palette[c] = mapped
                a.pixels[i] = mapped
            }
        }
        return a
    }
    static func halo(_ radius: Int, _ color: Ink, flat: Bool) -> Pad {
        let ry = flat ? radius / 2 : radius
        let a = Pad(2 * radius + 1, 2 * ry + 1, Point(radius, ry))
        for y in -ry...ry {
            for x in -radius...radius {
                let dx = Double(x) / Double(radius), dy = Double(y) / Double(ry)
                let d = sqrt(dx * dx + dy * dy)
                let opacity = max(0, 1 - d)
                if d < 1 { a.dot(x + radius, y + ry, alpha(color, max(1, Int(opacity * opacity * 177)))) }
            }
        }
        return a
    }
}
