import WorldCore

enum Expression: Int, Hashable {
    case awake, blink, sleepy, busy, smile, wink, looking
}

extension Buildings {
    static func terminal(_ expression: Expression) -> Pad {
        let a = Pad(136, 148, Point(78, 141))
        let b = a.anchor
        // The feet and the base of an old, slightly yellowed CRT computer.
        _ = a.block(b.offset(-1, 0), 64, 44, 5, .navy)
        let (porch, duct) = a.block(b.offset(-1, -4), 64, 44, 10, .steel)
        porch.rect(1, 2, 62, 2, 0xbdc9c4)
        porch.rect(8, 4, 36, 5, outline)
        for i in stride(from: 9, through: 41, by: 4) { porch.rect(i, 5, 2, 2, inkGlass) }
        duct.rect(3, 3, 37, 4, outline)
        for i in 0..<11 { duct.rect(4 + i * 3, 4, 2, 3, 0x49919e) }
        let shell = Paint(0xfff7d7, 0xffe3ae, 0xd69b77)
        let front = b.offset(0, -12)
        let (f, r) = a.block(front, 66, 46, 63, shell)
        // Rounded bevels, recessed glass, side lightning and mould seams.
        f.rect(1, 0, 65, 2, 0xfff3cb)
        f.rect(2, 2, 2, 56, 0xfff4c9)
        f.rect(63, 2, 2, 58, 0xf4c08a)
        f.rect(1, 60, 64, 3, 0xf5bf8b)
        f.rect(3, 59, 61, 1, 0xffe8b7)
        f.box(5, 4, 56, 42, 0xfac48c, 0xba8065, cut: 4)
        f.box(6, 5, 54, 40, 0x865b59, 0xb3725b, cut: 4)
        f.box(7, 6, 52, 38, 0x3c3a50, outline, cut: 4)
        f.box(9, 7, 48, 35, deep, 0x575369, cut: 4)
        let hot = expression == .busy
        let black: Ink = hot ? 0x4a2545 : 0x1c3451
        let tint: Ink = hot ? 0xff985f : inkSign
        f.box(10, 8, 46, 33, black, deep, cut: 4)
        for y in stride(from: 12, through: 38, by: 3) {
            f.rect(12, y, 41, 1, hot ? 0x5b2c48 : 0x1d4058)
        }
        f.rect(14, 9, 34, 1, 0x34637a)
        f.rect(12, 11, 2, 12, 0x387287)
        f.rect(14, 11, 4, 2, 0x558498)
        f.rect(14, 13, 2, 2, 0x558498)
        f.rect(45, 38, 6, 1, 0x38546a)
        for i in [0, 1] {
            let center = 23 + 20 * i
            let shift = expression == .looking ? 2 : 0
            if expression == .blink || expression == .sleepy || (expression == .wink && i == 1) {
                f.rect(center - 3, 24, 7, 2, tint)
                f.rect(center - 2, 26, 5, 1, tint)
            } else if expression == .smile {
                f.pattern(center - 3, 20, ["..###..", ".#####.", "##...##", "##...##"], ["#": tint])
            } else if hot {
                f.pattern(
                    center - 4, 19,
                    i == 0
                        ? ["##....", "####..", "..####", "...###", ".####.", "###..."]
                        : ["....##", "..####", "####..", "###...", ".####.", "...###"], ["#": tint])
            } else {
                f.box(center - 3 + shift, 17, 6, 10, tint, tint, cut: 2)
                f.rect(center - 2 + shift, 18, 2, 2, shine)
            }
            f.rect(center - 4, 28, 6, 2, 0xf97f91)
            f.rect(center - 3, 27, 3, 1, 0xffbaa0)
        }
        if expression == .sleepy {
            f.box(31, 29, 4, 4, black, tint, cut: 1)
        } else if hot {
            f.pattern(28, 30, ["..####..", ".######.", "##....##"], ["#": tint])
            f.pattern(49, 14, ["..#..", ".###.", ".###.", "#####", ".###."], ["#": inkGlass])
        } else {
            f.pattern(28, 28, ["##......##", "###....###", ".########.", "...####..."], ["#": tint])
        }
        // A tiny sunrise logo, disk slot, hardware switch and the loading bay.
        for (i, c) in ([0xfd7454, 0xffae45, 0xffdc6a, 0x50c897, 0x47a5ce] as [Ink]).enumerated() {
            f.rect(7, 50 + i, 7, 1, c)
        }
        f.rect(15, 51, 4, 3, 0xba795d)
        f.box(30, 49, 29, 5, deep, 0xa96d5f, cut: 1)
        f.rect(31, 53, 27, 1, 0xfff6d4)
        f.rect(34, 50, 22, 1, 0x514656)
        f.box(54, 55, 5, 3, jade, outline)
        f.rect(32, 56, 9, 1, 0xd99672)
        r.rect(1, 2, 44, 2, 0xe7ac81)
        r.rect(3, 1, 1, 61, 0xb27762)
        r.rect(6, 1, 1, 61, 0xf5c68c)
        r.rect(37, 1, 1, 61, 0xb37768)
        r.rect(38, 1, 1, 61, 0xf4bc8a)
        r.rect(1, 60, 44, 3, 0xb47366)
        for i in stride(from: 10, through: 34, by: 3) {
            r.rect(i, 8, 2, 17, 0xffcb92)
            r.rect(i, 7, 2, 17, 0x714a54)
            r.rect(i, 7, 1, 16, 0x422f4c)
        }
        r.box(10, 30, 24, 27, 0xc2856d, 0x996160, cut: 1)
        r.box(12, 32, 20, 23, 0xe3a77f, 0xf2bd8b)
        for i in stride(from: 15, through: 29, by: 3) { r.rect(i, 37, 1, 11, 0x895767) }
        r.rect(16, 51, 10, 1, 0xb07665)
        r.rect(28, 50, 2, 2, 0x945964)
        // Recessed top, handle, cooling grille, aerial and status lamp.
        let top = front.offset(0, -63)
        a.roof(top.offset(0, -2), 62, 42, 0xfff4cf, 0xffe4a6)
        a.roof(top.offset(0, -4), 56, 36, 0xffdd9f, 0xeab57b)
        a.roof(top.offset(0, -5), 55, 35, 0xffebba, 0xfffbd8)
        a.roof(top.offset(2, -12), 34, 10, 0xe0a275, 0xfff5c8)
        a.roof(top.offset(2, -13), 30, 7, 0xa66a61, 0xd4976a)
        for i in stride(from: 0, through: 14, by: 3) {
            a.line(top.offset(-31 + i, -31 + i / 2), top.offset(-21 + i, -36 + i / 2), 0xb8795e)
        }
        let aerial = top.offset(20, -21)
        a.block(aerial, 9, 8, 4, .navy)
        a.rect(aerial.x - 2, aerial.y - 31, 3, 24, outline)
        a.rect(aerial.x - 1, aerial.y - 29, 1, 20, 0x93b3bd)
        a.box(aerial.x - 4, aerial.y - 14, 7, 7, 0xdb7157)
        a.rect(aerial.x - 3, aerial.y - 13, 2, 3, 0xffd879)
        a.oval(aerial.x - 1, aerial.y - 31, 4, 4, coral, outline)
        a.rect(aerial.x - 3, aerial.y - 33, 3, 2, milk)
        let bay = b.offset(-18, -6)
        let (door, _) = a.block(bay, 21, 7, 14, Paint(0xff8660, 0xe2a174, 0x996252))
        door.box(2, 3, 17, 11, 0x3c5065)
        door.window(3, 4, 7, 10)
        door.window(11, 4, 7, 10)
        a.block(bay.offset(0, -13), 22, 8, 2, .rust)
        for i in 0..<3 {
            a.block(bay.offset(-i * 2, 1 + i * 2), 20, 3, 2, .steel)
        }
        return a
    }
}
