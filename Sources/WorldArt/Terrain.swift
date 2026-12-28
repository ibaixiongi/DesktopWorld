import Foundation
import WorldCore

enum Terrain {
    private static let moss: Ink = 0x69b867
    private static let lawn: Ink = 0xa4d86d
    private static let street: Ink = 0x65738a
    static func create() -> Pad {
        let a = Pad(Map.width, Map.height)
        var rng = Seed(22)
        // The island is clipped at the four corners. Each visible side exposes
        // a section of the computer's bus, with sockets, plugs and solder traces.
        for x in 16...560 {
            let d = abs(x - 288)
            let y = 338 - max(0, (d - 16 + 1) / 2)
            let sunny = x <= 272
            let mid = (272...304).contains(x)
            let colors: [Ink] = [
                outline, sunny ? 0xbcf077 : 0x74bc61, sunny ? 0x71c164 : 0x428d58,
                0x305769, sunny ? 0x54788d : 0x3d536f, outline, sunny ? 0x334661 : 0x233150,
                sunny ? 0x2a3b5c : 0x212943, sunny ? 0x44808c : 0x356077, deep,
                sunny ? 0x4c5e80 : 0x303b5a, deep,
            ]
            let stripes = [0, 1, 2, 4, 5, 7, 9, 14, 21, 22, 24, 27, 29]
            for i in colors.indices {
                a.rect(
                    x, y + stripes[i], 1, stripes[i + 1] - stripes[i],
                    mid ? mix(colors[i], 0x436084, 0.23) : colors[i])
            }
            if rng.int(1...5) == 1 { a.rect(x, y + 1, 1, rng.int(1...4), moss) }
            if x % 4 == 2 && !mid && (d % 96) < 54 {
                a.rect(x, y + 23, 2, 4, 0xd37342)
                a.rect(x, y + 23, 1, 3, 0xffcc58)
            }
        }
        for sign in [-1, 1] {
            let face = Face(a, Point(sign == 1 ? 304 : 16, sign == 1 ? 338 : 210), slope: -sign)
            for start in [3, 67, 151, 211] {
                for k in 0..<3 {
                    let x = start + k * 3
                    let c: Ink = k == 0 ? 0x66c9b1 : 0x3c8289
                    face.rect(x, 11 + k * 3, 9, 1, c)
                    face.line(x + 8, 11 + k * 3, x + 12, 15 + k * 3, c)
                    face.rect(x + 12, 15 + k * 3, 9, 1, c)
                    face.rect(x + 20, 14 + k * 3, 2, 2, 0x8bdfb3)
                }
            }
            for x in [32, 126, 184, 239] {
                face.box(x, 8, 17, 14, 0x222941)
                face.box(x + 2, 9, 13, 11, 0x485c78, 0x789db3)
                for k in 0..<3 { face.rect(x + 4 + k * 3, 11, 2, 7, deep) }
            }
            for x in [52, 92, 204] {
                face.box(x, 9, 12, 11, deep)
                face.rect(x + 1, 10, 10, 2, 0x15223d)
                face.rect(x + 2, 12, 8, 4, 0x455471)
                face.rect(x + 3, 12, 6, 2, 0x9cb6c8)
                face.rect(x + 2, 17, 3, 1, inkSign)
                face.rect(x + 7, 17, 3, 1, coral)
            }
            for x in [27, 107, 145, 234] {
                face.rect(x, 10, 3, 9, 0x181d38)
                face.rect(x + 1, 11, 1, 7, 0xffb14e)
            }
            for x in [8, 92, 168] {
                let end = x == 92 ? 40 : 29
                let start = face.p(x, 18), stop = face.p(x + end, 18)
                for i in 0...3 {
                    a.wire(
                        start.offset(0, i), stop.offset(0, i), x == 8 ? 22 : 16, i == 1 ? (x == 8 ? 0xef785e : 0x4aa5a7) : deep)
                }
                for p in [start, stop] { a.box(p.x - 2, p.y - 3, 5, 6, 0x8093a3) }
            }
        }
        a.box(273, 345, 31, 15, 0x536984, deep)
        a.box(275, 347, 27, 10, 0x1d253e)
        for x in stride(from: 278, through: 299, by: 4) {
            a.rect(x, 350, 2, 4, x == 278 ? coral : inkSign)
        }
        a.rect(16, 194, 1, 44, outline)
        a.rect(560, 194, 1, 44, outline)
        for y in 66...338 {
            for x in 16...560 {
                let u = 2 * (y - 58) + (x - 288), v = 2 * (y - 58) - (x - 288)
                if u < 0 || v < 0 || u > 576 || v > 576 { continue }
                let c = surface(u, v, noise: rng.int(0...127))
                a.dot(x, y, c)
            }
        }
        a.path([Point(16, 210), Point(16, 194), Point(272, 66), Point(304, 66), Point(560, 194), Point(560, 210)], outline)
        pond(a)
        // Small, deliberately irregular wildflower clusters at the grassy verges.
        for _ in 0..<820 {
            let p = Map.project(rng.int(2...286), rng.int(2...286))
            guard (a.at(p.x, p.y) & 0xffffff) == lawn else { continue }
            let c = rng.pick([0x76bb5d, 0xcce86f, 0x8ace62, 0x88c65c, 0xd7ea79] as [Ink])
            a.rect(p.x, p.y, 2, 1, c)
            a.dot(p.offset(-1, -1), c)
            if rng.int(0...5) == 1 {
                a.dot(p.x, p.y - 1, 0x558e58)
                a.rect(p.x - 1, p.y - 2, 2, 1, rng.pick([milk, lemon, coral]))
            }
        }
        for (u, v) in [(96, 31), (192, 240), (61, 192), (143, 96), (235, 192)] {
            let p = Map.project(u, v)
            a.oval(p.x, p.y, 5, 2, 0x516079, 0x8993a3)
            for i in -1...1 { a.dot(p.x + 2 * i, p.y, outline) }
        }
        return a
    }

    private static func surface(_ uu: Int, _ vv: Int, noise: Int) -> Ink {
        let u = uu / 2, v = vv / 2
        let du = min(abs(uu - 192), abs(uu - 384)), dv = min(abs(vv - 192), abs(vv - 384))
        let near = min(du, dv), far = max(du, dv)
        let along = du <= dv ? v : u
        if near < 24 {
            if far > 28 {
                if near > 20 { return (du <= dv ? uu : vv) % 192 < 96 ? 0x555f78 : 0x475574 }
                if far >= 34 && far <= 45 && near < 19 && (near + 2) % 6 < 4 { return 0xe9e4ce }
                if far >= 50 && near < 2 && along % 14 < 7 { return 0xffd97d }
                if along < 3 || along > 285 { return near % 8 < 4 ? 0xffc259 : 0x334361 }
            }
            if noise < 2 { return 0x76839c }
            if noise == 3 { return 0x5c6981 }
            return street
        }
        if near < 28 {
            if near == 24 { return 0x4c5269 }
            if along % 10 == 0 { return 0xb39280 }
            return near == 25 ? 0xeecea2 : 0xfff2c7
        }
        if near < 40 {
            if near == 28 { return 0xc09e8c }
            if along % 8 == 3 { return 0xddb891 }
            return 0xffdfad
        }
        let grid = (u / 96, v / 96)
        let border = min(min(u, v), min(288 - u, 288 - v))
        if border < 3 { return border == 0 ? 0x447958 : 0x75bc5d }
        if border < 8 || near < 43 { return lawn }
        if grid == (1, 2) || grid == (2, 2) {
            if (u < 163 && v >= 232 && v <= 242) || (u > 256 && u < 268 && v < 243) {
                return noise < 6 ? 0xf4c178 : 0xffdd90
            }
            if u % 16 == 0 && v % 16 == 0 { return 0xbce36f }
            return lawn
        }
        if grid == (1, 1) {
            let d = (u - 144) * (u - 144) + (v - 144) * (v - 144)
            if d > 992 { return lawn }
            if d > 880 { return 0xf0ad75 }
            if d > 824 { return milk }
            if d < 490 && d > 448 { return 0xe2a77b }
        }
        if grid == (1, 0) || grid == (0, 1) || grid == (2, 0) {
            if (u % 12 == 0 || v % 12 == 0) && noise > 16 { return 0xa7acaa }
            return noise < 6 ? 0xdad9be : 0xc8cbbb
        }
        if noise < 3 { return 0xf9d38f }
        if u % 8 == 0 || v % 8 == 0 { return 0xe9ba84 }
        return (u / 8 + v / 8) % 2 == 0 ? 0xffdf9e : 0xffe5ab
    }

    private static func pond(_ a: Pad) {
        var seed = Seed(49)
        for y in 265...338 {
            for x in 204...376 {
                let u = (y - 58) + (x - 288) / 2
                let v = (y - 58) - (x - 288) / 2
                let dx = Double(x - 286) / 51.0, dy = Double(y - 299) / 20.0
                let d = (dx * dx + dy * dy).squareRoot() + sin(Double(x + y) * 0.17) * 0.035
                if v > 288 || u > 288 { continue }
                let stream = u > 243 && v >= 244 && v <= 266
                if !stream && d > 1.09 { continue }
                let n = seed.int(0...63)
                var c: Ink = 0x3ec8d2
                if !stream && d > 1.02 {
                    c = 0x72ae5a
                } else if !stream && d > 0.94 {
                    c = 0x448464
                } else if !stream && d > 0.85 {
                    c = 0x2f92a3
                } else if d < 0.54 {
                    c = 0x329fc6
                } else if d < 0.74 {
                    c = 0x32b4ce
                } else if n < 10 {
                    c = 0x67e3cf
                }
                if stream && (v >= 264 || v <= 246) && d > 0.87 { c = 0x348da1 }
                a.dot(x, y, c)
            }
        }
        for (x, y) in [(254, 300), (261, 302), (316, 296), (309, 293), (277, 313), (283, 311)] {
            a.oval(x, y + 1, 4, 2, 0x248a82)
            a.oval(x, y, 4, 2, 0x79be54)
            a.rect(x - 3, y - 1, 3, 1, 0xc7e965)
            if x % 2 == 1 {
                a.rect(x - 1, y - 2, 3, 2, 0xf97ca5)
                a.dot(x, y - 3, milk)
            }
        }
        for _ in 0..<40 {
            let x = seed.int(244...325), y = seed.int(283...319)
            let t = a.at(x, y) & 0xffffff
            if [0x329fc6, 0x32b4ce, 0x3ec8d2].contains(t) {
                a.rect(x, y, seed.int(2...6), 1, 0x74dfdc)
            }
        }
    }
}
