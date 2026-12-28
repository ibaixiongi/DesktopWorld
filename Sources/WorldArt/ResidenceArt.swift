import CoreGraphics
import Foundation
import WorldCore

extension CityArt {
    public static let furnishings: [UInt32] = [0xff8174, 0xf1ad46, 0x4aba97, 0x8795e2]

    /// A miniature cutaway, lit separately from the street outside.
    public static func room(_ resident: Resident, hour: Double = 12, weather: Weather = .clear, phase: Int = 0) -> CGImage {
        let a = Pad(168, 110)
        let id = resident.id, f = phase & 3
        let night = hour < 6 || hour > 18.5
        let accent = furnishings[resident.history.decor]
        let shade = mix(accent, 0x542d54, 0.38), linen = mix(accent, milk, 0.57)
        let palette = Paint(linen, accent, shade)
        let b = Point(84, 106)
        a.oval(84, 83, 58, 18, alpha(0x4c3e67, 37))
        a.block(b, 62, 62, 6, Paint(0xffcd8d, 0xb97354, 0x8e5660))
        let front = b.offset(0, -6)
        for j in stride(from: 4, to: 62, by: 6) {
            let start = front.offset(-j, -j / 2)
            a.line(start, start.offset(62, -31), 0xe7a06b)
            a.line(start.offset(0, -1), start.offset(62, -32), 0xffe5aa)
            for i in stride(from: ((j / 6) % 2) * 8 + 6, to: 56, by: 17) {
                let p = start.offset(i, -i / 2)
                a.line(p, p.offset(-5, -2), 0xefad72)
            }
        }
        let left = Face(a, Point(22, 36), slope: -1)
        let right = Face(a, Point(84, 5), slope: 1)
        for (index, wall) in [left, right].enumerated() {
            let wallpaper: Ink = index == 0 ? 0xffe8b9 : 0xf3c8a4
            wall.box(-1, -1, 65, 36, wallpaper)
            wall.rect(1, 0, 61, 2, 0xb0715e)
            wall.rect(1, 3, 61, 1, milk)
            wall.rect(1, 30, 61, 3, 0xb46d4e)
            for k in stride(from: 4, to: 62, by: 5) {
                wall.rect(k, 5, 1, 25, mix(wallpaper, shade, 0.1))
                wall.rect(k, 17, 1, 3, mix(wallpaper, shade, 0.32))
                wall.dot(k - 1, 18, mix(wallpaper, shade, 0.2))
            }
            wall.rect(1, 0, 2, 34, 0x8b5550)
            wall.rect(61, 0, 2, 34, 0x8b5550)
        }
        left.box(14, 5, 33, 24, 0xaf745d, outline, cut: 1)
        let sky: Ink = night ? 0x30467c : (weather.wet ? 0x829cb0 : 0x6fc9ee)
        left.rect(16, 7, 29, 19, sky)
        for x in 16...44 {
            let height = (x / 5 * 7) % 6 + 2
            left.rect(x, 26 - height, 1, height, night ? 0x253159 : 0x649cbf)
            if x % 2 == 0 { left.dot(x, 25 - height / 2, night ? inkLight : inkGleam) }
        }
        for i in 0...10 {
            let x = 17 + (i * 19) % 26, y = 8 + (i * 7 + f) % 10
            if weather == .snow {
                left.rect(x, y, 2, 2, shine)
            } else if weather.wet {
                left.line(x, y, x - 1, y + 2, inkGleam)
            } else if night {
                left.dot(x, 9 + (i * 7) % 10, milk)
            }
        }
        if weather == .clear { left.rect(35, 10, 5, 5, night ? milk : lemon) }
        left.rect(30, 6, 2, 21, 0x764d4d)
        left.rect(15, 15, 31, 1, 0x764d4d)
        left.box(12, 26, 37, 4, 0xffc787)
        for x in [12, 42] {
            left.box(x, 5, 7, 21, accent, shade, cut: 1)
            left.rect(x + 2, 6, 1, 18, linen)
            left.rect(x, 18, 7, 2, milk)
        }
        // One framed picture and a high shelf for each resident's books.
        right.box(8, 7, 15, 19, 0xfaf4de, 0x724757)
        right.rect(10, 9, 11, 11, 0x75c2cd)
        right.rect(16, 10, 3, 3, lemon)
        for x in 0..<11 {
            let h = 1 + abs(5 - x)
            right.rect(x + 10, 20 - h, 1, h, 0x5a9672)
        }
        right.rect(12, 22, 7, 1, 0x986552)
        right.box(27, 17, 29, 4, 0xd48b59, outline)
        for i in 0..<7 {
            let h = 5 + (i * 3 + id) % 6
            right.box(29 + 3 * i, 18 - h, 4, h, [accent, 0x4e9c96, 0xf7944b, 0x756bbb][i % 4], 0x5c4151)
            right.rect(30 + 3 * i, 14, 2, 1, milk)
        }
        a.wire(Point(26, 35), Point(83, 7), 10, 0x9a5c52, bulbs: true)
        a.wire(Point(84, 7), Point(142, 35), 7, 0x9a5c52, bulbs: true)
        // Knotted rug, bed and folded sheets.
        a.roof(Point(86, 96), 26, 30, shade, outline)
        a.roof(Point(86, 94), 22, 26, linen)
        a.roof(Point(86, 92), 18, 22, accent)
        a.roof(Point(89, 87), 9, 10, milk)
        a.roof(Point(89, 85), 6, 6, accent)
        let bed = Point(53, 79)
        a.block(bed, 20, 32, 6, .timber)
        a.block(bed.offset(0, -6), 20, 32, 4, .ivory)
        a.block(bed.offset(0, -10), 20, 20, 2, palette)
        for i in [3, 7, 16] { a.line(53 + i, 67 - i / 2, 33 + i, 57 - i / 2, milk) }
        a.block(bed.offset(21, -20), 14, 8, 3, Paint(shine, milk, 0xebb48c))
        a.block(bed, 20, 2, 10, .timber)
        for p in [bed, bed.offset(-20, -10)] { a.box(p.x - 2, p.y - 14, 4, 15, 0xd48a5e) }
        // A different desk display for every profession.
        let desk = Point(117, 78)
        for p in [desk, desk.offset(-21, -10), desk.offset(20, -10)] { a.box(p.x - 1, p.y - 12, 3, 13, 0x955154) }
        a.block(desk.offset(0, -10), 24, 22, 4, .timber)
        workbench(a, id: id, at: desk.offset(-1, -21), accent: accent, phase: f)
        if resident.history.coffees > 0 {
            a.box(102, 52, 5, 5, milk)
            a.box(105, 50, 7, 8, accent)
            a.rect(106, 51, 5, 2, 0x884b47)
            a.rect(106, 54, 2, 3, shine)
            a.line(108, 48, 107 + f % 2, 45 - f, shine)
        }
        a.block(Point(131, 78), 9, 8, 7, .rust)
        a.oval(130, 62, 6, 8, 0x439774, outline)
        a.oval(127, 63, 4, 5, 0x71cf65)
        a.oval(133, 59, 3, 5, 0x97df66)
        a.rect(131, 55, 3, 2, lemon)
        if resident.indoors {
            let poses: [Pose] = [.pack, .read, .hammer, .sip, .wave, .read, .nap, .watch, .dance, .cheer, .sip, .read]
            let p = Point(84, 80)
            a.oval(p.x, p.y, 10, 3, shade)
            a.paste(Citizens.draw(id, poses[id], f), at: p, mirror: id % 3 == 0)
        } else {
            a.paste(Detail.cat(f).draw(), at: Point(86 + f, 82), mirror: true)
        }
        a.paste(Pad.halo(14, lemon, flat: false), at: Point(136, 41), opacity: night ? 0.86 : 0.38)
        return a.cgImage(scale: 2)
    }

    private static func workbench(_ a: Pad, id: Int, at p: Point, accent: Ink, phase: Int) {
        let x = p.x, y = p.y
        switch id {
        case 0:
            a.crate(p, 10, bright: true)
            a.crate(p.offset(7, -5), 7)
        case 1, 4, 5:
            a.block(p, 7, 7, 7, .blue)
            for i in -2...2 {
                let h = 13 + (id + i * 3 + 15) % 8
                a.line(x, y - 6, x + i * 4, y - h, 0x3c7759)
                a.oval(x + i * 4, y - h, 3, 3, id == 5 ? 0x69c961 : (id == 4 ? 0xff6289 : 0x9cdc46), outline)
                a.rect(x + i * 4 - 1, y - h, 2, 2, id == 4 ? lemon : milk)
            }
        case 2, 9:
            a.block(p, 8, 8, 6, .steel)
            a.box(x - 9, y - 20, 19, 14, 0x343c66)
            a.box(x - 7, y - 18, 15, 10, 0x4488b8)
            for i in 0..<3 { a.rect(x - 5, y - 16 + i * 3, 5 + (i + phase) % 5, 1, inkSign) }
            if id == 9 {
                a.oval(x + 9, y - 8, 5, 5, 0xa0c5dc, outline)
                a.rect(x + 8, y - 9, 3, 3, outline)
            }
        case 3:
            for i in [0, 1, 2] {
                a.oval(x - 5 + 5 * i, y - 5 - i % 2 * 6, 6, 4, 0xf7ab48, outline)
                a.rect(x - 7 + 5 * i, y - 7 - i % 2 * 6, 5, 1, milk)
            }
        case 6:
            a.oval(x, y - 7, 8, 8, 0xef9370, outline)
            a.oval(x, y - 7, 6, 6, milk, outline)
            a.line(x, y - 7, x, y - 12, outline)
            a.line(x, y - 7, x + 4, y - 6, outline)
            for i in [-1, 1] { a.oval(x + 6 * i, y - 15, 4, 3, coral, outline) }
        case 7:
            a.box(x - 11, y - 14, 23, 14, 0x339bc7)
            a.rect(x - 10, y - 12, 21, 2, inkGleam)
            a.rect(x - 9, y - 9, 1, 5, shine)
            a.oval(x + phase - 1, y - 6, 4, 2, 0xff7b44)
            a.rect(x + phase - 7, y - 8, 3, 5, lemon)
            a.dot(x + phase + 1, y - 6, outline)
        case 8:
            a.oval(x, y - 9, 10, 10, 0x48365f, outline)
            a.oval(x, y - 9, 7, 7, 0x433453, 0x737192)
            a.oval(x, y - 9, 4, 4, coral)
            a.dot(x, y - 9, milk)
            a.block(p, 10, 5, 4, .rust)
        case 10:
            a.block(p, 11, 7, 15, .teal)
            a.box(x - 10, y - 14, 9, 10, outline)
            a.rect(x - 8, y - 8, 5, 3, milk)
            a.rect(x - 7, y - 13, 3, 4, 0xabbaaf)
            a.rect(x + 2, y - 14, 3, 5, coral)
        default:
            for i in 0..<5 {
                let b = p.offset(i % 2, -i * 3)
                a.block(b, 13, 8, 3, [Paint.rust, .blue, .butter, .teal][i % 4])
                a.line(b.offset(-10, -7), b.offset(-1, -2), milk)
            }
        }
    }
}

extension CityArt {
    public static func landmark(_ stage: District) -> CGImage {
        let a = Pad(140, 135), p = Point(68, 105)
        switch stage {
        case .town:
            a.paste(Buildings.terminal(.smile), at: Point(77, 131))
        case .turbine:
            a.paste(DistrictArt.turbine.draw(), at: p)
            a.paste(DistrictArt.rotor(2).draw(), at: p.offset(2, -67))
        case .tram:
            a.paste(DistrictArt.cabin.draw(), at: p)
        case .pier:
            a.paste(DistrictArt.port.draw(), at: p)
            a.paste(DistrictArt.ferry.draw(), at: p.offset(24, -24))
        case .carnival:
            a.paste(DistrictArt.park.draw(), at: p)
            a.paste(DistrictArt.wheel(2).draw(), at: p.offset(1, -51))
        case .airship:
            a.paste(DistrictArt.airship(1).draw(), at: p.offset(0, -36))
        }
        return a.trimmed().cgImage()
    }
}
