import CoreGraphics
import Foundation
import WorldCore

extension CityArt {
    public static func statusIcon() -> CGImage {
        let a = Pad(21, 18)
        a.flatFace().pattern(
            0, 0,
            [
                "...............##....",
                "...............##....",
                "..............##.....",
                "...###############...",
                "..#################..",
                "..##.............##..",
                "..##...##...##...##..",
                "..##...##...##...##..",
                "..##...##...##...##..",
                "..##.............##..",
                "..##....#####....##..",
                "..##.............##..",
                "..#################..",
                "..############..###..",
                "...###############...",
                ".....##.......##.....",
                "....####.....####....",
                ".....................",
            ], ["#": 0x111111])
        return a.cgImage()
    }
    public static func icon() -> CGImage {
        let a = Pad(128, 128)
        for y in 10...121 {
            for x in 8...119 {
                let dx = max(0, abs(x - 64) - 31)
                let dy = max(0, abs(y - 65) - 31)
                let d = dx * dx + dy * dy
                if d <= 25 * 25 { a.dot(x, y, 0x233a62) }
                if d <= 24 * 24 { a.dot(x, y, 0x317caa) }
                if d <= 23 * 23 {
                    let tint = mix(0x55bacb, 0x3a67aa, Double(y - 10) / 111)
                    a.dot(x, y, tint)
                }
            }
        }
        a.rect(36, 11, 55, 1, 0x92f4e2)
        let base = Point(67, 106)
        a.oval(66, 103, 40, 8, 0x235387)
        a.oval(68, 102, 32, 6, 0x213f75)
        a.block(base, 48, 28, 7, .navy)
        let (front, side) = a.block(base.offset(0, -6), 48, 28, 53, Paint(0xfff7dc, 0xffdda4, 0xc58864))
        front.rect(1, 0, 46, 3, milk)
        front.rect(1, 2, 2, 45, milk)
        front.rect(45, 2, 2, 49, 0xf0ad70)
        front.box(4, 4, 40, 37, 0xa96c57, 0x8b5861, cut: 5)
        front.box(5, 5, 38, 35, 0x294961, outline, cut: 5)
        front.box(7, 7, 34, 30, 0x203851, 0x397479, cut: 4)
        front.rect(10, 10, 5, 2, 0x5d9396)
        front.rect(10, 12, 2, 4, 0x5d9396)
        for u in [15, 29] {
            front.box(u, 14, 5, 9, inkSign, inkSign)
            front.rect(u + 1, 15, 2, 2, shine)
            front.rect(u - 3, 24, 5, 2, 0xff8f94)
        }
        front.pattern(18, 26, ["##........##", "###......###", ".##########.", "..########.."], ["#": inkSign])
        front.box(23, 44, 20, 4, deep, 0xc38767, cut: 1)
        front.rect(6, 45, 7, 2, coral)
        front.rect(6, 47, 7, 2, lemon)
        front.rect(6, 49, 7, 2, 0x4fa893)
        side.rect(2, 1, 2, 51, 0xf9c084)
        for i in stride(from: 7, through: 23, by: 4) {
            side.rect(i, 9, 2, 21, 0x653e54)
            side.rect(i + 1, 10, 1, 19, 0x442e48)
            side.rect(i, 39, 2, 7, 0xa1614f)
        }
        let p = base.offset(-3, -69)
        a.roof(p, 22, 6, 0xb57362, 0xfcca91)
        a.roof(p.offset(0, -1), 20, 4, 0x88495a)
        a.rect(80, 15, 4, 22, outline)
        a.rect(81, 17, 2, 18, 0xa4ccde)
        a.oval(82, 15, 7, 7, 0xce4848, outline)
        a.oval(81, 13, 5, 4, 0xff6c58)
        a.rect(79, 11, 3, 2, milk)
        for (x, y) in [(18, 60), (104, 76), (37, 98), (100, 34)] {
            a.rect(x - 4, y, 9, 1, milk)
            a.rect(x, y - 4, 1, 9, milk)
            a.rect(x - 1, y - 1, 3, 3, milk)
        }
        return a.cgImage(scale: 8)
    }

    public static func portrait(_ id: Int, pose: Pose = .wave, phase: Int = 1, scale: Int = 2) -> CGImage {
        let pad = Pad(32, 30)
        let who = min(Profile.all.count - 1, max(0, id))
        pad.paste(Citizens.draw(who, pose, phase), at: Point(15, 26))
        return pad.cgImage(scale: scale)
    }
    public static func portraitInAction(_ r: Resident) -> CGImage {
        let a = Pad(44, 44)
        let wide = [.haul, .collect, .fish, .reel].contains(r.pose)
        let x = wide ? 11 : ([.carry, .hammer, .pack].contains(r.pose) ? 17 : 22)
        let feet = Point(x, r.pose == .reel ? 38 : 34)
        let phase = Int(r.poseTime * 3) % 4
        a.oval(22, 34, 23, 6, 0x8ad2b6)
        a.rect(0, 34, 44, 10, 0x8ad2b6)
        a.oval(x, 34, 10, 2, 0x62ae9c)
        if r.pose == .fish || r.pose == .reel {
            a.rect(21, 32, 23, 12, 0x4bbfc5)
            a.rect(27, 37, 6, 1, inkGleam)
            a.rect(36, 41, 6, 1, inkGleam)
        }
        a.paste(Citizens.draw(r.id, r.visiblePose, phase), at: feet)
        if r.pose == .reel { a.paste(Detail.prize(r.prize).draw(), at: feet.offset(22, -14)) }
        if r.pose == .romance { a.paste(Detail.heart.draw(), at: feet.offset(10, -20)) }
        if let icon = r.responseIcon {
            a.paste(Citizens.bubble(icon), at: Point(31, 21))
        } else if r.pose == .nap {
            a.paste(Citizens.bubble(.zzz), at: feet.offset(8, -12))
        }
        return a.cgImage(scale: 2)
    }
    public static func structure(_ place: Landmark) -> CGImage {
        Buildings.art(place).trimmed().cgImage(scale: 2)
    }
    public static func eventIcon(_ kind: EventKind) -> CGImage {
        let a = Pad(32, 30)
        switch kind {
        case .copy:
            a.crate(Point(16, 27), 13, bright: true)
            a.rect(7, 5, 6, 2, milk)
        case .trash:
            a.oval(17, 13, 10, 9, 0x44516f, outline)
            a.box(13, 3, 8, 5, 0x617490)
            a.rect(14, 8, 5, 1, lemon)
            a.rect(10, 11, 2, 6, 0x7588a1)
            a.box(4, 14, 24, 11, 0x40b993)
            a.rect(5, 16, 22, 2, 0x7ad694)
            a.rect(13, 18, 7, 5, milk)
            a.rect(16, 19, 1, 3, 0x20a774)
            a.rect(15, 20, 3, 1, 0x20a774)
            for x in [9, 23] {
                a.oval(x, 25, 3, 3, outline)
                a.dot(x, 25, milk)
            }
        case .download:
            a.oval(10, 14, 8, 7, 0x6bd5f4, outline)
            a.oval(17, 10, 8, 8, 0x6bd5f4, outline)
            a.oval(23, 15, 7, 6, 0x6bd5f4, outline)
            a.rect(7, 11, 16, 10, 0x6bd5f4)
            a.rect(13, 7, 5, 5, 0x6bd5f4)
            a.rect(13, 5, 5, 2, milk)
            let arrow = Pad(18, 18)
            arrow.flatFace().pattern(
                2, 1,
                [
                    ".....####.....", ".....####.....", ".....####.....", ".....####.....",
                    ".....####.....", ".....####.....", "##############", ".############.", "..##########..", "...########...",
                    "....######....", ".....####.....", "......##......",
                ], ["#": milk])
            arrow.bordered()
            a.paste(arrow, at: Point(7, 11))
        case .launch:
            let (f, r) = a.block(Point(15, 27), 12, 11, 13, .blue)
            f.window(2, 3, 8, 7)
            r.window(2, 3, 7, 7)
            a.block(Point(15, 14), 13, 12, 2, .butter)
            a.box(12, 1, 8, 8, 0xffb43b)
            a.rect(14, 2, 3, 4, milk)
        case .cpu:
            a.paste(Traffic.draw(0, uphill: false, loaded: false, rolling: false), at: Point(16, 21))
            a.rect(26, 1, 3, 6, coral)
            a.rect(26, 9, 3, 3, coral)
        case .idle:
            a.oval(15, 24, 13, 4, milk, outline)
            a.oval(24, 16, 6, 6, milk, outline)
            a.oval(24, 16, 3, 3, 0xf3ac6f, outline)
            a.box(5, 9, 19, 16, 0xffdcab, outline, cut: 5)
            a.oval(14, 10, 9, 3, milk, outline)
            a.oval(14, 10, 7, 2, 0x8b534c)
            a.paste(Detail.heart.draw(), at: Point(14, 21))
            a.rect(10, 3, 2, 3, 0xab8991)
            a.rect(16, 1, 2, 4, 0xab8991)
        }
        return a.cgImage(scale: 2)
    }
}
