import WorldCore

extension Citizens {

    static func accessories(_ a: Pad, at p: Point, pose: Pose, frame: Int, bob: Int, skin: Ink) {
        let x = p.x, y = p.y - bob, tick = frame % 2
        func hand(_ x: Int, _ y: Int) { a.box(x - 2, y - 1, 4, 4, skin, outline) }
        switch pose {
        case .snowman:
            let offset = [0, -2, -5, -2][frame]
            a.oval(x + 8, y - 6 + offset, 4, 4, 0xe5faff, 0x6a9cbe)
            a.rect(x + 6, y - 8 + offset, 3, 2, shine)
            hand(x + 4, y - 4 + offset)
            hand(x + 11, y - 5 + offset)
        case .carry, .pack:
            let pos = Point(x + 8, y - (pose == .carry ? 2 : -1))
            a.box(pos.x - 7, pos.y - 10, 14, 11, 0xd18143)
            a.rect(pos.x - 6, pos.y - 9, 10, 8, 0xffb350)
            a.rect(pos.x - 6, pos.y - 9, 10, 2, 0xffda85)
            a.rect(pos.x - 2, pos.y - 9, 3, 5, milk)
            a.rect(pos.x, pos.y - 5, 3, 3, milk)
            a.dot(pos.x + 1, pos.y - 4, 0xb86748)
            a.rect(pos.x + 4, pos.y - 9, 1, 9, 0xb25b47)
            a.line(x - 4, y - 6, pos.x - 6, pos.y - 3, outline)
            hand(pos.x - 5, pos.y - 4)
            hand(pos.x + 5, pos.y - 4)
        case .collect, .haul:
            let bx = x + 14, by = p.y
            for j in [0, 1] {
                let u = bx - 4 + 7 * j
                a.oval(u, by - 10 - j * 2, 5, 6, 0x3a4359, deep)
                a.rect(u - 1, by - 17 - j * 2, 3, 3, deep)
                a.rect(u - 2, by - 17 - j * 2, 5, 1, 0x687e97)
                a.rect(u - 2, by - 13 - j * 2, 2, 4, 0x708398)
            }
            a.box(bx - 8, by - 10, 17, 8, 0x419d8a)
            a.rect(bx - 7, by - 9, 15, 2, 0x6fd0ae)
            a.rect(bx - 2, by - 7, 5, 3, milk)
            a.line(bx - 7, by - 5, x + 5, y - 9, outline)
            hand(x + 5, y - 9)
            for dx in [-5, 5] {
                a.oval(bx + dx, by - 2, 2, 2, 0x626c7c, deep)
                a.dot(bx + dx + tick, by - 2, milk)
            }
        case .hammer:
            let tip = [Point(x + 4, y - 19), Point(x + 10, y - 15), Point(x + 15, y - 6), Point(x + 10, y - 13)][frame]
            for i in -1...1 { a.line(Point(x + 5 + i, y - 6), tip.offset(i, 0), i == 0 ? 0xffc46c : outline) }
            if frame == 2 {
                a.box(tip.x - 2, tip.y - 4, 5, 9, 0x8697a5)
                a.rect(tip.x - 1, tip.y - 2, 1, 4, milk)
            } else {
                a.box(tip.x - 4, tip.y - 2, 9, 5, 0x829bb0)
                a.rect(tip.x - 3, tip.y - 1, 5, 1, inkGleam)
            }
            hand(x + 6, y - 7)
        case .read:
            a.box(x - 2, y - 9, 12, 8, 0xc64549)
            a.rect(x - 1, y - 8, 4, 5, milk)
            a.rect(x + 4, y - 8, 5, 5, 0xffdfa2)
            a.rect(x + 5, y - 7, 3, 1, 0xac634d)
            a.rect(x, y - 5, 3, 1, 0xac634d)
            if frame == 2 { a.rect(x + 2, y - 10, 3, 6, shine) }
            hand(x - 1, y - 5)
            hand(x + 9, y - 5)
        case .sip:
            let dy = frame == 1 || frame == 2 ? -3 : 0
            a.box(x + 2, y - 9 + dy, 7, 7, milk)
            a.rect(x + 3, y - 8 + dy, 5, 1, 0x934638)
            a.rect(x + 3, y - 6 + dy, 5, 2, coral)
            hand(x + 3, y - 6 + dy)
            a.rect(x + 7 + tick, y - 12 + dy, 1, 2, milk)
        case .fish, .reel:
            let tip = pose == .fish ? Point(x + 21 + tick, p.y - 24 + 2 * tick) : Point(x + 13 + tick, p.y - 31)
            a.line(x + 3, p.y - 4, tip.x, tip.y, outline)
            a.line(x + 4, p.y - 4, tip.x + 1, tip.y, 0xec994d)
            let float = pose == .fish ? Point(x + 28, p.y + 4) : Point(x + 22, p.y - 19)
            a.line(tip, float, 0x526986)
            hand(x + 5, p.y - 6)
            if pose == .fish {
                a.rect(x + 24, p.y + 4, 9, 1, inkGleam)
                a.box(x + 26, p.y + tick, 5, 5, coral)
                a.rect(x + 27, p.y + 2 + tick, 3, 1, milk)
            }
        case .romance:
            a.line(x + 4, y - 4, x + 8, y - 13, 0x388e54)
            a.oval(x + 8, y - 13, 2, 2, 0xff5e73, 0xaf3457)
            a.dot(x + 8, y - 14, 0xffced3)
            hand(x + 5, y - 7)
        default: break
        }
    }

    static func bubble(_ type: Bubble) -> Pad {
        let a = Pad(24, 23, Point(12, 21))
        if type == .zzz {
            a.flatFace().pattern(
                4, 2,
                [
                    "........####", "..........#.", ".........#..", "........####",
                    ".....###....", "......#.....", ".....###....", "............",
                    ".###........", "..#.........", ".###........",
                ], ["#": milk])
            a.bordered()
            return a
        }
        a.box(2, 1, 20, 16, 0xfff9e3, outline, cut: 4)
        a.rect(8, 16, 6, 2, outline)
        a.rect(9, 18, 3, 2, outline)
        a.rect(9, 16, 4, 1, milk)
        a.rect(10, 17, 2, 1, milk)
        a.rect(6, 15, 11, 1, 0xffdbad)
        let rows: [String]
        let c: Ink
        switch type {
        case .heart:
            rows = [
                "..##...##..", ".####.####.", "##+########", "#+#########", "###########", ".#########.", "..#######..",
                "...#####...", "....###....", ".....#.....",
            ]
            c = 0xec345c
        case .speech:
            rows = ["...........", "...........", ".##..##..##", ".##..##..##", "...........", "..........."]
            c = 0x436488
        case .dots:
            rows = ["...........", ".##..##..##"]
            c = 0x655479
        case .note:
            rows = [
                ".....#####", "..########", "..###...##", "..#.....##", "..#.....##", "..#...####", "..#...####", "###.......",
                "###.......",
            ]
            c = 0x6551ae
        case .exclamation, .angry:
            rows = ["..###..", "..###..", "..###..", "..###..", "..###..", "...#...", ".......", "..###..", "..###.."]
            c = 0xea5941
        case .idea:
            rows = [
                "...###...", "..#####..", ".#######.", ".##+####.", ".#######.", "..#####..", "...###...", ".........",
                "...###...",
            ]
            c = 0xf39b35
        case .check:
            rows = [
                ".........##", "........###", ".......###.", "##....###..", "###..###...", ".######....", "..####.....",
                "...##......",
            ]
            c = 0x239873
        case .fish:
            rows = ["...#####...", "#.#######..", "#######.##.", "###########", "#######.##.", "#.#######..", "...#####..."]
            c = 0x4498cf
        case .coffee:
            rows = [
                "..#.#.....", ".#...#....", "#########.", "#######.##", "#######..#", "##########", ".#####....", "..........",
                "########..",
            ]
            c = 0x985342
        case .star:
            rows = [
                "....#....", "...###...", "...###...", "#########", ".#######.", "..#####..", "..#####..", ".###.###.",
                ".#.....#.",
            ]
            c = 0xffaa36
        case .wrench:
            rows = [
                ".....##..#", ".....##..#", ".....#####", ".....####.", "....###...", "...###....", "..###.....", ".###......",
                "##........",
            ]
            c = 0x527392
        case .sweat:
            rows = ["...#...", "...#...", "..###..", "..###..", ".#####.", "##+####", "#######", ".#####.", "..###.."]
            c = 0x399dd0
        default:
            rows = ["....###....", "..#######..", ".#########.", "###########", "###########", ".#########."]
            c = 0x859bb7
        }
        a.flatFace().pattern(12 - (rows.first?.count ?? 0) / 2, 9 - rows.count / 2, rows, ["#": c, "+": milk])
        return a
    }
}
