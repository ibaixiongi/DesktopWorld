import WorldCore

enum Skyline {
    static func create() -> Pad {
        let a = Pad(Map.width, 183)
        let tasks: [(Int, Int, Int, Int, Int, Paint, Int)] = [
            (219, 120, 20, 20, 59, .blue, 2),
            (189, 133, 22, 22, 47, .teal, 1),
            (137, 158, 24, 20, 37, .ivory, 3),
            (118, 167, 18, 16, 19, .rose, 0),
            (355, 118, 20, 20, 44, .rose, 4),
            (399, 135, 23, 20, 37, .teal, 0),
            (438, 155, 18, 17, 32, .butter, 2),
        ]
        for (index, entry) in tasks.enumerated() {
            let (x, y, l, r, h, paint, equipment) = entry
            let base = Point(x, y)
            let (f, g) = a.block(base, l, r, h, paint)
            for k in stride(from: 3, through: h - 5, by: 9) {
                f.rect(1, k - 2, l - 2, 1, mix(paint.left, outline, 0.25))
                g.rect(1, k - 2, r - 2, 1, mix(paint.right, outline, 0.3))
                for i in stride(from: 3, through: l - 5, by: 6) {
                    f.window(i, k, 4, 6, lit: (i + k + index) % 5 < 3)
                }
                for i in stride(from: 3, through: r - 5, by: 6) {
                    g.window(i, k, 4, 6, lit: (k + i + index) % 5 < 2)
                }
                if index % 2 == 1 {
                    f.rect(2, k + 5, l - 4, 1, 0xffd291)
                    f.rect(2, k + 6, l - 4, 1, 0x744d56)
                }
            }
            let b = base.offset(0, -h)
            a.block(b, l + 1, r + 1, 3, Paint(0xffedc5, paint.left, paint.right))
            a.roof(b.offset(0, -5), l - 4, r - 4, 0x5e6887)
            let unit = b.offset(0, -7)
            let (fv, _) = a.block(unit, 9, 8, 5, .steel)
            fv.rect(2, 2, 5, 2, outline)
            switch equipment {
            case 1:
                let t = b.offset(-1, -17)
                for dx in [-6, 6] { a.rect(t.x + dx, t.y - 1, 3, 8, outline) }
                a.oval(t.x, t.y, 11, 5, 0x9d5a42, outline)
                a.rect(t.x - 11, t.y - 15, 23, 15, outline)
                a.rect(t.x - 10, t.y - 15, 21, 15, 0xa75c43)
                a.rect(t.x - 9, t.y - 15, 12, 15, 0xec9847)
                for i in stride(from: -8, through: 8, by: 4) { a.rect(t.x + i, t.y - 13, 1, 13, 0x964d40) }
                for k in [4, 12] { a.rect(t.x - 10, t.y - k, 21, 2, 0x50596d) }
                let top = t.offset(0, -22)
                a.poly([t.offset(-13, -15), top, t.offset(13, -15), t.offset(0, -11)], 0xde5949, outline)
                a.line(t.offset(-10, -15), top.offset(0, 1), 0xffb764)
                a.line(t.offset(-4, -13), top.offset(0, 1), 0xff9260)
            case 2:
                a.block(b.offset(-2, -10), 12, 9, 7, paint)
                a.rect(b.x - 4, b.y - 39, 2, 19, outline)
                a.rect(b.x - 3, b.y - 32, 1, 9, milk)
                a.box(b.x - 5, b.y - 40, 4, 4, coral)
                a.rect(b.x + 4, b.y - 31, 1, 12, outline)
                a.line(b.offset(-8, -34), b.offset(1, -30), outline)
                a.line(b.offset(-8, -30), b.offset(1, -26), outline)
            case 3:
                a.block(b.offset(0, -5), 19, 15, 5, .rust)
                a.block(b.offset(0, -10), 14, 10, 4, .rose)
                for i in 0..<3 {
                    let q = b.offset(6 * i - 19, -8 + i * 3)
                    a.oval(q.x, q.y, 3, 3, 0x4e9951, outline)
                    a.oval(q.x, q.y - 2, 2, 2, 0xa3d449)
                }
            case 4:
                let p = b.offset(-2, -24)
                a.rect(p.x - 2, p.y - 1, 5, 12, outline)
                a.oval(p.x, p.y, 10, 7, 0x96b8cd, outline)
                a.poly([p.offset(-10, -1), p.offset(9, 3), p.offset(11, -7)], 0xffedce, outline)
                a.line(p.offset(1, 1), p.offset(3, -11), outline)
                a.oval(p.x + 3, p.y - 10, 2, 2, coral, outline)
            default: break
            }
        }
        a.wire(Point(135, 108), Point(188, 77), 10)
        a.wire(Point(135, 110), Point(188, 80), 12)
        a.wire(Point(403, 93), Point(435, 98), 7)
        return a
    }
}
