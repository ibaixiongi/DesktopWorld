import CoreGraphics
import Foundation
import WorldCore

enum MachineArt: Hashable {
    case battery(Int), antenna(Bool), stack(Int), speakers(Int), note(Int), pulse
    func draw() -> Pad {
        switch self {
        case .battery(let level):
            let a = Pad(39, 31, Point(19, 27))
            a.box(13, 22, 9, 8, 0x627594)
            a.box(7, 27, 21, 4, 0x92c4cb)
            a.box(31, 11, 7, 9, 0xf4bd71)
            a.box(1, 5, 33, 21, 0x875449, outline, cut: 3)
            a.box(1, 4, 33, 20, milk, outline, cut: 3)
            a.box(4, 7, 27, 14, 0x1f3c56)
            for i in 0..<4 {
                let c: Ink = i == 0 && level == 0 ? coral : (i < level ? 0x49dfa8 : 0x385770)
                a.rect(6 + i * 6, 9, 5, 10, c)
                a.rect(6 + i * 6, 9, 5, 2, mix(c, milk, 0.4))
            }
            if level > 0 {
                a.poly(
                    [Point(19, 0), Point(24, 0), Point(19, 11), Point(26, 11), Point(12, 26), Point(16, 16), Point(9, 16)],
                    lemon, outline)
                a.line(19, 2, 12, 14, shine)
                a.rect(13, 14, 6, 1, milk)
            } else {
                a.box(15, 8, 5, 9, coral)
                a.box(15, 17, 5, 4, coral)
            }
            return a
        case .antenna(let blink):
            let a = Pad(42, 41, Point(21, 39))
            a.box(17, 25, 8, 15, 0x8babca)
            a.rect(19, 27, 2, 11, milk)
            a.box(11, 36, 20, 4, 0x526482)
            a.box(1, 2, 40, 29, 0xb05053, outline, cut: 5)
            a.box(1, 0, 40, 29, blink ? 0xff8055 : coral, outline, cut: 5)
            a.box(4, 3, 34, 23, 0x412e4c, outline, cut: 3)
            let c: Ink = blink ? 0xffd382 : 0xff9973
            for j in 0..<3 {
                let span = 12 - j * 5, y = 6 + j * 6
                for i in -span...span {
                    let dy = abs(i * i) / 37
                    a.rect(18 + i, y + dy, 1, 3, c)
                }
            }
            a.oval(18, 21, 2, 2, c)
            for dx in -2...2 {
                for sign in [-1, 1] {
                    a.line(29 - 4 + dx, 18 - sign * 5, 29 + 4 + dx, 18 + sign * 5, abs(dx) == 2 ? 0x6d263c : shine)
                }
            }
            return a
        case .stack(let n):
            let a = Pad(50, 63, Point(26, 61))
            a.block(Point(25, 61), 23, 23, 4, .timber)
            for j in 0..<(2 + n) {
                let y = 58 - 10 * j
                if j < 3 {
                    a.crate(Point(25, y - 11), 11, bright: j % 2 == 0)
                    a.crate(Point(14, y - 5), 11)
                    a.crate(Point(36, y - 5), 11, bright: j % 2 == 1)
                }
                a.crate(Point(25, y), 11, bright: true)
            }
            if n == 2 {
                a.box(15, 1, 21, 15, coral, outline, cut: 3)
                for i in 0..<3 {
                    a.rect(19 + i * 5, 4, 3, 6, milk)
                    a.rect(19 + i * 5, 11, 3, 2, milk)
                }
            }
            return a
        case .speakers(let phase):
            let a = Pad(61, 37, Point(30, 35))
            a.box(1, 30, 59, 6, 0x463951)
            for x in [2, 44] {
                a.box(x, 8, 15, 24, 0x6e5d82)
                a.box(x + 1, 9, 13, 22, deep)
                a.oval(x + 7, 15, 4, 4, 0x6485aa)
                a.oval(x + 7, 15, 2, 2, 0x182341)
                a.oval(x + 7, 24, 5, 5, phase % 2 == 0 ? 0xe05495 : 0x7b93ce)
                a.oval(x + 7, 24, 3, 3, 0x2c304c)
                a.oval(x + 7, 24, 1, 1, inkGleam)
            }
            a.oval(30, 15, 14, 14, 0x41375e, deep)
            a.oval(30, 15, 11, 11, outline, 0x765987)
            a.oval(30, 15, 8, 8, outline, 0x5d4c78)
            a.oval(30, 15, 6, 6, 0xfa7f91)
            a.oval(30, 15, 2, 2, lemon)
            for i in 7...12 {
                let f = Double(phase) * Double.pi / 4
                a.rect(30 + Int(Double(i) * cos(f)), 15 + Int(Double(i) * sin(f)), 2, 1, inkGleam)
            }
            a.box(16, 24, 29, 10, 0x203459)
            for i in 0..<9 {
                let h = 2 + (i * 7 + phase * 3 + i * phase) % 6
                a.rect(17 + i * 3, 33 - h, 2, h, [lemon, 0xff76ae, 0x4dfec7][i % 3])
            }
            return a
        case .note(let n):
            let a = Pad(15, 17, Point(7, 8))
            let c: Ink = [0xfe7fa2, 0x55f5df, lemon][n % 3]
            a.oval(5, 12, 4, 3, c, outline)
            a.box(7, 1, 4, 12, c, outline, cut: 0)
            a.rect(8, 2, 2, 10, c)
            a.line(9, 2, 13, 5, outline)
            a.line(9, 3, 13, 6, c)
            a.line(9, 4, 13, 7, c)
            a.rect(4, 11, 2, 1, shine)
            return a
        case .pulse:
            let a = Pad(14, 9, Point(7, 4))
            a.line(1, 1, 12, 6, 0x00e8e7)
            a.line(6, 3, 12, 6, inkGleam)
            a.rect(10, 5, 3, 2, shine)
            return a
        }
    }
}

extension CityArt {
    public static func signal(_ signal: CitySignal) -> CGImage {
        let icon: MachineArt
        switch signal {
        case .charging: icon = .battery(3)
        case .offline: icon = .antenna(true)
        case .memory: icon = .stack(2)
        case .music: icon = .speakers(1)
        }
        return icon.draw().trimmed().cgImage()
    }
}
