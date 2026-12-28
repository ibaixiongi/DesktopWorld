import CoreGraphics
import Foundation
import WorldCore

/// A simple pixel-sky backdrop for shareable previews. The app itself always
/// has a clear background and never renders this surrounding sky.
public final class Showcase {
    public static let width = 768
    public static let height = 432
    private let catalog = Catalog()
    private var skies: [Sunlight: Pad] = [:]
    private let clouds = Detail.cloud.draw().trimmed()
    public init() {}
    private func sky(_ light: Sunlight) -> Pad {
        if let prior = skies[light] { return prior }
        let a = Pad(Self.width, Self.height)
        let n = light.night
        let w = max(0, 1 - abs(Double(light.level - 8)) / (light.level < 8 ? 8 : 12))
        let top = mix(mix(0x6ab9eb, 0xb779a4, w), 0x182049, n)
        let mid = mix(mix(0xabe4ec, 0xffae7e, w), 0x32467b, n)
        let bottom = mix(mix(0xdbf6e6, 0xffe5a5, w), 0x736c98, n)
        for y in 0..<a.h {
            let p = Double((y / 8) * 8) / Double(a.h)
            let c = p < 0.58 ? mix(top, mid, p / 0.58) : mix(mid, bottom, (p - 0.58) / 0.42)
            let amount =
                (1 - n * 0.72)
                * (light.weather == .storm ? 0.85 : light.weather == .rain ? 0.61 : light.weather == .snow ? 0.76 : 0)
            let haze = light.weather == .snow ? mix(0x94b1ce, 0xfffafe, p) : mix(0x3b4565, 0xadcbda, p)
            a.rect(0, y, a.w, 1, mix(c, haze, amount))
        }
        var seed = Seed(479)
        for _ in 0..<154 {
            let x = seed.int(0...767), y = seed.int(0...357)
            let tone = mix(a.at(x, y), milk, 0.04 + n * 0.82)
            a.dot(x, y, tone)
            if n > 0.48 && seed.int(0...8) == 2 {
                a.rect(x - 1, y, 3, 1, tone)
                a.rect(x, y - 1, 1, 3, tone)
            }
        }
        let disk = Point(682, 57)
        if light.weather != .clear {
            a.oval(disk.x, disk.y, 25, 25, mix(a.at(disk.x, disk.y), shine, light.weather == .storm ? 0.05 : 0.24))
        } else if n < 0.65 {
            a.oval(disk.x, disk.y, 35, 35, mix(a.at(disk.x, disk.y), 0xffefb1, 0.28))
            a.oval(disk.x, disk.y, 30, 30, mix(a.at(disk.x, disk.y), 0xffefb1, 0.43))
            a.oval(disk.x, disk.y, 25, 25, mix(milk, 0xffd76d, w))
        } else {
            a.oval(disk.x, disk.y, 25, 25, 0xffedae)
            a.oval(disk.x + 8, disk.y - 8, 23, 23, a.at(disk.x, disk.y - 28))
        }
        // Soft contact shadow under the suspended circuit board.
        for yy in -15...15 {
            for xx in -150...150 {
                let d = Double(xx * xx) / 22500 + Double(yy * yy) / 225
                if d < 1 { a.blend(a.w / 2 + xx, a.h - 21 + yy, alpha(0x28365c, Int((1 - d) * 40))) }
            }
        }
        skies[light] = a
        return a
    }
    public func frame(_ town: Town, scale: Int = 2) -> CGImage {
        let light = Sunlight(hour: town.hour, weather: town.weather)
        let frame = Pad(Self.width, Self.height)
        frame.pixels = sky(light).pixels
        let t = town.elapsed
        let locations = [
            (17, 137), (50, 144), (90, 79), (688, 102), (651, 88), (740, 212),
            (37, 307), (93, 319), (113, 313), (656, 343), (712, 339), (729, 330),
        ]
        let cloud = clouds.illuminated(light, actor: false)
        for (i, pt) in locations.enumerated() {
            let dx = Int(24 * sin(t * 0.068 + Double(i / 3)))
            let y = pt.1 + Int(2 * sin(t * 0.32 + Double(i)))
            frame.paste(cloud, at: Point(pt.0 + dx, y), opacity: i % 3 == 2 ? 0.68 : 0.55)
        }
        let offset = Point((Self.width - Map.width) / 2, (Self.height - Map.height) / 2)
        for layer in Composition(town).layers.sorted(by: { $0.depth < $1.depth }) {
            frame.paste(catalog.raster(layer.tile), at: layer.point + offset, mirror: layer.mirror, opacity: layer.opacity)
        }
        return frame.cgImage(scale: scale)
    }
}
