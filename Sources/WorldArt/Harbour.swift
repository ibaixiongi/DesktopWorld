import Foundation
import WorldCore

extension DistrictArt {
    static func harbour() -> Pad {
        let a = Pad(154, 154, Point(75, 119)), b = a.anchor
        bridge(a, b.offset(-46, -28), b.offset(-53, -84))
        island(a, b, 61, 65, grass: 0x37bfc5)
        var seed = Seed(551)
        for _ in 0..<38 {
            let u = seed.int(3...54), v = seed.int(3...52)
            a.rect(b.x + v - u, b.y - (u + v) / 2, seed.int(2...7), 1, seed.int(0...1) == 0 ? inkGleam : 0x269cb6)
        }
        let start = b.offset(-8, -10)
        a.block(start, 49, 17, 5, .timber)
        for i in stride(from: 1, to: 49, by: 5) {
            a.line(start.offset(-i, -5 - i / 2), start.offset(17 - i, -14 - i / 2), 0xcd8654)
        }
        a.block(start.offset(-33, -16), 12, 34, 5, .timber)
        for i in stride(from: 2, to: 33, by: 5) {
            a.line(start.offset(-33 + i, -21 - i / 2), start.offset(-45 + i, -27 - i / 2), 0xcd8654)
        }
        for p in [start, start.offset(-49, -24), start.offset(16, -8), start.offset(1, -33)] {
            a.block(p, 3, 3, 10, .timber)
            a.oval(p.x, p.y - 11, 2, 1, milk)
        }
        let base = b.offset(-19, -32)
        a.oval(base.x, base.y, 16, 7, 0x687b89, outline)
        for j in 0..<5 {
            let r = 12 - j
            let x = base.x, y = base.y - 9 * j
            let light: Ink = j % 2 == 0 ? 0xf25542 : milk
            let dark: Ink = j % 2 == 0 ? 0xa53046 : 0xc2adb0
            a.oval(x, y, r, 4, dark, outline)
            a.rect(x - r, y - 9, 2 * r + 1, 10, outline)
            a.rect(x - r + 1, y - 10, 2 * r - 1, 11, dark)
            a.rect(x - r + 1, y - 10, r + 2, 12, light)
            a.rect(x - r + 2, y - 9, 2, 9, mix(light, milk, 0.55))
            if j % 2 == 0 { a.box(x - 4, y - 6, 5, 6, inkGlass, outline, cut: 2) }
        }
        let x = base.x, y = base.y - 47
        a.oval(x, y, 14, 5, 0x415173, outline)
        a.rect(x - 10, y - 12, 21, 13, outline)
        for dx in [-9, -3, 3] {
            a.rect(x + dx, y - 11, 5, 11, inkLight)
            a.rect(x + dx, y - 10, 2, 8, shine)
        }
        for i in -3...3 { a.rect(x + 4 * i, y - 6, 1, 8, outline) }
        a.rect(x - 13, y - 6, 27, 1, outline)
        a.poly([Point(x - 14, y - 12), Point(x, y - 23), Point(x + 14, y - 12)], 0xf0583f, outline)
        a.line(x - 10, y - 13, x, y - 21, 0xffba64)
        a.rect(x, y - 30, 1, 9, outline)
        a.rect(x + 1, y - 29, 7, 4, coral)
        a.crate(start.offset(-4, -9), 7, bright: true)
        a.crate(start.offset(-15, -14), 8)
        a.crate(start.offset(-11, -18), 6)
        return a
    }
    static func ferryBoat() -> Pad {
        let a = Pad(46, 45, Point(23, 36)), b = a.anchor
        a.oval(23, 36, 20, 5, 0x8eeaeb)
        a.poly(
            [b.offset(-19, -7), b.offset(6, 0), b.offset(20, -9), b.offset(13, -1), b.offset(4, 3), b.offset(-14, -1)],
            0xd7433c, outline)
        a.poly([b.offset(-19, -7), b.offset(-7, -12), b.offset(20, -9), b.offset(6, 0)], 0xffcf75, outline)
        a.block(b.offset(1, -5), 11, 6, 8, .ivory)
        a.box(15, 18, 5, 6, inkGlass)
        a.box(21, 20, 4, 6, inkGlass)
        a.block(b.offset(2, -12), 14, 8, 3, .rust)
        a.box(18, 8, 5, 11, 0x445271)
        a.rect(19, 11, 3, 3, coral)
        a.rect(26, 5, 1, 11, outline)
        a.rect(27, 5, 7, 4, 0x48b5ce)
        a.oval(28, 33, 4, 4, coral, outline)
        a.oval(28, 33, 2, 2, milk, 0xffbd89)
        return a
    }
    static func funfair() -> Pad {
        let a = Pad(159, 145, Point(76, 115)), b = a.anchor
        bridge(a, b.offset(17, -35), b.offset(58, -91))
        island(a, b, 60, 69)
        a.roof(b.offset(2, -5), 45, 50, 0xf3c884, 0xbf9156)
        let origin = b.offset(1, -51)
        for dir in [-1, 1] {
            for i in -2...2 {
                a.line(origin.offset(i, 0), origin.offset(i + dir * 21, 32), abs(i) == 2 ? outline : 0x4c89ac)
            }
            a.block(origin.offset(21 * dir, 35), 6, 6, 4, .ivory)
        }
        for i in [0, 1] {
            let p = b.offset(-34 + i * 70, -26)
            let (l, r) = a.block(p, 10, 11, 11, i == 0 ? .rose : .blue)
            l.window(2, 2, 6, 6, sill: milk)
            r.window(2, 2, 7, 6, sill: milk)
            for j in 0...10 {
                let n = 11 - j
                a.roof(p.offset(0, -12 - j * 2), n, n, j % 4 < 2 ? milk : (i == 0 ? coral : 0x378fc6), j == 0 ? outline : nil)
            }
            a.rect(p.x, p.y - 42, 1, 10, outline)
            a.rect(p.x + 1, p.y - 41, 7, 4, coral)
        }
        for i in stride(from: 0, to: 44, by: 6) {
            for dir in [-1, 1] {
                a.box(b.x + dir * i - 1, b.y - 9 - i / 2, 3, 6, outline)
                a.oval(b.x + dir * i, b.y - 10 - i / 2, 2, 2, i % 4 == 0 ? inkLight : coral)
            }
        }
        return a
    }
    static func ferris(_ phase: Int) -> Pad {
        let a = Pad(96, 100, Point(48, 48)), b = a.anchor
        let colors: [Ink] = [0xff6059, 0xffc034, 0x50caae, 0x7789f8, 0xee75ad, 0xff883f, 0x6fc0de, 0xc88ae9]
        func pos(_ angle: Double, _ r: Double) -> Point {
            b.offset(Int((cos(angle) * r * 0.92).rounded()), Int((sin(angle) * r + cos(angle) * 4).rounded()))
        }
        for r in [34.0, 31.0, 25.0] {
            for i in 0..<72 {
                let k = Double.pi / 36
                a.line(pos(Double(i) * k, r), pos(Double(i + 1) * k, r), r == 34 ? outline : 0xcc6657)
            }
        }
        for j in 0..<8 {
            let angle = Double(j) * Double.pi / 4 + Double(phase) * Double.pi / 32
            let p = pos(angle, 33)
            a.line(b, p, 0x5a4569)
            a.line(b.offset(1, 0), p.offset(1, 0), milk)
            let c = colors[j]
            a.box(p.x - 6, p.y + 1, 13, 12, c, outline, cut: 3)
            a.box(p.x - 4, p.y + 3, 9, 5, inkGlass)
            a.rect(p.x, p.y + 4, 1, 4, outline)
            a.rect(p.x - 4, p.y + 9, 9, 1, milk)
            a.oval(p.x, p.y, 2, 2, inkLight, outline)
            let light = pos(angle + Double.pi / 8, 32)
            a.oval(light.x, light.y, 1, 1, inkLight)
        }
        a.oval(b.x, b.y, 8, 8, coral, outline)
        a.oval(b.x, b.y, 6, 6, lemon)
        a.flatFace().pattern(
            b.x - 4, b.y - 4, ["....#...", "...###..", "########", ".######.", "..####..", ".##..##."], ["#": milk])
        return a
    }
    static func zeppelin(_ phase: Int) -> Pad {
        let a = Pad(89, 57, Point(44, 28))
        a.poly([Point(19, 22), Point(4, 5), Point(14, 4), Point(36, 17)], 0xee6346, outline)
        a.poly([Point(19, 24), Point(5, 39), Point(18, 39), Point(38, 22)], 0xd03949, outline)
        a.box(33, 30, 27, 18, 0x8c422d, outline, cut: 4)
        a.rect(35, 39, 23, 6, 0xf7b846)
        for i in 0..<3 { a.box(36 + i * 7, 38, 6, 6, inkGlass) }
        a.oval(45, 21, 37, 17, 0xb84943, outline)
        a.oval(45, 19, 36, 15, 0xff884a)
        a.oval(45, 15, 33, 10, 0xffc371)
        for x in 15..<76 {
            let d = Double(x - 45) / 37
            let r = Int(16 * sqrt(1 - d * d))
            if (x - 4 + Int(d * d * 5)) % 18 < 7 {
                a.rect(x, 21 - r, 1, 2 * r, milk)
                a.rect(x, 22 + r / 2, 1, r / 2 - 1, 0xffdfa0)
            }
        }
        a.rect(25, 10, 22, 2, shine)
        a.box(37, 14, 20, 13, milk, outline, cut: 2)
        a.line(38, 15, 47, 22, coral)
        a.line(47, 22, 55, 15, coral)
        a.rect(3, 20, 7, 3, outline)
        a.box(1, 15 + phase * 2, 4, 14 - phase * 4, 0x6794a5)
        return a
    }
}
