import Foundation
import WorldCore

enum Prop: Hashable {
    case lamp, bench, trash, signal, arrow, fence(Int), parasol, cart, hydrant, dock
    case barrier, crate, bollard, kiosk, swing, board, bike
}

enum Props {
    static func draw(_ item: Prop) -> Pad {
        let a = Pad(90, 72, Point(45, 58)), b = a.anchor
        switch item {
        case .lamp:
            a.box(b.x - 3, b.y - 5, 7, 6, 0x506480, outline)
            a.rect(b.x - 1, b.y - 24, 3, 21, outline)
            a.rect(b.x, b.y - 21, 1, 16, 0x7d94a4)
            a.rect(b.x - 3, b.y - 22, 7, 2, outline)
            a.box(b.x - 4, b.y - 30, 9, 9, inkLight, outline, cut: 2)
            a.rect(b.x - 2, b.y - 29, 3, 6, milk)
            a.rect(b.x - 5, b.y - 30, 11, 2, outline)
            a.rect(b.x - 3, b.y - 32, 7, 2, 0x405576)
            a.rect(b.x - 1, b.y - 34, 3, 3, outline)
        case .bench:
            for x in [-10, 8] {
                let p = b.offset(x, x / 2 - 5)
                a.rect(p.x, p.y - 11, 2, 15, outline)
                a.rect(p.x - 5, p.y, 2, 7, outline)
            }
            for i in 0...2 {
                let p = b.offset(-12, -22 + i * 3)
                let f = Face(a, p, slope: 1)
                f.rect(0, 0, 25, 3, outline)
                f.rect(1, 0, 23, 2, 0xf5954b)
                f.rect(1, 0, 23, 1, 0xffcd65)
            }
            a.block(b.offset(6, 4), 24, 7, 2, .timber)
            a.line(b.offset(4, 1), b.offset(-18, -10), 0xa75e49)
        case .trash:
            let (f, r) = a.block(b, 8, 8, 10, .teal)
            f.rect(3, 4, 3, 3, milk)
            r.rect(1, 3, 6, 2, 0x16506a)
            a.block(b.offset(0, -9), 9, 9, 2, .navy)
            a.roof(b.offset(0, -13), 5, 5, deep)
        case .signal:
            a.rect(b.x - 1, b.y - 19, 3, 20, outline)
            a.rect(b.x, b.y - 14, 1, 12, 0x829aaa)
            a.box(b.x - 3, b.y - 28, 7, 15, 0x474e66)
            for i in 0...2 { a.oval(b.x, b.y - 25 + i * 4, 1, 1, [0xf7534c, 0xffcb55, 0x499872][i]) }
            a.box(b.x - 2, b.y - 3, 5, 4, 0x556480)
        case .arrow:
            a.rect(b.x - 1, b.y - 19, 3, 20, outline)
            a.rect(b.x, b.y - 14, 1, 12, 0x898fa4)
            a.box(b.x - 6, b.y - 22, 13, 10, 0x4073ae, outline, cut: 2)
            a.flatFace().pattern(
                b.x - 4, b.y - 20, ["....#....", "....##...", "########.", "#########", "....###..", "....##..."], ["#": milk])
        case let .fence(length):
            for i in [0, 5] {
                a.line(b.offset(-length / 2, -length / 4 - 3 - i), b.offset(length / 2, length / 4 - 3 - i), outline)
                a.line(b.offset(-length / 2, -length / 4 - 4 - i), b.offset(length / 2, length / 4 - 4 - i), 0xffecb1)
            }
            for j in stride(from: -length / 2, through: length / 2, by: 8) {
                a.box(b.x + j - 1, b.y - 11 + j / 2, 4, 12, 0xb76b45)
                a.rect(b.x + j, b.y - 10 + j / 2, 2, 2, 0xffdb93)
            }
        case .parasol:
            a.rect(b.x - 1, b.y - 21, 3, 21, outline)
            a.rect(b.x, b.y - 20, 1, 18, 0xe7b981)
            for x in [-9, 9] {
                a.oval(b.x + x, b.y, 4, 2, 0xbf6244, outline)
            }
            a.oval(b.x, b.y - 6, 9, 4, 0xffdd88, outline)
            for x in [-6, 4] { a.box(b.x + x, b.y - 10, 4, 4, milk) }
            let p = b.offset(0, -25)
            for k in 0..<8 {
                let x = Int((15 * cos(Double(k) * Double.pi / 4)).rounded())
                let y = Int((6 * sin(Double(k) * Double.pi / 4)).rounded())
                let xx = Int((15 * cos(Double(k + 1) * Double.pi / 4)).rounded())
                let yy = Int((6 * sin(Double(k + 1) * Double.pi / 4)).rounded())
                let c: Ink = k % 2 == 1 ? milk : 0x3ebfa3
                a.poly([p, p.offset(x, 8 + y), p.offset(xx, 8 + yy)], c, 0x56505d)
            }
            a.oval(p.x, p.y, 2, 2, lemon, outline)
        case .cart:
            for dx in [-7, 6] { a.oval(b.x + dx, b.y - 2, 3, 3, 0xc1beb5, outline) }
            a.box(b.x - 13, b.y - 12, 27, 10, 0xffbb53)
            a.rect(b.x - 11, b.y - 11, 23, 2, 0xffda75)
            for x in [-10, 9] { a.rect(b.x + x, b.y - 23, 2, 11, outline) }
            for j in 0...3 {
                a.box(b.x - 9 + j * 5, b.y - 17, 5, 6, [0xff7c58, milk, 0xffcf50, 0xa6e86e][j])
            }
            a.box(b.x - 15, b.y - 27, 31, 9, 0xe65649, outline, cut: 3)
            for k in 0...3 { a.rect(b.x - 13 + k * 7, b.y - 26, 4, 6, milk) }
            a.rect(b.x - 14, b.y - 21, 29, 1, 0x92505a)
            a.flatFace().pattern(
                b.x - 4, b.y - 10, ["..#..#..", "..#..#..", "########", ".######.", "..####.."], ["#": 0xb44742])
        case .hydrant:
            a.box(b.x - 3, b.y - 11, 7, 12, 0xea5540, outline, cut: 2)
            a.rect(b.x - 1, b.y - 9, 1, 8, 0xffab5b)
            a.box(b.x - 5, b.y - 8, 11, 4, coral)
            a.box(b.x - 2, b.y - 9, 5, 5, 0xff9a50)
        case .dock:
            for i in [Point(-16, -8), Point(0, 0), Point(12, -6)] {
                a.rect(b.x + i.x - 2, b.y + i.y - 7, 5, 11, outline)
                a.rect(b.x + i.x - 1, b.y + i.y - 6, 3, 9, 0x99574b)
            }
            let deck = b.offset(0, -4)
            a.block(deck, 24, 14, 3, .timber)
            for i in stride(from: 2, through: 22, by: 4) {
                a.line(deck.offset(-i, -i / 2), deck.offset(-i + 14, -i / 2 - 7), 0xae6945)
                a.line(deck.offset(-i, -i / 2 - 1), deck.offset(-i + 14, -i / 2 - 8), 0xffdd8b)
            }
            for v in [Point(-22, -11), Point(12, -6)] {
                a.box(deck.x + v.x - 2, deck.y + v.y - 5, 5, 7, 0xac5b45)
                a.oval(deck.x + v.x, deck.y + v.y - 5, 3, 1, 0xffba5a, outline)
            }
        case .barrier:
            for x in [-8, 7] { a.box(b.x + x - 1, b.y + x / 2 - 7, 4, 8, 0x707b91) }
            let f = Face(a, b.offset(-11, -17), slope: 1)
            f.box(0, 0, 23, 8, 0xfa8337)
            for x in [2, 8, 14] { for j in 1...6 { f.rect(x + j / 2, j, 3, 1, milk) } }
        case .crate: a.crate(b, 9, bright: true)
        case .bollard:
            a.box(b.x - 2, b.y - 6, 5, 7, lemon)
            a.rect(b.x - 1, b.y - 3, 3, 2, 0x4a4562)
        case .kiosk:
            let (f, r) = a.block(b, 12, 8, 19, .rust)
            f.box(2, 2, 9, 9, 0x35657a)
            for i in 0..<3 { f.rect(3 + i * 2, 4, 1, 4, [coral, milk, lemon][i]) }
            f.rect(2, 13, 6, 2, outline)
            r.rect(1, 3, 5, 12, milk)
            r.rect(2, 5, 3, 7, coral)
        case .swing:
            for x in [-7, 6] { a.rect(b.x + x, b.y - 31, 1, 30, 0x50364a) }
            a.box(b.x - 9, b.y - 2, 18, 4, 0xfda84f)
        case .board:
            a.box(b.x - 6, b.y - 14, 13, 15, 0xffb569)
            a.rect(b.x - 4, b.y - 12, 9, 10, 0x2b655f)
            a.rect(b.x - 3, b.y - 10, 7, 1, milk)
            a.rect(b.x - 2, b.y - 8, 5, 1, milk)
            a.rect(b.x - 2, b.y - 5, 3, 1, lemon)
        case .bike:
            for x in [-6, 6] {
                a.oval(b.x + x, b.y - 4, 5, 4, 0x98adb4, outline)
                a.oval(b.x + x, b.y - 4, 3, 2, 0xffdb9c)
            }
            a.path([b.offset(-6, -4), b.offset(-2, -10), b.offset(4, -10), b.offset(6, -4), b.offset(-5, -4)], 0xd74341)
            a.line(b.offset(-2, -12), b.offset(0, -4), outline)
            a.rect(b.x - 5, b.y - 13, 5, 2, outline)
            a.line(b.offset(6, -4), b.offset(3, -15), outline)
            a.rect(b.x + 2, b.y - 16, 5, 2, outline)
        }
        return a
    }
}
