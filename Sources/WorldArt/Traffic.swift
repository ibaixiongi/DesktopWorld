import WorldCore

enum Traffic {
    static func draw(_ type: Int, uphill: Bool, loaded: Bool, rolling: Bool) -> Pad {
        let a = Pad(64, 52, Point(32, 39))
        let truck = type == 6
        let long = truck ? 31 : (type == 3 ? 23 : 18)
        let wide = truck ? 14 : 11
        let body: Paint = [.butter, .rust, .blue, .ivory, .teal, .rose, .blue][type]
        let b = a.anchor.offset((long - wide) / 2, (long + wide) / 4 - 1)
        a.block(b, long, wide, 4, .navy)
        let (f, r) = a.block(b.offset(0, -3), long, wide, truck ? 4 : 6, body)
        f.rect(1, 1, long - 2, 1, body.top)
        f.rect(1, 4, long - 2, 1, body.right)
        for x in [2, wide - 4] {
            r.rect(x, 2, 3, 2, uphill ? 0xfe533e : inkLight)
            r.dot(x, 2, uphill ? 0xffc370 : milk)
        }
        r.rect(wide / 2 - 1, 5, 3, 1, 0x3a3d59)
        for dx in (truck ? [4, 10, 25] : [4, long - 5]) {
            let p = b.offset(-dx, 1 - dx / 2)
            a.oval(p.x, p.y, 3, 4, deep)
            a.oval(p.x, p.y, 2, 3, 0x413b54)
            a.oval(p.x, p.y, 1, 2, 0x91a4ba)
            a.dot(p.x + (rolling ? 1 : 0), p.y - 1, milk)
        }
        a.oval(b.x + wide - 4, b.y - wide / 2 + 2, 2, 2, deep)
        if truck {
            let cab = b.offset(uphill ? -20 : 0, uphill ? -17 : -7)
            let (side, screen) = a.block(cab, 11, 14, 11, .blue)
            side.window(2, 2, 8, 6, frame: false)
            side.rect(2, 8, 4, 1, milk)
            screen.window(1, 2, 12, 7, frame: false)
            screen.rect(1, 9, 12, 1, 0x294579)
            a.block(cab.offset(0, -11), 11, 14, 2, .ivory)
            a.box(cab.x - 1, cab.y - 22, 5, 4, lemon)
            let bed = b.offset(uphill ? 0 : -11, uphill ? -7 : -13)
            let (rail, rear) = a.block(bed, 19, 14, 3, .steel)
            for i in [2, 8, 14] { rail.rect(i, 1, 3, 2, lemon) }
            rear.rect(2, 1, 10, 1, 0xffb365)
            if loaded {
                let (box, tail) = a.block(bed.offset(0, -3), 18, 14, 15, Paint(0xffe396, 0xf6a744, 0xc16b42))
                box.rect(1, 1, 16, 2, 0xffcf68)
                box.rect(7, 1, 4, 3, milk)
                tail.rect(4, 1, 4, 13, 0xffda81)
                box.pattern(
                    4, 4,
                    [
                        "...####...", "...####...", "...####...", "##########",
                        ".########.", "..######..", "...####...", "....##....", "..........", "##########",
                    ], ["#": milk])
                for i in 1..<14 { a.rect(bed.x - 10 + i, bed.y - 22 - i / 2, 4, 1, milk) }
            }
        } else {
            let roofWidth = type == 3 ? 19 : 12
            let roof = b.offset(-3, -10)
            let (windows, glass) = a.block(roof, roofWidth, wide, 6, body)
            windows.window(1, 1, roofWidth - 2, 6, lit: false)
            glass.window(1, 1, wide - 2, 6, lit: false, frame: false)
            a.roof(roof.offset(0, -6), roofWidth, wide, body.top, outline)
            if type == 0 {
                a.block(roof.offset(0, -19), 5, 4, 2, .ivory)
                for x in stride(from: 2, through: 15, by: 4) { f.rect(x, 2, 2, 2, outline) }
            }
            if type == 3 {
                a.block(roof.offset(-4, -19), 8, 4, 2, .rust)
                for i in stride(from: 3, through: 18, by: 5) { windows.rect(i, 1, 1, 6, outline) }
                f.rect(1, 2, long - 2, 2, coral)
            }
        }
        return a
    }
}
