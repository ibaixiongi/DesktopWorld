import WorldCore

extension Buildings {
    static func studio(_ badge: AppBadge, _ stage: Int) -> Pad {
        let a = Pad(114, 122, Point(56, 115))
        let b = a.anchor
        let paint: Paint
        switch badge {
        case .code, .terminal, .compass: paint = .blue
        case .mail, .chat, .note: paint = .teal
        case .pencil, .camera, .calculator: paint = .butter
        case .calendar, .music, .star: paint = Paint(0xd4c4ff, 0x9883db, 0x6056ac)
        }
        a.block(b, 40, 36, 4, .navy)
        a.block(b.offset(0, -3), 40, 36, 2, .steel)
        for floor in 0..<3 {
            let corner = b.offset(0, -5 - floor * 15)
            if stage < floor * 2 + 2 {
                if stage == floor * 2 + 1 {
                    for p in [corner, corner.offset(-38, -19), corner.offset(34, -17), corner.offset(-4, -36)] {
                        a.rect(p.x - 1, p.y - 16, 3, 16, outline)
                        a.rect(p.x, p.y - 15, 1, 15, lemon)
                        a.rect(p.x - 1, p.y - 5, 3, 3, 0xf06d43)
                    }
                    a.roof(corner.offset(0, -16), 38, 34, 0xd9a279, outline)
                    a.roof(corner.offset(0, -19), 32, 28, 0x935a51)
                    for i in stride(from: 4, through: 28, by: 5) {
                        a.line(corner.offset(i, -16 - i / 2), corner.offset(i - 38, -35 - i / 2), lemon)
                    }
                } else {
                    a.crate(corner.offset(2, -4), 9)
                    a.crate(corner.offset(-6, -12), 9, bright: true)
                }
                break
            }
            let (f, r) = a.block(corner, 38, 34, 14, paint)
            f.rect(1, 1, 35, 2, mix(paint.left, outline, 0.36))
            r.rect(1, 1, 32, 2, mix(paint.right, outline, 0.26))
            for i in 0...2 {
                let x = 3 + i * 11
                if i == 1 && floor == 0 {
                    f.box(x, 3, 11, 15, 0x405075)
                    f.window(x + 1, 4, 9, 13, sill: inkLight)
                } else {
                    f.window(x, 4, 9, 8, lit: i != floor, sill: milk)
                }
                r.window(3 + i * 10, 4, 8, 8, lit: floor != 2 || i == 1, sill: 0xb5ccda)
            }
            a.block(corner.offset(0, -13), 40, 36, 2, .ivory)
        }
        if stage >= 6 {
            let roof = b.offset(0, -50)
            a.roof(roof.offset(0, -2), 35, 31, 0x535574, 0x9986af)
            let (unit, _) = a.block(roof.offset(9, -13), 12, 12, 7, .steel)
            for i in 0..<3 { unit.rect(2, 1 + i * 2, 8, 1, outline) }
            a.block(roof.offset(-16, -16), 10, 8, 9, paint)
            a.rect(roof.x - 17, roof.y - 40, 2, 12, outline)
            a.rect(roof.x - 18, roof.y - 41, 4, 3, coral)
        }
        if stage >= 7 {
            let s = b.offset(-7, -56)
            a.rect(s.x - 10, s.y - 15, 3, 14, outline)
            a.rect(s.x + 8, s.y - 15, 3, 14, outline)
            a.box(s.x - 15, s.y - 29, 31, 28, paint.top, outline, cut: 5)
            a.box(s.x - 14, s.y - 28, 29, 25, paint.left, milk, cut: 5)
            a.box(s.x - 12, s.y - 26, 25, 21, paint.right, outline, cut: 4)
            drawBadge(a, at: s.offset(0, -16), badge: badge)
        } else {
            let (t, u) = a.block(b.offset(0, -1), 40, 36, 5, .butter)
            for x in stride(from: 2, through: 32, by: 6) {
                for k in 0..<4 {
                    t.rect(x + k, k + 1, 3, 1, outline)
                    u.rect(x + k, k + 1, 3, 1, outline)
                }
            }
        }
        return a
    }

    static func drawBadge(_ a: Pad, at p: Point, badge: AppBadge) {
        let rows: [String]
        switch badge {
        case .compass:
            rows = [
                "...###...", ".##...##.", ".#....R.#", "#....RR.#", "#...RR..#", "#..##...#", ".###...#.", ".##...##.",
                "...###...",
            ]
        case .terminal:
            rows = [
                ".........", ".#.......", "..#......", "...#.....", "....#....", "...#.....", "..#......", ".#..####.",
                ".........",
            ]
        case .code:
            rows = [
                ".....#...", ".....#...", "..#..#.#.", ".#..#...#", "#...#...#", ".#..#..#.", "..#.#.#..", "...#.....",
                "...#.....",
            ]
        case .music:
            rows = [
                ".....###.", "..######.", "..###..#.", "..#....#.", "..#..###.", "..#..###.", "###......", "###......",
                ".........",
            ]
        case .mail:
            rows = [
                ".........", "#########", "##.....##", "#.#...#.#", "#..#.#..#", "#...#...#", "#.......#", "#########",
                ".........",
            ]
        case .chat:
            rows = [
                ".........", ".#######.", "#########", "#########", "##.#.#.##", "#########", ".#######.", "..##.....",
                "..#......",
            ]
        case .camera:
            rows = [
                "...###...", "..#####..", ".#######.", "###...###", "##..#..##", "##.....##", "###...###", ".#######.",
                ".........",
            ]
        case .note:
            rows = [
                ".YYYYYYY.", ".YYYYYYY.", ".#######.", ".#.....#.", ".#######.", ".#.....#.", ".#######.", ".#...###.",
                ".#######.",
            ]
        case .pencil:
            rows = [
                "......RR.", ".....RRR.", "....##R..", "...YY#...", "..YYY....", ".YYY.....", "#YY......", "##.......",
                ".........",
            ]
        case .calendar:
            rows = [
                "..#...#..", "RRRRRRRRR", "RRRRRRRRR", "#########", "##..##.##", "###.##.##", "###.##.##", "#########",
                ".........",
            ]
        case .calculator:
            rows = [
                ".#######.", ".#.....#.", ".#######.", ".#.#.#.#.", ".#######.", ".#.#.#.#.", ".#######.", ".#...#R#.",
                ".#######.",
            ]
        case .star:
            rows = [
                "....Y....", "...YYY...", "...YYY...", "YYYYYYYYY", ".YYYYYYY.", "..YYYYY..", "..YYYYY..", ".YYY.YYY.",
                ".Y.....Y.",
            ]
        }
        a.flatFace().pattern(p.x - 9, p.y - 9, rows, ["#": milk, "Y": lemon, "R": 0xff735f], scale: 2)
    }
}
