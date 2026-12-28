import WorldCore

extension Buildings {
    static func depot() -> Pad {
        let a = Pad(126, 108, Point(60, 99))
        let b = a.anchor
        a.block(b, 46, 44, 5, .navy)
        let (f, r) = a.block(b.offset(0, -4), 46, 44, 29, Paint(0xa9e9e9, 0x75c7d6, 0x4384ab))
        for i in stride(from: 1, through: 43, by: 3) {
            f.rect(i, 1, 1, 27, 0x56b1c6)
            r.rect(i, 1, 1, 27, 0x40739a)
        }
        f.rect(1, 1, 44, 3, 0x4f87a2)
        r.rect(1, 1, 42, 3, 0x365587)
        f.rect(1, 25, 44, 4, 0xffca62)
        r.rect(1, 25, 42, 4, 0xf28648)
        for i in [1, 40] {
            f.rect(i, 0, 3, 29, 0x45729a)
            f.rect(i, 0, 1, 29, inkGleam)
        }
        f.window(6, 8, 32, 10, sill: 0xbbe3db)
        for i in [12, 18, 25, 31] { f.rect(i, 8, 1, 10, outline) }
        f.box(10, 21, 22, 6, 0x277893)
        for i in stride(from: 12, through: 28, by: 4) { f.rect(i, 23, 2, 2, inkSign) }
        let (trim, side) = a.block(b.offset(0, -32), 48, 46, 4, Paint(0x66d3f1, 0x51a6d9, 0x346aaf))
        trim.rect(1, 1, 46, 1, inkGleam)
        side.rect(1, 1, 44, 1, 0x6e91c9)
        // Corrugated double pitched roof, with a raised skylight.
        let eave = b.offset(0, -36)
        let left = eave.offset(-48, -24), ridge = eave.offset(-24, -23)
        let far = Point(46, -23)
        a.poly([eave, left, ridge], 0x83d9eb, outline)
        a.poly([left, left + far, ridge + far, ridge], 0x85dcfa, outline)
        a.poly([eave, ridge, ridge + far, eave + far], 0x338cce, outline)
        for i in stride(from: 2, through: 44, by: 4) {
            let v = Point(i, -i / 2)
            a.line(left + v, ridge + v, 0xd2f5fb)
            a.line(eave + v, ridge + v, 0x6acbdd)
            a.line((eave + v).offset(1, 0), (ridge + v).offset(1, 0), 0x347ab7)
        }
        a.line(ridge, ridge + far, outline)
        a.line(ridge.offset(0, -1), (ridge + far).offset(0, -1), 0xe9ffff)
        a.line(left, ridge, 0x334767)
        a.line(eave, ridge, outline)
        a.rect(ridge.x - 2, ridge.y + 3, 5, 3, 0x35628a)
        let (vent, ventSide) = a.block(ridge.offset(21, -7), 10, 15, 5, .steel)
        vent.rect(1, 2, 8, 2, outline)
        ventSide.rect(1, 2, 13, 2, outline)
        // Two working bays. The right shutter is left half open.
        for (j, x) in [3, 23].enumerated() {
            r.box(x, 8, 18, 25, 0x232947, 0xffc152)
            r.rect(x + 1, 9, 16, 23, deep)
            r.rect(x + 2, 11, 14, 20, 0x363951)
            let k = j == 0 ? 5 : 8
            for m in 0..<k {
                r.rect(x + 1, 9 + m * 2, 16, 1, 0xc5dddc)
                r.rect(x + 1, 10 + m * 2, 16, 1, 0x6893b2)
            }
            for i in stride(from: 2, through: 14, by: 4) {
                r.rect(x + i, 9 + 2 * k, 2, 2, lemon)
            }
            r.box(x + 4, 4, 10, 4, 0x365071)
            r.rect(x + 6, 5, 6, 2, j == 0 ? inkLight : inkSign)
        }
        let dock = b.offset(6, 5)
        let (_, stripe) = a.block(dock, 6, 39, 4, .steel)
        stripe.rect(1, 1, 38, 2, outline)
        for k in stride(from: 1, through: 36, by: 4) { stripe.rect(k, 1, 2, 2, lemon) }
        a.crate(b.offset(14, -3), 8)
        a.crate(b.offset(28, -10), 7, bright: true)
        a.crate(b.offset(-38, -8), 10)
        a.crate(b.offset(-27, -3), 10, bright: true)
        a.crate(b.offset(-32, -14), 9)
        // Enamel cloud and arrow sign.
        let sign = b.offset(11, -60)
        for x in [-8, 8] {
            a.rect(sign.x + x - 1, sign.y - 5, 3, 13, outline)
            a.rect(sign.x + x, sign.y - 5, 1, 13, 0x95bed6)
        }
        let cloud = Pad(40, 30)
        cloud.oval(12, 17, 8, 7, outline)
        cloud.oval(20, 12, 9, 9, outline)
        cloud.oval(29, 17, 7, 7, outline)
        cloud.rect(12, 16, 17, 9, outline)
        cloud.oval(12, 16, 7, 6, milk)
        cloud.oval(20, 12, 8, 8, milk)
        cloud.oval(29, 16, 6, 6, milk)
        cloud.rect(12, 15, 17, 8, milk)
        cloud.oval(17, 9, 3, 2, shine)
        cloud.flatFace().pattern(
            14, 9,
            [
                "....#####....", "....#####....", "....#####....", "....#####....",
                "....#####....", "#############", ".###########.", "..#########..",
                "...#######...", "....#####....", ".....###.....", "......#......",
            ], ["#": 0x2d82ba])
        a.paste(cloud, at: sign.offset(-20, -24))
        return a
    }

    static func printer() -> Pad {
        let a = Pad(116, 110, Point(58, 100))
        let b = a.anchor
        a.block(b, 38, 42, 5, .steel)
        let (f, r) = a.block(b.offset(0, -4), 38, 42, 27, Paint(0xffffdf, 0xffe8bc, 0xe8a47c))
        f.rect(1, 1, 36, 4, 0xe9a577)
        r.rect(1, 1, 40, 4, 0xc47865)
        for j in [6, 17, 28] { f.window(j - 2, 9, 9, 12, lit: j != 17, sill: milk) }
        for i in 0...4 {
            f.rect(1 + i * 7, 23, 4, 1, 0xe5a779)
            f.rect(4 + i * 7, 25, 3, 1, 0xe5a779)
        }
        r.window(4, 10, 13, 14, sill: milk)
        r.box(20, 9, 17, 22, 0x7e474b)
        r.window(22, 11, 13, 14)
        r.rect(23, 26, 11, 2, 0xc67050)
        r.rect(22, 21, 2, 2, lemon)
        let lip = b.offset(0, -29)
        a.block(lip, 40, 44, 3, .rust)
        let roof = lip.offset(0, -3)
        for k in 0..<6 {
            let v = Point(0, -k * 3)
            let (g, h) = a.block(roof + v, 40 - k * 4, 44 - k * 4, 3, Paint(0xff956a, 0xe35040, 0xb4434b))
            g.rect(1, 1, 38 - k * 4, 1, 0xff8450)
            h.rect(1, 1, 42 - k * 4, 1, 0xf26b4e)
            for i in stride(from: 3, through: 36 - k * 4, by: 6) { g.rect(i, 1, 1, 2, 0x983e4b) }
            for i in stride(from: 3, through: 40 - k * 4, by: 6) { h.rect(i, 1, 1, 2, 0x932f47) }
        }
        a.block(roof.offset(-11, -20), 8, 7, 12, .ivory)
        a.block(roof.offset(-11, -31), 10, 9, 2, .rust)
        let panel = b.offset(15, -52)
        a.rect(panel.x - 7, panel.y - 8, 3, 17, outline)
        a.rect(panel.x + 7, panel.y - 8, 3, 17, outline)
        a.box(panel.x - 14, panel.y - 22, 30, 24, 0xfca24a, outline, cut: 4)
        a.box(panel.x - 13, panel.y - 21, 28, 21, 0xffcc60, 0xfff7bc, cut: 3)
        for i in 0...1 {
            let x = panel.x - 8 + 6 * i, y = panel.y - 18 + 3 * i
            a.box(x, y, 11, 13, i == 0 ? 0x81d6db : milk, outline)
            a.rect(x + 2, y + 3, 6, 1, 0x527091)
            a.rect(x + 2, y + 6, 5, 1, 0x527091)
            a.rect(x + 2, y + 9, 5, 1, 0x527091)
        }
        let awning = b.offset(6, -22)
        let (_, stripe) = a.block(awning, 6, 39, 3, .rust)
        for k in 0..<9 {
            let t = Point(k * 4, -k * 2)
            let c: Ink = k % 2 == 0 ? milk : 0xff8153
            let s = awning + t
            a.poly([s, s.offset(-6, -6), s.offset(-2, -8), s.offset(4, -2)], c)
            stripe.rect(k * 4 + 1, 2, 3, 3, k % 2 == 0 ? 0xffd89d : 0xb6454e)
            stripe.rect(k * 4 + 1, 5, 3, 1, outline)
        }
        a.crate(b.offset(11, 2), 9, bright: true)
        a.crate(b.offset(21, -3), 9)
        a.crate(b.offset(16, -13), 8)
        let post = b.offset(-21, 0)
        a.rect(post.x - 1, post.y - 12, 3, 13, outline)
        a.box(post.x - 6, post.y - 19, 13, 11, 0xf45343, outline, cut: 3)
        a.rect(post.x - 4, post.y - 17, 6, 1, 0xffaf72)
        a.rect(post.x - 3, post.y - 15, 7, 2, deep)
        a.rect(post.x - 3, post.y - 12, 6, 2, milk)
        return a
    }
}
