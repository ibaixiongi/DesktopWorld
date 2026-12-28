import Foundation
import WorldCore

extension Buildings {
    static func furnace() -> Pad {
        let a = Pad(132, 134, Point(62, 126))
        let b = a.anchor
        func chimney(_ p: Point, _ radius: Int, _ height: Int) {
            for y in stride(from: 0, through: height, by: 1) {
                let w = radius - y * 3 / height
                let stripe = ((height - y) / 9) % 2 == 0
                let paint = stripe ? Paint.rust : Paint.ivory
                a.rect(p.x - w, p.y - y, 2 * w + 1, 1, outline)
                a.rect(p.x - w + 1, p.y - y, 2 * w - 1, 1, paint.right)
                a.rect(p.x - w + 1, p.y - y, w, 1, paint.left)
                a.rect(p.x - w + 2, p.y - y, 2, 1, paint.top)
                if y % 18 == 0 { a.oval(p.x, p.y - y, w + 1, 2, 0x62546b, outline) }
            }
            let q = p.offset(0, -height)
            a.box(q.x - radius + 1, q.y, 2 * radius - 1, 4, 0x916058, outline)
            a.oval(q.x, q.y, radius - 1, 3, 0xe68b68, outline)
            a.oval(q.x, q.y, radius - 3, 1, deep)
        }
        chimney(b.offset(-7, -33), 10, 63)
        chimney(b.offset(15, -33), 9, 51)
        let tank = b.offset(45, -22)
        a.oval(tank.x, tank.y, 12, 5, 0x455272, outline)
        a.rect(tank.x - 12, tank.y - 28, 25, 28, outline)
        a.rect(tank.x - 11, tank.y - 28, 23, 28, 0x446488)
        a.rect(tank.x - 11, tank.y - 28, 14, 29, 0x589bb3)
        a.rect(tank.x - 8, tank.y - 28, 3, 29, 0x96d4d2)
        for y in [-6, -21, -29] {
            a.oval(tank.x, tank.y + y, 12, 5, y == -29 ? 0xadd6cf : 0x6694aa, outline)
            if y != -29 { a.rect(tank.x - 11, tank.y + y - 5, 23, 5, 0x6297a9) }
        }
        a.oval(tank.x, tank.y - 29, 6, 2, 0x597082)
        a.rect(tank.x - 2, tank.y - 39, 5, 11, outline)
        a.rect(tank.x - 1, tank.y - 38, 2, 9, 0xffac4b)
        a.rect(tank.x - 12, tank.y - 41, 14, 5, outline)
        a.rect(tank.x - 10, tank.y - 40, 11, 2, 0xffac4b)
        a.block(b, 44, 38, 6, .navy)
        let (f, r) = a.block(b.offset(0, -4), 44, 38, 31, Paint(0xffb570, 0xf79754, 0xbf5c45))
        for j in stride(from: 0, through: 28, by: 4) {
            for i in stride(from: 3 + (j / 4) % 2 * 3, through: 35, by: 9) {
                f.rect(i, j, 4, 1, 0xe7814d)
                r.rect(i, j, 3, 1, 0xa95547)
            }
        }
        f.rect(1, 1, 42, 3, 0xc96549)
        r.rect(1, 1, 36, 3, 0x98474a)
        f.window(4, 6, 36, 9)
        for x in stride(from: 8, through: 36, by: 5) { f.rect(x, 6, 1, 9, outline) }
        f.box(7, 18, 23, 17, outline, 0xffcc69)
        f.rect(8, 19, 21, 15, deep)
        for x in stride(from: 9, through: 26, by: 5) {
            f.rect(x, 20, 2, 3, lemon)
            f.rect(x + 1, 19, 2, 2, lemon)
            f.rect(x, 31, 3, 2, 0x9a5147)
        }
        f.box(32, 18, 7, 11, 0x586281)
        f.rect(34, 20, 3, 2, inkSign)
        f.rect(34, 24, 3, 2, coral)
        let ramp = b.offset(-28, 1)
        a.block(ramp, 18, 13, 3, .steel)
        for i in 0..<4 {
            a.line(ramp.offset(-2 + i * 3, -5 - i * 3 / 2), ramp.offset(-16 + i * 3, -12 - i * 3 / 2), 0x333751)
        }
        for x in [5, 21] {
            r.box(x, 9, 13, 13, 0x51536a)
            for y in stride(from: 11, through: 18, by: 2) { r.rect(x + 1, y, 11, 1, 0x8393a5) }
            r.rect(x + 3, 25, 7, 5, 0xffc067)
            r.rect(x + 4, 28, 5, 1, outline)
        }
        a.block(b.offset(0, -34), 46, 40, 3, .navy)
        a.roof(b.offset(0, -40), 39, 33, 0x727994, 0xbec3bf)
        let (vent, grid) = a.block(b.offset(7, -43), 23, 23, 9, .teal)
        for j in 0..<5 {
            vent.rect(2 + 4 * j, 2, 2, 5, 0x30647b)
            grid.rect(2 + 4 * j, 2, 2, 5, outline)
        }
        a.oval(b.x + 7, b.y - 63, 10, 5, 0x368d8c, outline)
        a.oval(b.x + 7, b.y - 63, 8, 3, outline)
        a.oval(b.x + 7, b.y - 63, 3, 1, inkSign)
        for x in [-34, 23] {
            let start = b.offset(x, -39 - abs(x) / 2)
            a.rect(start.x - 2, start.y - 4, 5, 13, outline)
            a.rect(start.x - 1, start.y - 3, 3, 11, 0x6e9baa)
            a.box(start.x - 3, start.y - 8, 7, 6, lemon)
        }
        let logo = b.offset(-22, -44)
        a.oval(logo.x, logo.y, 14, 14, 0x217477, outline)
        a.oval(logo.x, logo.y - 1, 13, 13, 0x3eb886, 0xb3f482)
        a.flatFace().pattern(
            logo.x - 10, logo.y - 10,
            [
                "........#####........", ".......#######.......", "......####.####......",
                ".....####...####..#..", "....####...########..", ".....##.....######...",
                ".............#####...", "....###.......###....", "..######........###..",
                "########.......#####.", ".######.......######.", "..####...........####",
                ".####.....#......####", ".####....##.....####.", "..#########.#######..",
                "...########.######...", ".........##..........", "..........#..........",
            ], ["#": milk])
        return a
    }

    static func crane() -> Pad {
        let a = Pad(121, 123, Point(74, 119)), b = a.anchor
        func steel(_ p: Point, _ q: Point) {
            a.line(p.offset(-1, 0), q.offset(-1, 0), outline)
            a.line(p.offset(1, 0), q.offset(1, 0), outline)
            a.line(p, q, 0xf68a34)
        }
        a.block(b, 14, 12, 5, .navy)
        let center = b.offset(0, -79)
        for i in 0..<9 {
            let p = b.offset(-4, -10 - i * 8)
            steel(p, p.offset(8, -8))
            steel(p.offset(8, 0), p.offset(0, -8))
            a.rect(p.x, p.y, 9, 1, 0x9c583d)
        }
        for x in [-5, 4] {
            a.rect(b.x + x - 1, b.y - 87, 4, 78, outline)
            a.rect(b.x + x, b.y - 86, 2, 76, lemon)
            a.rect(b.x + x + 1, b.y - 86, 1, 76, 0xe28436)
        }
        a.box(center.x - 8, center.y - 8, 17, 11, 0xe6793a)
        a.box(center.x - 5, center.y - 25, 11, 18, lemon)
        let left = center.offset(-64, -15), right = center.offset(31, -15)
        let hook = center.offset(0, -34)
        a.line(left, hook, outline)
        a.line(left.offset(12, 0), hook, outline)
        a.line(right, hook, outline)
        steel(hook, center.offset(-5, -12))
        steel(hook, center.offset(5, -12))
        for i in 0..<13 {
            let s = left.offset(i * 7, 0)
            steel(s, s.offset(7, 6))
        }
        for dy in [0, 6] {
            a.rect(left.x - 1, left.y + dy - 1, 97, 4, outline)
            a.rect(left.x, left.y + dy, 95, 2, lemon)
            a.rect(left.x, left.y + dy + 1, 95, 1, 0xfd8b36)
        }
        a.box(right.x - 12, right.y + 6, 14, 10, 0x8a88a5)
        for x in 0..<3 { a.rect(right.x - 10 + x * 4, right.y + 7, 2, 7, 0x57567a) }
        a.box(center.x - 13, center.y - 10, 15, 15, 0xfdbc41)
        a.box(center.x - 12, center.y - 9, 11, 9, inkGlass)
        a.rect(center.x - 9, center.y - 8, 2, 4, inkGleam)
        a.rect(center.x - 6, center.y - 9, 1, 8, outline)
        a.oval(hook.x, hook.y, 2, 2, coral, outline)
        return a
    }
}
