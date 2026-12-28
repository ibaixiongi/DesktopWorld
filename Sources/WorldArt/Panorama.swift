import CoreGraphics
import Foundation
import WorldCore

extension CityArt {
    /// The menu bar opens onto a little panorama just outside the island.
    public static func panorama(_ sky: SkyChoice) -> CGImage {
        let a = Pad(192, 56)
        let night = sky == .night
        let dusk = sky == .sunset
        let top: Ink = night ? 0x273268 : (dusk ? 0xffa57c : 0x86d5f0)
        let bottom: Ink = night ? 0x755890 : (dusk ? 0xffdd9f : 0xe0f8de)
        for y in 0..<56 { a.rect(0, y, a.w, 1, mix(top, bottom, Double(y / 4) / 13)) }
        var seed = Seed(421)
        if night {
            for _ in 0..<46 {
                let x = seed.int(1...190), y = seed.int(0...35)
                a.dot(x, y, 0xffe6a0)
            }
            a.oval(109, 13, 8, 8, 0xffedb0)
            a.oval(112, 10, 7, 7, mix(top, bottom, 0.16))
        } else {
            a.oval(114, 16, 12, 12, 0xffe58c)
            a.oval(114, 16, 9, 9, 0xfff5b9)
        }
        for (x, y, k) in [(0, 30, 7), (16, 33, 6), (98, 30, 5), (112, 32, 4), (128, 24, 4), (180, 13, 6), (192, 12, 9)] {
            let c: Ink = night ? 0x675687 : (dusk ? 0xffefca : 0xf9ffec)
            a.oval(x - k, y, k, k / 2, c)
            a.oval(x, y - 2, k, k, c)
            a.oval(x + k, y, k, k / 2, c)
            a.rect(x - k * 2, y + k / 2, 4 * k, 1, c)
        }
        for row in [0, 1] {
            for x in -6..<200 {
                let y = Int(43 + 3 * sin(Double(x) * 0.086) + 2 * sin(Double(x) * 0.21)) + 6 * row
                let c: Ink =
                    row == 0
                    ? (night ? 0x534d83 : (dusk ? 0xe69d80 : 0x76c7bb))
                    : (night ? 0x353769 : (dusk ? 0xc88165 : 0x60ac96))
                a.rect(x, y, 1, 56 - y, c)
            }
        }
        for x in stride(from: -4, through: 193, by: 9) {
            let y = seed.int(39...49)
            let color = seed.pick([0x5791a2, 0x5fabc0, 0x95bdbc] as [Ink])
            let c: Ink = night ? mix(color, 0x2c3063, 0.73) : (dusk ? mix(color, 0xbb7567, 0.54) : color)
            a.rect(x, y, 8, 18, c)
            a.rect(x + 2, y - 2, 4, 2, c)
            for i in stride(from: y + 2, through: 52, by: 3) {
                for k in [1, 4] {
                    if seed.int(1...5) > 2 { a.rect(x + k, i, 2, 2, night ? 0xffce70 : 0xd5ecdb) }
                }
            }
        }
        for x in stride(from: 0, through: 193, by: 4) {
            let y = seed.int(52...56)
            a.oval(x, y, 4, 4, night ? 0x182749 : (dusk ? 0x627952 : 0x257f6d))
            a.oval(x - 1, y - 1, 3, 3, night ? 0x29446a : (dusk ? 0x9da858 : 0x65b667))
            a.dot(x - 2, y - 2, night ? 0x6285ab : 0xbde271)
        }
        // Leave the top-right corner clear for the persistent Quit button.
        let b = Point(132, 39)
        for x in [b.x - 13, b.x + 7] {
            a.box(x - 2, 32, 7, 6, 0x3e5f7e)
            a.rect(x, 38, 3, 4, 0xff8843)
            a.rect(x, 38, 2, 2, lemon)
            a.rect(x, 44, 1, 2, milk)
        }
        let (f, s) = a.block(b, 23, 11, 21, .ivory)
        f.box(2, 2, 19, 14, 0x17435b, outline, cut: 2)
        f.rect(6, 5, 3, 5, inkSign)
        f.rect(14, 5, 3, 5, inkSign)
        f.rect(9, 11, 5, 2, inkSign)
        f.rect(8, 10, 1, 2, inkSign)
        f.rect(14, 10, 1, 2, inkSign)
        f.rect(4, 10, 3, 1, 0xff9b92)
        f.rect(16, 10, 3, 1, 0xff9b92)
        f.rect(3, 17, 4, 2, coral)
        f.rect(13, 17, 7, 1, outline)
        for i in stride(from: 2, through: 8, by: 2) { s.rect(i, 3, 1, 9, outline) }
        a.rect(b.x, 4, 2, 10, outline)
        a.oval(b.x + 1, 4, 2, 2, coral, outline)
        for (x, y) in [(100, 13), (152, 29), (109, 38)] {
            a.rect(x - 2, y, 5, 1, milk)
            a.rect(x, y - 2, 1, 5, milk)
        }
        return a.cgImage(scale: 2)
    }
}
