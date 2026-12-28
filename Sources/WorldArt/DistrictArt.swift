import Foundation
import WorldCore

enum DistrictArt: Hashable {
    case housing, window(Int, Bool), turbine, rotor(Int), cable, cabin
    case port, ferry, park, wheel(Int), airship(Int)

    func draw() -> Pad {
        switch self {
        case .housing: return Self.houses()
        case .window(let id, let peek): return Self.window(id, peek)
        case .turbine: return Self.windFarm()
        case .rotor(let t): return Self.blades(t)
        case .cable: return Self.skyLine()
        case .cabin: return Self.gondola()
        case .port: return Self.harbour()
        case .ferry: return Self.ferryBoat()
        case .park: return Self.funfair()
        case .wheel(let n): return Self.ferris(n)
        case .airship(let n): return Self.zeppelin(n)
        }
    }

    // Compact circuit-board satellites share the chamfered rim of the city.
    static func island(_ a: Pad, _ b: Point, _ w: Int, _ d: Int, grass: Ink = 0x94cb72) {
        let (l, r) = a.block(b.offset(0, 12), w, d, 11, Paint(0x647991, 0x3d5770, 0x314363))
        for (f, n) in [(l, w), (r, d)] {
            f.rect(2, 1, n - 3, 1, 0x172a46)
            f.rect(2, 8, n - 3, 1, 0x627796)
            for j in stride(from: 3, to: n - 8, by: 13) {
                f.box(j, 3, 9, 5, 0x1f314d)
                for i in [0, 1, 2] { f.rect(j + 1 + i * 3, 4, 1, 2, i == 1 ? inkSign : 0x6983a0) }
            }
        }
        a.block(b.offset(0, 3), w, d, 3, Paint(grass, 0x6aa858, 0x3b8671))
        a.roof(b.offset(0, -1), w - 2, d - 2, grass, 0xcdea87)
        for i in [6, w / 2, w - 10] {
            let p = b.offset(-i, -i / 2)
            a.rect(p.x, p.y, 2, 9, 0x337864)
            a.rect(p.x - 1, p.y + 2, 4, 2, 0x8bc84f)
            a.rect(p.x, p.y + 6, 3, 2, 0x4ea652)
        }
        a.wire(b.offset(-w + 6, -w / 2 + 14), b.offset(-7, 9), 13, outline)
        a.wire(b.offset(7, 8), b.offset(d - 7, 13 - d / 2), 13, 0x395771)
    }

    static func bridge(_ a: Pad, _ p: Point, _ q: Point, width: Int = 5) {
        let dx = q.x - p.x, dy = q.y - p.y
        let d = max(abs(dx), abs(dy))
        guard d > 0 else { return }
        let shift = Point(-dy * width / d, dx * width / d)
        let p1 = p - shift, q1 = q - shift, p2 = p + shift, q2 = q + shift
        a.poly([p1, q1, q2, p2], 0xeac184, outline)
        for i in stride(from: 1, to: d, by: 4) {
            let c = p.lerp(to: q, Double(i) / Double(d))
            a.line(c - shift, c + shift, 0x966a59)
        }
        for (u, v) in [(p1, q1), (p2, q2)] {
            a.line(u, v, outline)
            a.line(u.offset(0, 1), v.offset(0, 1), 0x734b52)
            for i in stride(from: 0, through: d, by: 10) {
                let post = u.lerp(to: v, Double(i) / Double(d))
                a.rect(post.x - 1, post.y - 7, 3, 9, outline)
                a.rect(post.x, post.y - 7, 1, 8, 0xf7aa5a)
            }
            a.line(u.offset(0, -6), v.offset(0, -6), 0x574557)
            a.line(u.offset(0, -7), v.offset(0, -7), 0xffdc93)
        }
    }

    private static func houses() -> Pad {
        let a = Pad(180, 170)
        bridge(a, Stop.coralHouse.point, Stop.homeGate.point, width: 6)
        island(a, Point(65, 127), 39, 95)
        a.roof(Point(68, 124), 12, 86, 0xf0cb89, 0xba8868)
        let roofPaint: [Paint] = [.rust, .teal, .butter]
        let siding: [Paint] = [.ivory, Paint(0xeffdce, 0xbceadb, 0x6eb8ad), Paint(0xffe1aa, 0xffc082, 0xcb7470)]
        for k in (0...2).reversed() {
            let base = Residence.base(k)
            let (l, r) = a.block(base, 19, 26, 35, siding[k])
            for i in [3, 14, 27] {
                r.rect(1, i, 25, 1, mix(siding[k].right, outline, 0.25))
                l.rect(1, i, 17, 1, mix(siding[k].left, outline, 0.15))
            }
            for i in [0, 1] {
                for j in [0, 1] {
                    let u = 3 + 12 * j, v = 4 + 13 * i
                    r.window(u, v, 9, 9, lit: true, sill: milk)
                    r.rect(u - 1, v - 1, 11, 2, roofPaint[k].left)
                    r.rect(u, v + 8, 9, 1, 0xffdda0)
                    r.rect(u + 2, v + 7, 2, 2, 0x4c9959)
                    r.dot(u + 3, v + 6, coral)
                }
            }
            l.box(5, 17, 10, 18, 0x824351)
            l.rect(6, 18, 7, 16, roofPaint[k].right)
            l.window(6, 19, 7, 6, frame: false)
            l.rect(11, 28, 2, 1, lemon)
            l.box(3, 15, 14, 3, roofPaint[k].left)
            l.box(5, 4, 10, 8, inkGlass)
            l.rect(10, 4, 1, 8, outline)
            for x in [1, 16] { l.rect(x, 19, 2, 4, inkLight) }
            let top = base.offset(0, -34)
            for j in 0..<8 {
                let p = top.offset(0, -2 * j)
                let c = roofPaint[k]
                let (e, f) = a.block(p, 21 - j, 27 - j, 2, c, edge: j == 0 ? outline : c.right)
                if j % 2 == 0 {
                    for x in stride(from: 1, to: 18 - j, by: 4) { e.dot(x, 1, c.top) }
                    for x in stride(from: 2, to: 26 - j, by: 4) { f.rect(x, 0, 1, 2, c.left) }
                }
            }
            a.roof(top.offset(0, -16), 14, 20, roofPaint[k].top, outline)
            let chimney = top.offset(7, -22)
            a.block(chimney, 4, 4, 8, .rust)
            a.block(chimney.offset(0, -7), 5, 5, 2, .ivory)
            a.block(base.offset(-8, -36), 6, 6, 7, .ivory)
            a.box(base.x - 12, base.y - 45, 5, 5, inkGlass)
        }
        for (x, y) in [(36, 106), (55, 108), (82, 113), (106, 102), (139, 84)] {
            a.rect(x, y - 12, 2, 12, 0x825053)
            for j in 0...2 {
                a.oval(x, y - 7 - 4 * j, 6 - j, 5, 0x439255, 0x275752)
                a.oval(x - 1, y - 8 - 4 * j, 4 - j, 3, 0x9bcd53)
            }
        }
        a.wire(Point(41, 88), Point(77, 109), 4, outline, bulbs: true)
        a.box(56, 105, 8, 9, coral)
        a.rect(58, 107, 4, 2, milk)
        return a
    }

    private static func window(_ id: Int, _ peek: Bool) -> Pad {
        let a = Pad(11, 14, Point(5, 6))
        let side = Face(a, Point(1, 4), slope: -1)
        side.rect(1, 0, 7, 6, inkLight)
        let colors = Citizens.outfits[id]
        side.rect(1, 3, 6, 4, colors.hair)
        side.rect(2, 4, 5, 3, colors.skin)
        if peek {
            side.dot(3, 5, outline)
            side.dot(5, 5, outline)
            side.rect(2, 7, 5, 1, colors.shirt.left)
            side.rect(7, 3, 1, 3, colors.skin)
        } else {
            side.rect(2, 5, 4, 1, outline)
        }
        return a
    }

    private static func windFarm() -> Pad {
        let a = Pad(120, 159, Point(67, 107)), b = a.anchor
        bridge(a, b.offset(-21, -10), b.offset(-50, 48))
        island(a, b, 43, 39)
        for dx in [0, 12] {
            let q = b.offset(-23 + dx, -17 - dx / 2)
            a.block(q, 10, 6, 4, .steel)
            let (l, _) = a.block(q.offset(0, -4), 10, 5, 8, .blue)
            l.rect(1, 1, 8, 6, 0x33588c)
            l.rect(1, 4, 8, 1, 0x80cef2)
            l.rect(5, 1, 1, 6, inkGleam)
        }
        let p = b.offset(3, -16)
        a.poly([p.offset(-6, 0), p.offset(-2, -49), p.offset(3, -49), p.offset(6, 0)], milk, outline)
        a.line(p.offset(2, -47), p.offset(4, -1), 0xb6989e)
        a.rect(p.x - 4, p.y - 8, 9, 4, 0xf2624c)
        a.block(p.offset(4, -45), 7, 10, 9, .ivory)
        a.rect(p.x + 4, p.y - 63, 2, 8, outline)
        a.oval(p.x + 5, p.y - 63, 2, 2, coral)
        a.block(b.offset(19, -16), 8, 8, 9, .teal)
        a.box(b.x + 13, b.y - 25, 7, 6, inkSign)
        for i in 0..<8 {
            let x = b.x - 21 + i * 4, y = b.y - 12 + min(i, 4)
            a.rect(x, y, 2, 3, 0x388553)
            a.oval(x, y - 1, 1, 1, i % 2 == 0 ? lemon : milk)
        }
        return a
    }

    private static func blades(_ n: Int) -> Pad {
        let a = Pad(61, 61, Point(30, 30)), p = a.anchor
        for i in 0..<3 {
            let angle = (Double(n) / 36 + Double(i) / 3) * Double.pi * 2
            func tip(_ length: Double, _ offset: Double) -> Point {
                p.offset(
                    Int((cos(angle) * length - sin(angle) * offset).rounded()),
                    Int((sin(angle) * length + cos(angle) * offset).rounded()))
            }
            a.poly([tip(1, -1), tip(11, -3), tip(27, 0), tip(26, 2), tip(8, 2)], milk, outline)
            a.line(tip(4, 1), tip(22, 1), 0xf8ad78)
            a.line(tip(21, -1), tip(21, 2), coral)
            a.line(tip(22, -1), tip(22, 2), coral)
        }
        a.oval(p.x, p.y, 4, 4, 0xff663e, outline)
        a.oval(p.x - 1, p.y - 1, 2, 2, lemon)
        return a
    }
    private static func skyLine() -> Pad {
        let a = Pad(240, 98)
        for x in [126, 224] {
            let y = x == 126 ? 38 : 34
            a.rect(x - 2, y - 6, 5, 39, outline)
            a.rect(x - 1, y - 5, 2, 38, 0x62819d)
            a.box(x - 6, y - 3, 13, 5, 0xacbdc6)
            a.box(x - 2, y - 9, 5, 6, coral)
            a.rect(x - 1, y - 8, 3, 2, inkLight)
        }
        a.wire(Point(126, 37), Point(224, 33), 5)
        a.wire(Point(126, 40), Point(224, 36), 5, 0x486083)
        return a
    }
    private static func gondola() -> Pad {
        let a = Pad(28, 31, Point(14, 1))
        a.box(10, 0, 9, 4, 0x506483)
        a.rect(13, 4, 3, 7, outline)
        a.box(3, 8, 23, 17, 0xc03346, outline, cut: 4)
        a.box(4, 9, 21, 13, 0xff7456, 0xad4143, cut: 3)
        for i in 0..<3 {
            a.box(6 + i * 6, 11, 5, 7, inkGlass)
            a.rect(7 + i * 6, 12, 3, 2, 0xc6ffff)
        }
        a.rect(5, 20, 18, 2, milk)
        a.rect(9, 23, 10, 1, lemon)
        return a
    }
}
