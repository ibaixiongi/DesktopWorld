import WorldCore

enum Plant: Int, CaseIterable {
    case cherry, maple, lemon, oak, fir, pine, cypress, shrub, azalea, reed, vine, planter
    var shadow: (Int, Int) {
        switch self {
        case .cherry: return (35, 12)
        case .oak, .maple, .lemon: return (16, 7)
        case .pine, .fir, .cypress: return (10, 4)
        case .vine, .reed: return (2, 1)
        default: return (9, 3)
        }
    }
    var tones: [Ink] {
        switch self {
        case .cherry: return [0x743963, 0xbb4d75, 0xeb6691, 0xff97ac, 0xffc4c0, 0xffead2]
        case .lemon: return [0x30594e, 0x508845, 0x81b94b, 0xb8d944, 0xd9eb69, 0xfff391]
        case .maple: return [0x7c3e4d, 0xbc5251, 0xec703f, 0xff9642, 0xffcb56, 0xffec84]
        case .pine, .fir: return [0x233e4c, 0x236659, 0x228976, 0x42b778, 0x8ad36a, 0xb8ed83]
        case .oak, .vine, .shrub, .planter: return [0x24474a, 0x2d7153, 0x319750, 0x65bf56, 0x9bdc59, 0xd4f372]
        default: return [0x25504b, 0x32865c, 0x55a853, 0x91d456, 0xbfe96c, 0xe0f987]
        }
    }
}

enum Flora {
    static func draw(_ type: Plant, seed: Int, season: Season = .spring) -> Pad {
        let a = Pad(type == .cherry ? 88 : 48, type == .cherry ? 86 : 60)
        a.anchor = Point(a.w / 2, a.h - (type == .vine ? 25 : 5))
        let b = a.anchor
        var rng = Seed(UInt64(973 * type.rawValue + seed * 41 + 2707))
        let c: [Ink]
        switch season {
        case .summer: c = type == .cherry ? [0x22514c, 0x2d7c67, 0x33a765, 0x59c76b, 0x87dc60, 0xc1ed74] : type.tones
        case .autumn:
            if [.pine, .cypress, .fir].contains(type) {
                c = type.tones
            } else {
                c =
                    seed % 2 == 1 || type == .cherry
                    ? Plant.maple.tones : [0x7b4841, 0xad6146, 0xd68f3d, 0xffad32, 0xffce5d, 0xffed75]
            }
        case .winter: c = [0x243e61, 0x366a7c, 0x51919e, 0x92cad4, 0xcee6ed, 0xfcfff5]
        default: c = type.tones
        }
        func foliage(_ p: Point, _ rx: Int, _ ry: Int, light level: Int) {
            // Clumps have an uneven silhouette. Lower leaves share the shadow of
            // the branch above, but the upper left tips catch the sun.
            let v = max(2, min(4, level))
            a.oval(p.x, p.y, rx, ry, c[v - 2])
            a.oval(p.x - 1, p.y - ry / 5, rx - 1, ry * 4 / 5, c[v - 1])
            a.oval(p.x - rx / 5, p.y - ry / 3, rx * 3 / 4, ry * 2 / 3, c[v])
            for _ in 0..<(rx * ry / 4 + 4) {
                let dx = rng.int(-rx...rx), dy = rng.int(-ry...ry)
                let d = dx * dx * ry * ry + dy * dy * rx * rx
                if d > rx * rx * ry * ry { continue }
                let i = (dx + dy < -ry / 2 ? v : (dy > ry / 3 ? v - 2 : v - 1))
                let tone = min(5, max(1, i + rng.int(0...1)))
                let x = p.x + dx, y = p.y + dy
                a.rect(x, y, rng.int(1...3), rng.int(1...2), c[tone])
                if rng.int(1...3) == 1 { a.dot(x - 1, y + 1, c[tone]) }
            }
            for _ in 0...rx / 2 {
                let x = rng.int(-rx + 1...0), y = rng.int(-ry + 1...0)
                if x * x * ry * ry + y * y * rx * rx > rx * rx * ry * ry { continue }
                a.rect(p.x + x, p.y + y, 2, 1, c[min(v + 1, 5)])
            }
        }
        func branch(_ from: Point, _ to: Point, _ thick: Int) {
            for i in 0..<thick {
                let tone: Ink = i == 0 ? 0xac6451 : (i == 1 ? 0xd68553 : 0x703e45)
                a.line(from.offset(i, 0), to.offset(i, 0), tone)
            }
        }
        switch type {
        case .cherry:
            branch(b.offset(-3, 0), b.offset(-4, -23), 7)
            branch(b.offset(-2, -5), b.offset(8, -34), 5)
            branch(b.offset(-7, 0), b.offset(-1, -6), 4)
            branch(b.offset(4, 0), b.offset(1, -7), 4)
            branch(b.offset(-3, -15), b.offset(-19, -31), 4)
            branch(b.offset(-1, -17), b.offset(23, -30), 4)
            branch(b.offset(14, -24), b.offset(16, -35), 3)
            let lobes = [
                (-22, -32, 12, 9, 2), (20, -33, 15, 10, 2), (-1, -35, 19, 10, 3),
                (-23, -42, 14, 10, 3), (24, -41, 12, 9, 3), (9, -49, 19, 12, 3),
                (-11, -50, 16, 10, 4), (-4, -57, 12, 8, 4), (-5, -38, 13, 10, 3),
                (13, -38, 10, 8, 4), (-21, -35, 8, 7, 4),
            ]
            for (x, y, w, h, l) in lobes { foliage(b.offset(x, y + 4), w, h, light: l) }
            for i in [-24, -13, 6, 22] {
                let from = b.offset(i, -25)
                let n = rng.int(2...8)
                a.rect(from.x, from.y, 1, n, 0x7e4555)
                a.box(from.x - 2, from.y + n, 5, 6, coral, 0x7f334c)
                a.rect(from.x - 1, from.y + n + 1, 2, 4, inkLight)
            }
        case .oak, .lemon, .maple:
            let j = rng.int(-2...1)
            branch(b.offset(-1, 0), b.offset(-2, -17), 4)
            branch(b.offset(-1, -5), b.offset(6, -14), 2)
            branch(b.offset(0, -9), b.offset(-8, -15), 2)
            foliage(b.offset(0, -18 + j), 13, 9, light: 2)
            foliage(b.offset(8, -21 + j), 9, 8, light: 3)
            foliage(b.offset(-9, -21 + j), 8, 8, light: 3)
            foliage(b.offset(2, -28 + j), 11, 9, light: 4)
            foliage(b.offset(-5, -21 + j), 7, 6, light: 4)
            if type == .lemon {
                for (x, y) in [(5, -30), (-10, -23), (-6, -19), (10, -22), (2, -17)] {
                    a.oval(b.x + x, b.y + y, 1, 1, 0xff9448)
                    a.dot(b.x + x, b.y + y - 1, 0xffed75)
                }
            }
        case .fir, .pine:
            let h = (type == .fir ? 22 : 34) + rng.int(-2...2)
            branch(b.offset(-1, 0), b.offset(-1, -11), 3)
            for k in 0...3 {
                let w = h / 3 - k
                let p = b.offset(0, -6 - k * h / 5)
                a.poly([p.offset(-w, -2), p.offset(0, -h / 2), p.offset(w, -2), p.offset(0, 1)], c[1])
                a.poly([p.offset(-w, -3), p.offset(0, -h / 2), p.offset(2, -2), p.offset(-4, -1)], c[2])
                a.poly([p.offset(-w, -3), p.offset(0, -h / 2), p.offset(-2, -6)], c[3])
                for _ in 0...w {
                    let x = rng.int(-w...w)
                    a.rect(p.x + x, p.y - rng.int(1...4), 2, rng.int(1...4), c[x < 0 ? 3 : 2])
                }
                a.rect(p.x - 2, p.y - h / 2 + 2, 2, 2, c[4])
            }
        case .cypress:
            branch(b.offset(-1, 0), b.offset(-1, -13), 3)
            foliage(b.offset(0, -14), 7, 12, light: 3)
            foliage(b.offset(0, -23), 5, 9, light: 4)
        case .azalea, .shrub, .planter:
            let pos = b.offset(0, type == .planter ? -6 : -3)
            if type == .planter { a.block(b, 10, 8, 6, .ivory) }
            foliage(pos.offset(-5, -1), 5, 4, light: 3)
            foliage(pos.offset(4, -2), 6, 5, light: 4)
            foliage(pos.offset(-1, -4), 5, 4, light: 3)
            if type != .shrub {
                for _ in 0..<10 {
                    let x = rng.int(-8...8), y = rng.int(-7...0)
                    a.rect(pos.x + x, pos.y + y, 2, 2, rng.pick([coral, milk, 0xff76a1, lemon]))
                }
            }
        case .vine:
            foliage(b.offset(0, -2), 9, 4, light: 3)
            for i in stride(from: -7, through: 7, by: 3) {
                let h = rng.int(4...17)
                a.rect(b.x + i, b.y, 1, h, c[2])
                for j in 0...h / 3 {
                    a.rect(b.x + i - 1 + j % 2, b.y + 3 * j, 2, 2, c[rng.int(2...4)])
                }
            }
        case .reed:
            for _ in 0..<12 {
                let j = rng.int(-5...5), h = rng.int(4...10)
                a.line(b.offset(j / 2, 0), b.offset(j, -h), c[rng.int(2...4)])
                if h > 7 { a.rect(b.x + j, b.y - h, 1, 4, 0xd47b41) }
            }
        }
        a.bordered(type == .cherry ? 0x793c5a : c[0])
        return a
    }
}
