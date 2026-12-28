import Foundation
import WorldCore

enum Decor: Hashable {
    case plant(Plant, Int)
    case prop(Prop)
    case landmark(Landmark)
    case crane
    case skyline
}
struct Placement {
    let decor: Decor
    let position: Point
    let mirror: Bool
    let depth: Int
    init(_ decor: Decor, at position: Point, mirror: Bool = false, depth: Int? = nil) {
        self.decor = decor
        self.position = position
        self.mirror = mirror
        self.depth = depth ?? position.y
    }
}
enum Scenery {
    static let places: [Placement] = {
        var all: [Placement] = [Placement(.skyline, at: .zero, depth: 88), Placement(.crane, at: Point(422, 149), depth: 126)]
        for place in Landmark.allCases {
            // The footprint recedes behind the closest vertex on both sides.
            let inset = place == .fountain || place == .terminal ? 0 : 10
            all.append(Placement(.landmark(place), at: place.base, depth: place.base.y - inset))
        }
        let plants: [(Plant, Int, Int)] = [
            (.pine, 230, 124), (.cypress, 241, 125), (.shrub, 249, 131), (.planter, 263, 135),
            (.fir, 328, 131), (.shrub, 318, 133), (.azalea, 308, 137), (.pine, 338, 122), (.lemon, 94, 173),
            (.oak, 59, 196), (.pine, 36, 200), (.shrub, 38, 211), (.azalea, 51, 218),
            (.planter, 64, 222), (.vine, 79, 241), (.shrub, 95, 235), (.fir, 113, 235),
            (.cypress, 143, 164), (.shrub, 146, 174), (.planter, 164, 177), (.pine, 234, 145),
            (.lemon, 335, 154), (.planter, 355, 173), (.shrub, 403, 170),
            (.fir, 447, 166), (.oak, 460, 170), (.cypress, 527, 182), (.pine, 543, 202),
            (.shrub, 538, 214), (.lemon, 503, 223), (.vine, 477, 244), (.azalea, 489, 226),
            (.planter, 464, 230), (.shrub, 503, 206),
            (.azalea, 252, 211), (.azalea, 325, 200), (.shrub, 317, 207),
            (.planter, 286, 227),
            (.cherry, 175, 255), (.fir, 140, 245), (.azalea, 155, 251), (.shrub, 206, 239), (.lemon, 227, 251),
            (.vine, 176, 287), (.azalea, 212, 263), (.shrub, 199, 273), (.reed, 234, 298),
            (.fir, 449, 256), (.shrub, 440, 253), (.azalea, 430, 260), (.vine, 417, 274),
            (.planter, 347, 259), (.cypress, 346, 246), (.lemon, 365, 282), (.shrub, 380, 279),
            (.pine, 233, 311), (.shrub, 245, 315), (.azalea, 254, 319), (.vine, 264, 333), (.shrub, 275, 328),
            (.reed, 253, 309), (.reed, 301, 317), (.reed, 331, 298), (.reed, 308, 286),
            (.cypress, 342, 307), (.azalea, 334, 311), (.shrub, 292, 330),
        ]
        for (i, t) in plants.enumerated() {
            all.append(Placement(.plant(t.0, i % 3), at: Point(t.1, t.2)))
        }
        func put(_ prop: Prop, _ x: Int, _ y: Int, _ flip: Bool = false) {
            all.append(Placement(.prop(prop), at: Point(x, y), mirror: flip))
        }
        put(.bench, 193, 261)
        put(.bench, 270, 332, true)
        put(.fence(24), 159, 274)
        put(.fence(16), 192, 291)
        put(.fence(16), 284, 335)
        put(.fence(24), 401, 284, true)
        put(.fence(16), 511, 224, true)
        put(.swing, 164, 259)
        all.append(Placement(.prop(.dock), at: Point(270, 294), depth: 280))
        put(.parasol, 397, 280)
        put(.board, 371, 271)
        put(.bike, 418, 263, true)
        put(.cart, 325, 282)
        put(.kiosk, 507, 226)
        put(.trash, 479, 230)
        put(.trash, 472, 234)
        put(.trash, 216, 246)
        put(.arrow, 142, 179)
        put(.hydrant, 118, 226)
        put(.bike, 90, 233)
        put(.barrier, 406, 170, true)
        put(.crate, 422, 159)
        put(.crate, 430, 165)
        put(.signal, 197, 180)
        put(.signal, 342, 212)
        put(.signal, 284, 267)
        put(.lamp, 141, 185)
        put(.lamp, 238, 159)
        put(.lamp, 328, 178)
        put(.lamp, 422, 193)
        put(.lamp, 255, 218)
        put(.lamp, 320, 226)
        put(.lamp, 214, 279)
        put(.lamp, 365, 287)
        put(.lamp, 66, 231)
        put(.lamp, 523, 214)
        put(.lamp, 301, 334)
        for i in [0, 1] {
            put(.bollard, 104 + 18 * i, 252 + 9 * i)
            put(.bollard, 203 + 18 * i, 301 + 9 * i)
            put(.bollard, 472 - 18 * i, 252 + 9 * i)
            put(.bollard, 374 - 18 * i, 301 + 9 * i)
        }
        return all.enumerated().sorted { a, b in
            a.element.depth == b.element.depth ? a.offset < b.offset : a.element.depth < b.element.depth
        }.map(\.element)
    }()

    static func terrain() -> Pad {
        let a = Terrain.create()
        Buildings.shadow(Landmark.terminal.base, 66, 46, on: a)
        Buildings.shadow(Landmark.depot.base, 46, 44, on: a)
        Buildings.shadow(Landmark.printer.base, 38, 42, on: a)
        Buildings.shadow(Landmark.studio.base, 40, 36, on: a)
        Buildings.shadow(Landmark.cafe.base, 40, 34, on: a)
        Buildings.shadow(Landmark.furnace.base, 44, 38, on: a)
        var seed = Seed(9984)
        let s = Pad(a.w, a.h)
        for p in places {
            let x = p.position.x, y = p.position.y
            switch p.decor {
            case .plant(let kind, _):
                if kind != .vine {
                    let (w, h) = kind.shadow
                    s.oval(x + w / 3, y, w, h, alpha(0x393251, 67))
                }
                if kind == .cherry {
                    for _ in 0..<72 {
                        let xx = x + seed.int(-36...36), yy = y + seed.int(-10...21)
                        a.rect(xx, yy, seed.int(1...2), 1, seed.pick([0xff8b97, 0xffcdc0, 0xff6995] as [Ink]))
                    }
                }
            case .prop(let type):
                if type == .lamp || type == .signal {
                    s.line(x, y, x + 10, y + 2, alpha(0x413455, 85))
                    s.oval(x + 10, y + 2, 4, 2, alpha(0x413455, 80))
                } else {
                    s.oval(x + 2, y, 6, 2, alpha(0x38345b, 58))
                }
            default: break
            }
        }
        // Shadows don't spill over the outer silhouette.
        for i in 0..<s.pixels.count where a.pixels[i] == 0 { s.pixels[i] = 0 }
        a.paste(s, at: .zero)
        return a
    }

    static func draw(_ decor: Decor) -> Pad {
        switch decor {
        case let .plant(type, seed): return Flora.draw(type, seed: seed)
        case let .prop(item): return Props.draw(item)
        case let .landmark(place): return Buildings.art(place)
        case .crane: return Buildings.crane()
        case .skyline: return Skyline.create()
        }
    }
    static func waterfall(_ phase: Int) -> Pad {
        let a = Pad(48, 62, Point(11, 17))
        for i in 0...22 {
            let y = 17 - i / 2
            let column: Ink = [0x289ec8, 0x40d4df, 0x50ddea, 0x9cf8e4, 0x5ee2ea, 0x2db3d7][(i * 11 + i / 5) % 6]
            let fall = 29 + (i * 5 + phase / 2) % 4
            a.rect(11 + i, y, 1, fall, alpha(column, 238))
            if i % 5 == 2 { a.rect(11 + i, y + 1, 1, fall - 2, alpha(0xc3fff0, 220)) }
            if i % 3 != 0 {
                let dy = (phase * 3 + i * 13) % 24
                a.rect(11 + i, y + dy, 1, 3, inkGleam)
            }
            a.rect(11 + i, y - 1, 1, i % 4 == 0 ? 3 : 2, inkGleam)
        }
        var seed = Seed(UInt64(phase / 2 + 19))
        for k in 0...19 {
            let i = seed.int(-2...24)
            let y = 44 - i / 2 + seed.int(-1...4)
            a.oval(11 + i, y, seed.int(2...5), seed.int(1...3), k % 2 == 0 ? 0xc6fff3 : 0x78ddeb)
        }
        for i in 0...9 {
            let x = 7 + (i * 9) % 35
            let y = 48 - x / 3 + (i + phase * 2) % 12
            a.rect(x, y, 2, 2, i % 2 == 0 ? 0x76e7f3 : 0xe5fff9)
        }
        return a
    }
}
