import WorldCore

extension Buildings {
    static func cafe() -> Pad {
        let a = Pad(112, 112, Point(55, 102)), b = a.anchor
        a.block(b, 40, 34, 4, .timber)
        let (f, r) = a.block(b.offset(0, -3), 40, 34, 32, Paint(0xfff9d7, 0xffe2ae, 0xd88b64))
        f.rect(1, 1, 38, 3, 0xfbb07a)
        r.rect(1, 1, 32, 4, 0xad5950)
        for i in stride(from: 2, through: 28, by: 6) {
            r.rect(i, 3, 3, 1, 0xffa574)
            r.rect(i + 2, 10, 4, 1, 0xb5715b)
            f.rect(i, 11, 5, 1, 0xeeb17c)
        }
        f.window(4, 4, 31, 7, sill: 0x9c5847)
        for i in stride(from: 9, through: 32, by: 6) { f.rect(i, 4, 1, 7, 0x8e5045) }
        f.box(4, 15, 19, 13, 0x6e4743)
        f.rect(5, 16, 17, 10, 0x432e3d)
        f.rect(6, 17, 15, 3, 0x77474a)
        for i in [7, 12, 17] {
            f.rect(i, 21, 3, 4, lemon)
            f.rect(i, 21, 3, 1, milk)
        }
        f.box(25, 14, 12, 20, 0xa35a4a)
        f.window(27, 16, 8, 13, sill: 0xffb376)
        f.rect(34, 27, 2, 2, inkLight)
        r.window(4, 6, 11, 10, lit: false, sill: milk)
        r.window(18, 6, 11, 10, sill: milk)
        r.window(5, 20, 22, 10, sill: milk)
        for i in 0...6 {
            r.rect(5 + i * 3, 29 - i % 3, 3, 3, i % 2 == 0 ? 0x5f9d4e : mossGreen)
            r.dot(5 + i * 3, 28 - i % 3, i % 2 == 0 ? 0xe53e58 : milk)
        }
        let roof = b.offset(0, -33)
        a.block(roof, 42, 36, 3, .rust)
        let q = roof.offset(0, -3)
        let left = q.offset(-42, -21), mid = q.offset(-6, -18), right = q.offset(36, -18)
        let ridge = q.offset(-24, -30)
        a.poly([q, left, ridge, mid], 0xf6804b, outline)
        a.poly([q, mid, right], 0xac4045, outline)
        let high = q.offset(5, -32)
        a.poly([ridge, high, right, mid], 0xe15944, outline)
        for i in 1...5 {
            let delta = Point(-i, -i * 3)
            a.line(q + delta, left.offset(3 * i, -i * 3 / 2), 0xd9513d)
            a.line((q + delta).offset(0, -1), left.offset(3 * i, -i * 3 / 2 - 1), 0xffae67)
            a.line(mid.offset(i * 7, -i * 2), q.offset(i * 6, -i * 3), 0xc95946)
        }
        a.line(left, q, outline)
        a.line(q, right, outline)
        // Shop awning with a scalloped valance.
        for k in 0..<8 {
            let start = b.offset(-40 + 5 * k, -42 + k * 5 / 2)
            let end = start.offset(-7, 10)
            a.poly([start, start.offset(5, 2), end.offset(5, 2), end], k % 2 == 0 ? milk : 0xff6143, 0x904449)
            let stripe = Face(a, end, slope: 1)
            stripe.box(0, 0, 6, 5, k % 2 == 0 ? 0xffd599 : 0xc53b41, 0x834048, cut: 1)
        }
        a.block(b.offset(-21, -5), 19, 6, 2, .timber)
        let cup = b.offset(-6, -62)
        a.oval(cup.x, cup.y, 14, 4, milk, outline)
        a.oval(cup.x + 10, cup.y - 9, 6, 6, milk, outline)
        a.oval(cup.x + 11, cup.y - 9, 3, 3, 0xba5853, outline)
        a.box(cup.x - 10, cup.y - 16, 21, 17, 0xffd499, outline, cut: 4)
        a.box(cup.x - 10, cup.y - 16, 18, 15, milk, milk, cut: 4)
        a.oval(cup.x, cup.y - 15, 10, 3, 0xfffbdf, outline)
        a.oval(cup.x, cup.y - 15, 8, 2, 0x844336)
        a.oval(cup.x - 1, cup.y - 15, 5, 1, 0xe99755)
        a.flatFace().pattern(
            cup.x - 5, cup.y - 10, [".##...##.", "####.####", "#########", ".#######.", "..#####..", "...###...", "....#...."],
            ["#": 0xee554d])
        return a
    }

    static func fountain() -> Pad {
        let a = Pad(84, 66, Point(42, 62))
        let b = a.anchor.offset(0, -16)
        a.oval(b.x, b.y + 1, 30, 15, 0xaf7961, outline)
        a.oval(b.x, b.y - 1, 30, 15, 0xe1af74, outline)
        for x in stride(from: -24, through: 24, by: 6) {
            let y = Int((15.0 * (1 - Double(x * x) / 900).squareRoot()).rounded())
            a.rect(b.x + x, b.y + y - 3, 1, 4, 0x915e5a)
        }
        a.oval(b.x, b.y - 4, 30, 15, 0xffedae, 0x965b52)
        a.oval(b.x, b.y - 4, 26, 12, 0x2982a3, 0xc68762)
        a.oval(b.x, b.y - 3, 25, 11, 0x3fc7d9)
        a.oval(b.x, b.y - 3, 19, 9, 0x35aed5)
        for dir in [-1, 1] {
            for k in 0..<3 {
                a.rect(b.x + dir * (12 + k * 4) - 2, b.y + 1 - k * 2, 4, 1, inkGleam)
            }
        }
        a.oval(b.x, b.y - 4, 12, 6, 0x386891, 0x3b6c89)
        a.oval(b.x, b.y - 6, 12, 6, 0xffd989, outline)
        a.block(b.offset(0, -2), 9, 9, 6, .butter)
        a.block(b.offset(0, -7), 10, 10, 2, .ivory)
        // The folder is the fountain's gold sculpture.
        a.box(b.x - 12, b.y - 35, 12, 10, 0xffc150, outline, cut: 2)
        a.box(b.x - 12, b.y - 32, 25, 16, 0xf68b34, outline, cut: 1)
        a.rect(b.x - 9, b.y - 32, 19, 9, milk)
        a.poly([b.offset(-11, -15), b.offset(-9, -29), b.offset(15, -29), b.offset(12, -15)], lemon, outline)
        a.rect(b.x - 8, b.y - 28, 22, 2, 0xfff086)
        a.rect(b.x - 9, b.y - 18, 21, 2, 0xf8a638)
        a.rect(b.x + 4, b.y - 24, 6, 3, milk)
        return a
    }
}
private let mossGreen: Ink = 0x83cd61
