import Foundation
import WorldCore

enum ClimateArt: Hashable {
    case umbrella(Int), snowman(Int), puddle(Int), fall(Weather, Int)
    case splash(Int), leaf(Int), lightning, scarf(Int), tracks
    func draw() -> Pad {
        switch self {
        case .umbrella(let n):
            let a = Pad(33, 33, Point(16, 32))
            let tones: [Ink] = [0xff715d, 0xffb938, 0x36c8c1, 0xa489ea, 0x579fe6, 0xff879e]
            let c = tones[n % tones.count]
            a.rect(15, 0, 3, 25, outline)
            a.rect(16, 1, 1, 23, 0xf3af5d)
            a.rect(17, 22, 3, 3, outline)
            a.rect(18, 21, 2, 3, 0xe5b872)
            a.oval(16, 11, 15, 3, 0x704468, outline)
            for x in -15...15 {
                let d = abs(x)
                let y = Int(floor(2 + Double(d * d) / 29.0)) + ((d == 15) ? 1 : 0)
                let end = 12 - ((d / 3) % 2)
                let color = (4...8).contains(d) ? milk : c
                a.rect(16 + x, y, 1, end - y + 2, outline)
                a.rect(16 + x, y + 1, 1, end - y, mix(color, outline, x > 5 ? 0.19 : 0))
                if y + 1 < end && x < 3 { a.dot(16 + x, y + 1, mix(color, shine, 0.63)) }
            }
            for x in [2, 7, 15, 24, 29] { a.rect(x, 12, 2, 2, outline) }
            a.rect(14, 2, 5, 1, outline)
            a.rect(15, 1, 3, 2, c)
            return a
        case .snowman(let stage):
            let a = Pad(32, 33, Point(15, 31))
            a.oval(15, 29, 12, 3, 0xbcd9ef)
            a.oval(15, 24, 9, 6, 0xa4c5de, outline)
            a.oval(14, 23, 8, 5, shine)
            if stage == 0 { return a }
            a.oval(15, 18, 7, 6, 0xc4e0ec, outline)
            a.oval(14, 17, 6, 4, shine)
            for y in [19, 23] { a.rect(15, y, 2, 2, outline) }
            for sign in [-1, 1] {
                a.line(15 + sign * 6, 18, 15 + sign * 14, 14, outline)
                a.line(15 + sign * 12, 15, 15 + sign * 12, 12, outline)
            }
            if stage == 1 { return a }
            a.oval(15, 11, 6, 6, 0xc4e0ec, outline)
            a.oval(14, 10, 5, 5, shine)
            a.rect(13, 10, 2, 2, outline)
            a.rect(18, 10, 2, 2, outline)
            a.line(16, 12, 22, 12, 0xff783e)
            a.rect(16, 13, 3, 1, 0xc85c4a)
            if stage == 2 { return a }
            a.box(8, 15, 15, 4, coral)
            a.rect(10, 17, 3, 7, coral)
            a.rect(10, 21, 3, 1, milk)
            a.box(9, 1, 12, 6, 0x475380, outline, cut: 2)
            a.rect(10, 4, 10, 2, 0xff7654)
            a.box(7, 6, 16, 3, 0x3f4862)
            return a
        case .puddle(let phase):
            let a = Pad(30, 13, Point(15, 6))
            a.oval(15, 6, 13, 4, 0x517698)
            a.oval(15, 5, 12, 3, 0x8cbfd4)
            a.oval(6, 7, 5, 2, 0x9cccdc)
            a.rect(4, 5, 6, 1, 0xc3edff)
            a.rect(14, 8, 5, 1, 0xc3edff)
            a.oval(17, 5, 2 + phase * 2, phase / 2 + 1, 0x84b6d4, 0xdaf5ff)
            a.dot(11, 7, shine)
            a.rect(19, 4, 3, 1, shine)
            return a
        case .fall(let weather, let n):
            let a = Pad(55, 53, Point(27, 26))
            var rng = Seed(UInt64(413 + n * 31))
            for i in 0..<(weather == .storm ? 8 : 5) {
                let x = rng.int(6...48), y = rng.int(3...40)
                let c = alpha(i % 2 == 0 ? shine : 0xc6f4ff, rng.int(123...236))
                if weather == .snow {
                    a.rect(x, y, 2, 2, c)
                    if i == 0 || (i == 3 && n % 2 == 0) {
                        a.rect(x - 2, y, 5, 1, c)
                        a.rect(x, y - 2, 1, 5, c)
                        a.dot(x + 1, y + 1, c)
                        a.dot(x - 1, y - 1, c)
                    }
                } else {
                    let d = rng.int(4...9)
                    a.line(x, y, x - d / (weather == .storm ? 2 : 3), y + d, c)
                }
            }
            return a
        case .splash(let n):
            let a = Pad(22, 10, Point(11, 9))
            let height = [0, 3, 5, 2][n]
            for sign in [-1, 1] {
                a.line(11 + sign * 2, 9, 11 + sign * (4 + n), 8 - height, inkGleam)
                a.rect(11 + sign * (5 + n), 6 - height, 2, 2, shine)
            }
            a.rect(8, 8, 5, 1, shine)
            return a
        case .leaf(let n):
            let a = Pad(7, 6, Point(3, 3))
            let c: Ink = n % 2 == 0 ? 0xff9432 : 0xffce45
            a.line(1, 1, 5, 4, 0xb44a3a)
            a.line(0, 1, 4, 3, c)
            a.rect(2, 1, 2, 2, c)
            return a
        case .lightning:
            let a = Pad(42, 80, Point(12, 0))
            let path = [Point(18, 0), Point(6, 28), Point(17, 23), Point(8, 42), Point(12, 40), Point(2, 79)]
            for i in [-2, -1, 2, 1, 0] {
                a.path(path.map { $0.offset(i, 0) }, i == 0 ? shine : (abs(i) == 1 ? 0xeefaff : 0x988bee))
            }
            a.path([Point(9, 26), Point(21, 34), Point(18, 44), Point(33, 55)], inkGleam)
            return a
        case .scarf(let n):
            let a = Pad(18, 10, Point(9, 3))
            let c: Ink = [coral, lemon, 0x49d9c3, 0xe9648a][n % 4]
            a.box(3, 1, 11, 4, c)
            a.rect(4, 2, 7, 1, mix(c, milk, 0.3))
            a.rect(4, 4, 3, 5, c)
            a.rect(4, 7, 3, 1, milk)
            return a
        case .tracks:
            let a = Pad(17, 9, Point(8, 4))
            for i in 0..<3 {
                a.rect(i * 6, i * 2 + (i % 2) * 3, 3, 2, 0xadcad8)
                a.rect(i * 6, i * 2 + (i % 2) * 3, 3, 1, 0xe8fbff)
            }
            return a
        }
    }
}

extension Pad {
    /// Tuck a jagged ridge of snow along the actual silhouettes, keeping signs readable.
    func dustSnow(on graphic: Graphic, source: Pad, light: Sunlight) {
        let white = light.map(0xf9ffff, actor: false), shade = light.map(0xabcfe0, actor: false)
        switch graphic {
        case .terrain:
            for i in pixels.indices {
                let c = source.pixels[i] & 0xffffff
                let (r, g, b) = channels(c)
                if g > r + 17 && g > b + 24 && g > 120 {
                    pixels[i] = g > 180 ? white : shade
                }
            }
        case .set(.landmark), .screen, .studio, .district(.housing), .district(.port), .set(.prop(.bench)):
            for x in 0..<w {
                for y in 0..<h where source.at(x, y) >> 24 > 230 {
                    if source.at(x, y + 4) >> 24 > 230 && source.at(x - 2, y + 2) >> 24 > 230
                        && source.at(x + 2, y + 2) >> 24 > 230
                    {
                        let d = 2 + (x * 7 / 19) % 3
                        rect(x, y, 1, d, white)
                        rect(x, y + d, 1, x % 13 == 0 ? 3 : 1, shade)
                    }
                    break
                }
            }
        default: break
        }
    }
}
