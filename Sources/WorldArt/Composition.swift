import Foundation
import WorldCore

/// Describes the same integer-pixel frame for both SpriteKit and PNG/MP4 export.
/// IDs are stable across frames and independent of drawing order.
public struct Composition {
    let town: Town
    let t: Double
    let light: Sunlight
    let reduced: Bool
    var sequence = 0
    private var result: [SpriteLayer] = []
    let selected: Int?
    public init(_ town: Town, selected: Int? = nil, reducedMotion: Bool = false) {
        self.town = town
        self.selected = selected
        t = town.elapsed
        reduced = reducedMotion
        light = Sunlight(hour: town.hour, weather: town.weather)
        result.reserveCapacity(260)
        landscape()
        inhabitants()
        traffic()
        details()
        districts()
        climate()
        machineEffects()
        if !reduced { weather() }
    }
    public var layers: [SpriteLayer] { result }

    mutating func place(_ g: Graphic, _ p: Point, z: Int, flip: Bool = false, opacity: Double = 1) {
        sequence += 1
        guard opacity > 0.015 else { return }
        let tile = Tile(graphic: g, light: g.fullBright ? .day : light)
        result.append(
            SpriteLayer(
                id: sequence, tile: tile, point: p, depth: Double(z) + Double(sequence) * 0.0001,
                opacity: min(1, opacity), mirror: flip))
    }
    func wave(_ frequency: Double, _ amplitude: Double, _ phase: Double = 0) -> Int {
        Int((sin(t * frequency + phase) * amplitude).rounded())
    }
    func mod(_ length: Double, _ offset: Double = 0) -> Double {
        (t + offset).truncatingRemainder(dividingBy: length)
    }
    private mutating func landscape() {
        place(.terrain, .zero, z: 0)
        let face: Expression
        if town.congestion > 0.48 {
            face = .busy
        } else if light.night > 0.85 && mod(9) < 5 {
            face = .sleepy
        } else if mod(4.3) > 4.07 || mod(12.9) > 12.43 && mod(12.9) < 12.56 {
            face = .blink
        } else if mod(12) > 9.9 {
            face = .smile
        } else if mod(17) > 15 {
            face = .wink
        } else if mod(8) > 5.8 {
            face = .looking
        } else {
            face = .awake
        }
        for p in Scenery.places {
            let g: Graphic
            switch p.decor {
            case .landmark(.terminal): g = .screen(face)
            case .landmark(.studio): g = .studio(town.studioBadge, town.storeys)
            case .plant(let tree, let seed): g = .flora(tree, seed, town.weather == .snow ? .winter : town.season)
            default: g = .set(p.decor)
            }
            place(g, p.position, z: p.depth, flip: p.mirror)
        }
        place(.falls(Int(10 * t) % 8), Point(310, 335), z: 350)
        sequence = 200
        if light.lamps > 0 {
            for p in Scenery.places where p.decor == .prop(.lamp) {
                place(.detail(.glow(30, 0xffbb42, true)), p.position, z: 80, opacity: light.lamps * 0.88)
                place(
                    .detail(.glow(17, 0xffac37, false)), p.position.offset(0, -26), z: p.depth + 1, opacity: light.lamps * 0.82)
            }
            for b in [Landmark.printer, .depot, .studio, .cafe, .furnace, .terminal] {
                place(.detail(.glow(33, 0xff953e, true)), b.base.offset(-11, 0), z: b.base.y + 1, opacity: light.lamps * 0.56)
                let sign: Graphic = b == .studio ? .studio(town.studioBadge, town.storeys) : .set(.landmark(b))
                if let (offset, _, _) = sign.sign {
                    let bulb: Ink = (b == .depot || b == .furnace) ? 0x5deedd : 0xffb356
                    place(.detail(.glow(26, bulb, false)), b.base + offset, z: b.base.y + 1, opacity: light.lamps * 0.35)
                }
            }
            place(
                .detail(.glow(40, town.crowded ? 0xff4a33 : 0x1ef6d5, false)), Point(266, 61), z: 137,
                opacity: light.night * 0.34)
            place(.detail(.glow(24, 0x37f8f7, false)), Point(321, 351), z: 355, opacity: light.lamps * 0.52)
        }
    }
    private mutating func inhabitants() {
        for r in town.residents {
            sequence = 300 + r.id * 10
            if r.indoors {
                let p = r.cityPoint
                place(.district(.window(r.id, mod(4, Double(r.id)) < 3)), p, z: 111)
                place(.detail(.glow(12, 0xffc548, false)), p, z: 112, opacity: 0.4 + light.night * 0.4)
                if let icon = r.responseIcon { place(.bubble(icon), p.offset(0, -5), z: 380) }
                if selected == r.id { place(.detail(.arrow), p.offset(0, r.responseIcon == nil ? -8 : -29), z: 390) }
                continue
            }
            let pos = r.position, y = pos.y
            let rate: Double
            let drawing = r.visiblePose
            // Handcarts and their contents extend onto the lane in front of the worker.
            let front = y + (drawing == .haul ? 13 : (drawing == .carry || drawing == .hammer ? 5 : 0))
            switch drawing {
            case .run, .hammer: rate = 10
            case .carry, .walk, .haul, .dance, .cheer: rate = 7
            case .nap, .read, .fish, .watch: rate = 1.3
            default: rate = 3
            }
            let blink = mod(4.6, Double(r.id) * 0.51) > 4.42
            let clock = r.pose == drawing ? r.poseTime : r.responseTime
            let phase = (Int(clock * rate) + r.id) % 4 + (blink ? 4 : 0)
            place(.detail(.shadow(8, 3)), pos, z: y - 1)
            place(.person(r.id, drawing, phase), pos, z: front, flip: r.facingLeft)
            if r.pose == .hammer && phase % 4 == 2 {
                place(.detail(.spark(Int(t * 23) % 3)), pos.offset(15, -5), z: front + 1)
            } else if r.pose == .romance && !r.facingLeft {
                let v = r.poseTime.truncatingRemainder(dividingBy: 2.6)
                place(.detail(.heart), pos.offset(9 + wave(3, 2), -19 - Int(v * 6)), z: 370, opacity: 1 - v / 2.6)
            } else if r.pose == .fish {
                place(.detail(.wave(phase % 4)), pos.offset(r.facingLeft ? -30 : 30, 5), z: y + 1)
            } else if r.pose == .reel {
                let dy = Int(23 * max(0, 1 - r.poseTime / 0.45))
                place(.detail(.prize(r.prize)), pos.offset(22, -14 + dy + wave(5, 1)), z: y + 6)
                if r.poseTime < 0.55 {
                    place(.detail(.sparkle(2)), pos.offset(32, 2), z: y + 5)
                }
            } else if r.pose == .nap {
                let n = Int((sin(r.poseTime * 2.4) + 1) * 1.6)
                place(.detail(.sleepBubble(n)), pos.offset((r.facingLeft ? -1 : 1) * (7 + n), -10 - n), z: y + 1, opacity: 0.83)
            }
            let lift = shelters(r) ? 13 : 0
            let active = r.job != nil || r.pose == .romance || r.pose == .chat || r.pose == .nap
            if let icon = r.responseIcon {
                let rise = min(1, r.responseTime * 2)
                let offset = Int(sin(rise * Double.pi) * 4)
                place(.bubble(icon), pos.offset(0, -22 - offset - lift), z: 380)
                if !reduced && r.responseTime < 1.2 {
                    let outward = 8 + Int(8 * r.responseTime)
                    let phase = Int(5 * r.responseTime) % 3 + 1
                    for sign in [-1, 1] {
                        place(.detail(.sparkle(phase)), pos.offset(sign * outward, -22 - outward / 2 - lift), z: 381)
                    }
                }
            } else if let symbol = r.bubble, (active || r.poseTime < 1.4 || mod(7, Double(r.id)) < 1.1),
                r.pose != .chat || r.poseTime < 2.3
            {
                let dx = r.facingLeft ? 4 : -4
                place(.bubble(symbol), pos.offset(dx, -22 - lift + wave(3, 1, Double(r.id))), z: 375)
            } else if r.mood == .glum && mod(6, Double(r.id) * 0.71) < 1 {
                place(.bubble(.angry), pos.offset(2, -22 - lift), z: 375)
            }
            if r.id == selected {
                place(.detail(.glow(21, 0xffdf55, true)), pos, z: y - 1)
                place(
                    .detail(.arrow), pos.offset(0, (r.responseIcon != nil ? -48 : (r.bubble == nil ? -25 : -43)) - lift), z: 390
                )
            }
        }
    }
    private mutating func traffic() {
        for v in town.vehicles {
            sequence = v.id == 99 ? 600 : 450 + v.id * 7
            let b = v.position, z = b.y + (v.id == 99 ? 4 : 0)
            place(.detail(.shadow(v.id == 99 ? 22 : 14, v.id == 99 ? 8 : 6)), b.offset(0, 3), z: z - 1, opacity: v.opacity)
            let turn = v.rolling && Int(10 * t) % 2 == 0
            place(.vehicle(v.type, v.uphill, v.cargo, turn), b, z: z, flip: v.left != v.uphill, opacity: v.opacity)
            if light.lamps > 0.1 {
                let front = b.offset(v.left ? -12 : 12, v.uphill ? -6 : 6)
                place(.detail(.glow(12, 0xffd154, true)), front, z: z + 1, opacity: v.opacity * light.lamps)
            }
            if v.id != 99 && town.congestion > 0.7 && mod(5.5, Double(v.id) * 1.8) < 0.7 {
                place(.detail(.honk), b.offset(v.left ? -13 : 13, -19), z: z + 1, flip: v.left)
            }
            if v.id == 99 && v.cargo {
                place(.detail(.arrow), b.offset(4, -32 + wave(5, 1)), z: 350, opacity: v.opacity)
            }
        }
        sequence = 620
        if let d = town.deliveryTime, (6.65...7.75).contains(d) {
            let fraction = min(1, (d - 6.65) / 0.85)
            let p = Point(235, 176).lerp(to: Point(209, 174), fraction)
            place(.detail(.package), p.offset(0, -Int(sin(fraction * Double.pi) * 9)), z: 204)
        }
    }
    private mutating func details() {
        sequence = 650
        let phase = Int(6 * t) % 4
        let craneX = 374 + wave(0.62, 7)
        let craneWorking = town.building != nil
        let length = craneWorking ? 27 + wave(2.2, 9) : 13 + wave(1.5, 1)
        let hook = Point(craneX, 63 + length)
        place(.detail(.hook(length)), hook, z: craneWorking ? 180 : 128)
        if craneWorking {
            place(.detail(.package), hook.offset(2, 21), z: 180)
            if let r = town.building {
                let moment = r.poseTime.truncatingRemainder(dividingBy: 0.83)
                if moment < 0.35 {
                    let p = Landmark.studio.base
                    place(
                        .detail(.dust(Int(moment * 10))), p.offset(-12, -10 - town.storeys * 6), z: 173, opacity: 1 - moment * 2
                    )
                }
            }
        }
        place(.detail(.spray(phase)), Point(288, 189), z: 219)
        place(.detail(.steam(Int(t * 5) % 10)), Point(375, 187), z: 267)
        place(.detail(.flag(phase)), Point(318, 18), z: 137)
        if mod(2) < 0.7 {
            place(.detail(.beacon), Point(318, 8), z: 138)
            place(.detail(.glow(10, coral, false)), Point(318, 8), z: 139)
        }
        let duck = Point(301 + wave(0.37, 16), 306 + wave(0.75, 4))
        place(.detail(.duck(phase / 2)), duck, z: duck.y)
        let fish = Point(278 + wave(0.42, 21), 301 + wave(0.7, 5))
        place(.detail(.fish(phase % 2)), fish, z: fish.y - 2, flip: cos(t * 0.42) < 0)
        let cat = Point(77 + wave(0.35, 16), 232 + wave(0.35, 6))
        place(.detail(.cat(phase)), cat, z: cat.y, flip: cos(t * 0.35) < 0)
        for j in 0..<3 {
            let p = Point(261 + j * 22, 299 + (j % 2) * 10)
            place(.detail(.wave((phase + j) % 4)), p, z: 282)
        }
        if !reduced {
            for chimney in [0, 1] {
                for n in 0..<4 {
                    let time = mod(4.8, Double(n) * 1.2 + Double(chimney) * 0.6)
                    let p = chimney == 0 ? Point(468, 123) : Point(490, 135)
                    let smoke = p.offset(Int(time * 6) + wave(2, 2, Double(n)), -Int(time * 11))
                    place(.detail(.puff(Int(time * 1.6))), smoke, z: 188, opacity: 0.92 - time / 5.3)
                }
            }
        }
    }
    private mutating func weather() {
        sequence = 720
        for i in 0..<11 where town.weather == .clear && (town.season == .spring || town.season == .autumn) {
            let n = mod(6, Double(i) * 0.55)
            let p = Point(156 + i * 4 + Int(n * 4) + wave(4, 4, Double(i)), 212 + Int(n * 9))
            place(town.season == .autumn ? .climate(.leaf(i % 2)) : .detail(.petal), p, z: 255, opacity: min(1, (6 - n) * 2))
        }
        for i in 0..<5 where town.weather == .clear {
            let dx = (Int(t * 7) + i * 23) % 96
            let p = Point(60 + dx, 91 + wave(0.63, 9, Double(i)) + i * 7)
            let visibility = min(1, Double(min(dx, 96 - dx)) / 15)
            place(.detail(.bird((Int(t * 6) + i) % 4)), p, z: 55, opacity: (1 - light.night) * visibility)
        }
        for i in 0..<9 {
            let v = mod(2.7, Double(i) * 0.39)
            let p = Point(248 + (i * 33) % 93, 290 + (i * 13) % 21)
            if v < 0.85 { place(.detail(.sparkle(1 + Int(v * 4) % 3)), p, z: p.y, opacity: 1 - v) }
        }
        if light.night > 0.1 && town.weather == .clear {
            for i in 0...17 {
                let v = mod(4.4, Double(i) * 1.371)
                let p = Point(121 + (i * 63) % 269 + wave(1.6, 8, Double(i)), 241 + (i * 13) % 64 + wave(1.2, 6, Double(i)))
                let alpha = light.night * (0.55 + 0.44 * sin(1.428 * v))
                place(.detail(.sparkle(1)), p, z: 352, opacity: alpha)
                place(.detail(.glow(7, 0xf9fc64, false)), p, z: 353, opacity: alpha)
            }
        }
        if town.congestion > 0.5 {
            let f = mod(1.4) / 1.4
            place(.detail(.drip(Int(f * 3))), Point(290, 64 + Int(18 * f)), z: 152, opacity: 1 - f * 0.8)
        }
        if let d = town.deliveryTime, d < 5 {
            let progress = d / 5
            let start = Point(31, 122)
            let x = start.x + Int(175 * progress)
            let y = start.y - Int(63 * sin(progress * Double.pi)) + Int(4 * sin(4 * d))
            place(.detail(.envelope(Int(7 * t) % 4)), Point(x, y), z: 85, opacity: min(1, d * 3, (5 - d) * 3))
        }
    }
}
