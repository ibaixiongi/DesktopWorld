import Foundation
import WorldCore

enum Detail: Hashable {
    case puff(Int), steam(Int), sparkle(Int), star, heart, petal, leaf, beacon
    case spray(Int), spark(Int), duck(Int), fish(Int), bird(Int), cat(Int)
    case hook(Int), package, arrow, dust(Int), cloud, flag(Int), honk, wave(Int)
    case glow(Int, Ink, Bool)
    case shadow(Int, Int)
    case prize(Catch), sleepBubble(Int), drip(Int), envelope(Int)

    func draw() -> Pad {
        let a = Pad(90, 100, Point(44, 80)), b = a.anchor
        let x = b.x, y = b.y
        switch self {
        case let .glow(size, c, s): return Pad.halo(size, c, flat: s)
        case let .shadow(rx, ry):
            a.oval(x, y, rx, ry, alpha(0x312548, 86))
            a.oval(x, y, rx * 2 / 3, ry * 2 / 3, alpha(0x312548, 114))
        case let .puff(t):
            let size = 3 + t
            a.oval(x, y, size + 1, size, 0x9caac1)
            a.oval(x - 3, y - 1, size, size, 0xd5dce0)
            a.oval(x + 2, y - 2, size, size, 0xfff3d5)
            a.oval(x - 2, y - 4, size - 1, size - 1, 0xfffcf4)
        case let .steam(t):
            for j in [0, 1] {
                for i in 0...9 {
                    let dx = Int((sin(Double(t + i) * 0.6) * 1.6).rounded())
                    a.rect(x + dx + j * 6, y - i, 2, 1, alpha(milk, 226 - i * 12))
                }
            }
        case let .sparkle(t):
            a.rect(x - t, y, t * 2 + 1, 1, milk)
            a.rect(x, y - t, 1, t * 2 + 1, milk)
            a.dot(x, y, shine)
        case .star:
            a.oval(x, y, 2, 2, 0xf7e46b)
            a.dot(x, y, shine)
        case .heart:
            a.flatFace().pattern(
                x - 4, y - 6, [".##..##.", "########", "#.######", "########", ".######.", "..####..", "...##..."],
                ["#": 0xff4c72])
            a.bordered(0x893c56)
        case .prize(let caught):
            switch caught {
            case .fish:
                a.oval(x, y - 1, 5, 6, 0xff9741, outline)
                a.oval(x - 1, y - 3, 3, 2, milk)
                a.dot(x + 2, y - 3, deep)
                a.poly([b.offset(0, 3), b.offset(-4, 8), b.offset(3, 8)], coral, outline)
            case .mouse:
                a.box(x - 5, y - 6, 11, 14, 0xa1b7ce, outline, cut: 4)
                a.box(x - 4, y - 5, 8, 11, 0xf8f7d9, milk, cut: 3)
                a.rect(x, y - 5, 1, 5, outline)
                a.rect(x - 4, y, 9, 1, 0x566d81)
                a.rect(x - 1, y - 4, 3, 3, 0x4d8abe)
            case .boot:
                a.box(x - 4, y - 7, 9, 13, 0xe95b39, outline)
                a.box(x - 4, y + 1, 14, 6, 0xec673d, outline)
                a.rect(x - 5, y - 6, 10, 3, lemon)
                a.rect(x - 3, y + 5, 12, 2, deep)
                a.rect(x - 1, y - 2, 2, 5, 0xff9652)
            case .disk:
                a.box(x - 6, y - 6, 13, 13, 0x565787, outline)
                a.rect(x - 4, y - 5, 7, 4, 0xa2b7cd)
                a.rect(x, y - 5, 2, 3, outline)
                a.rect(x - 4, y + 1, 9, 5, milk)
                a.rect(x - 3, y + 2, 6, 1, coral)
            }
        case .sleepBubble(let n):
            a.oval(x, y, 2 + n, 2 + n, alpha(0x96dcfa, 144), 0xd9fffe)
            a.rect(x - n, y - n, 2, 1, shine)
        case .drip(let n):
            a.rect(x, y - 3 - n, 1, 4 + n, 0x4fd6ff)
            a.oval(x, y, 2, 2, 0x63dbf2, 0x3087b1)
            a.dot(x - 1, y - 1, milk)
        case .envelope(let frame):
            for dir in [-1, 1] {
                let dy = [-7, -3, 2, -3][frame]
                let w = b.offset(20 * dir, dy)
                a.poly([b.offset(7 * dir, -3), w, w.offset(-2 * dir, 5), b.offset(6 * dir, 5)], milk, outline)
                a.line(b.offset(12 * dir, 0), w.offset(-2 * dir, 2), 0xe4976c)
            }
            a.box(x - 11, y - 7, 23, 16, 0xffe0a3, outline)
            a.poly([b.offset(-9, 6), b.offset(0, -2), b.offset(9, 6)], 0xffcf8e, 0xb56852)
            a.poly([b.offset(-10, -6), b.offset(0, 2), b.offset(10, -6)], milk, 0xd38661)
            a.oval(x, y + 1, 3, 3, coral, 0x9b3c48)
            a.rect(x - 1, y - 1, 2, 2, 0xffd684)
        case .petal:
            a.rect(x, y, 3, 2, 0xff97b4)
            a.rect(x + 2, y - 1, 2, 2, 0xffc2c6)
        case .leaf:
            a.rect(x, y, 3, 1, 0xbadf61)
            a.rect(x + 2, y - 1, 2, 1, 0x57b961)
        case .beacon:
            a.oval(x, y, 3, 3, 0xff5e4a)
            a.oval(x - 1, y - 1, 1, 1, milk)
        case let .spray(t):
            for dir in [-1, 1] {
                for i in 0...17 {
                    let height = i * (i - 11) / 8
                    let c: Ink = i % 4 == t ? 0xffffff : 0x5ae0f6
                    let q = b.offset(dir * (6 + i), height)
                    a.dot(q, c)
                    if i < 14 && i % 4 != (t + 2) % 4 { a.dot(q.offset(0, 1), inkGleam) }
                }
                a.rect(x + dir * 22 - 3, y + 13, 6, 1, inkGleam)
                a.dot(x + dir * 26, y + 10 + t, shine)
            }
        case let .spark(k):
            for i in 0...5 {
                let angle = Double(i) * Double.pi / 3
                let pt = b.offset(Int(cos(angle) * Double(3 + k * 3)), Int(sin(angle) * Double(3 + k * 3)) + k * k)
                a.rect(pt.x, pt.y, 2, 2, i % 2 == 0 ? lemon : coral)
            }
        case let .duck(phase):
            a.rect(x - 7, y, 12, 1, inkGleam)
            a.oval(x, y - 3, 5, 3, 0xffdf6b, outline)
            a.box(x, y - 9 - phase, 7, 7, lemon, outline, cut: 2)
            a.dot(x + 4, y - 7 - phase, outline)
            a.rect(x + 5, y - 5 - phase, 3, 2, 0xe96739)
            a.rect(x - 4, y - 4, 4, 2, milk)
            a.rect(x - 7, y - 5, 3, 2, lemon)
        case let .fish(k):
            a.oval(x, y, 5, 2, 0xeb7748)
            a.rect(x - 7, y - 2 + k, 3, 3, 0xff8e54)
            a.rect(x - 2, y - 1, 2, 3, milk)
        case let .bird(k):
            let q = [Point(5, -4), Point(6, -2), Point(6, 0), Point(5, 2)][k]
            for dir in [-1, 1] {
                let pt = b.offset(q.x * dir, q.y)
                a.line(b, pt, 0x49526d)
                a.line(b.offset(0, -1), pt.offset(0, -1), shine)
            }
            a.rect(x - 1, y - 1, 3, 3, milk)
        case let .cat(t):
            a.box(x - 7, y - 7, 11, 7, 0xffa14e, outline, cut: 2)
            a.rect(x - 5, y - 6, 2, 3, 0xc86238)
            a.rect(x - 2, y - 6, 2, 3, 0xc86238)
            a.box(x - 2, y - 10, 10, 9, 0xffb458, outline, cut: 2)
            a.poly([b.offset(-2, -7), b.offset(-2, -12), b.offset(2, -9)], 0xffb458, outline)
            a.poly([b.offset(4, -9), b.offset(7, -12), b.offset(7, -7)], 0xffb458, outline)
            a.rect(x + 1, y - 6, t == 3 ? 2 : 1, t == 3 ? 1 : 2, deep)
            a.rect(x + 5, y - 6, t == 3 ? 2 : 1, t == 3 ? 1 : 2, deep)
            a.rect(x + 2, y - 4, 3, 2, milk)
            a.dot(x + 3, y - 4, 0x733858)
            for k in [-5, 2] { a.rect(x + k + (t % 2 == 1 ? 1 : 0), y - 1, 3, 2, outline) }
            a.path([b.offset(-7, -4), b.offset(-10, -7), b.offset(-10 + t % 2, -11)], outline)
            a.line(x - 7, y - 5, x - 10 + t % 2, y - 10, 0xf8944e)
        case let .hook(length):
            a.rect(x - 1, y - length, 1, length, outline)
            a.rect(x + 2, y - length, 1, length, 0x74604f)
            a.box(x - 4, y - 3, 10, 6, lemon)
            a.rect(x - 2, y - 2, 2, 4, outline)
            a.rect(x + 2, y - 2, 2, 4, outline)
            a.path([b.offset(0, 2), b.offset(0, 6), b.offset(2, 7), b.offset(4, 5)], outline)
        case .package: a.crate(b, 9, bright: true)
        case .arrow:
            a.flatFace().pattern(
                x - 6, y - 10,
                [
                    "##.........##", "####.....####", "######.######", ".###########.", "...#######...", ".....###.....",
                    "......#......",
                ], ["#": lemon])
            a.bordered()
        case let .dust(k):
            for i in 0..<4 {
                a.oval(x + (i % 2 == 0 ? -1 : 1) * (2 + 3 * k + i * 2), y - i - k, 3, 2, 0xfbe0ac)
            }
        case .cloud:
            a.oval(x - 17, y, 12, 5, 0xcee9f2)
            a.oval(x + 10, y, 18, 5, 0xd6edf3)
            a.oval(x - 8, y - 4, 10, 8, 0xe7f8fa)
            a.oval(x + 4, y - 5, 11, 7, 0xfffaf2)
            a.oval(x + 18, y - 2, 7, 4, 0xf6fbf8)
            a.rect(x - 18, y, 35, 4, 0xf1f8ff)
        case let .flag(k):
            for i in 0..<19 {
                let l = Int((sin(Double(i + k * 3) * 0.35) * 1.3).rounded())
                a.rect(x + i, y + l, 1, 11, outline)
                a.rect(x + i, y + l + 1, 1, 9, i == 1 || i == 18 ? 0xac4448 : 0xf35449)
                if (5...13).contains(i) {
                    let inset = abs(9 - i), drop = inset == 0 || inset == 4 ? 1 : 0
                    a.rect(x + i, y + l + 2 + drop, 1, 7 - inset - drop, milk)
                }
            }
        case .honk:
            a.line(x, y, x + 3, y - 5, lemon)
            a.line(x + 2, y + 1, x + 7, y - 1, lemon)
            a.rect(x - 3, y - 6, 1, 5, lemon)
            a.bordered(0x8c413e)
        case let .wave(phase):
            a.rect(x - 3 - phase, y, 6 + phase * 2, 1, 0x99e6dc)
            a.rect(x + 4 - phase, y + 2, 3, 1, inkGleam)
        }
        return a
    }
}
