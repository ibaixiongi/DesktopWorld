import Foundation
import WorldCore

extension Composition {
    func shelters(_ resident: Resident) -> Bool {
        town.weather.wet && [.walk, .stand, .watch, .chat, .romance, .sip, .wave, .read, .run].contains(resident.pose)
    }
    mutating func climate() {
        sequence = 1200
        let weather = town.weather, snow = weather == .snow
        if weather.wet {
            for (index, p) in [
                Point(143, 190), Point(351, 168), Point(396, 221), Point(198, 209), Point(289, 262), Point(327, 285),
                Point(234, 232), Point(487, 233),
            ].enumerated() {
                place(.climate(.puddle((Int(t * 5) + index) % 4)), p, z: 40, opacity: 0.83)
            }
        }
        if !reduced && (weather.wet || snow) {
            // Small, reusable asymmetric clusters at different rates avoid a
            // single full-window sprite or hundreds of particle nodes.
            for i in 0..<(weather == .storm ? 42 : 33) {
                let x = 51 + (i * 177 + 53 * (i % 5)) % 475
                let length = snow ? 7.7 + Double(i % 4) * 0.81 : (weather == .storm ? 0.94 : 1.36) + Double(i % 4) * 0.09
                let f = mod(length, Double(i) * 1.765) / length
                let dy = abs(288 - x) / 3
                let y = 21 + dy + Int(Double(316 - dy * 2) * f)
                let dx = snow ? wave(1.4, 9, Double(i)) : Int((0.5 - f) * (weather == .storm ? 128 : 88))
                let p = Point(x + dx, y)
                let alpha = min(1, min(f, 1 - f) * 8) * (snow ? 0.97 : (weather == .storm ? 0.71 : 0.58))
                place(.climate(.fall(weather, i % 8)), p, z: i % 5 == 0 ? 110 : 363, opacity: alpha)
            }
            let flash = mod(6.7, 0.5)
            if weather == .storm && flash < 0.65 {
                let p = Point(446, 8)
                let opacity = max(0, 1 - flash / 0.65)
                place(.climate(.lightning), p, z: 32, opacity: opacity)
                place(.detail(.glow(58, 0xc6e6ff, false)), p.offset(0, 50), z: 140, opacity: opacity * 0.85)
            }
        }
        sequence = 1300
        if !reduced && weather.wet {
            for v in town.vehicles where v.rolling {
                place(
                    .climate(.splash((Int(t * 14) + v.id) % 4)), v.position.offset(v.left ? 13 : -13, 1), z: v.position.y + 3,
                    opacity: v.opacity)
            }
        }
        for r in town.residents where !r.indoors {
            sequence = 1350 + r.id * 5
            let p = r.position
            if shelters(r) {
                let sign = r.facingLeft ? -1 : 1
                let bob = r.pose.walking ? Int(t * 7) % 2 : 0
                place(.climate(.umbrella(r.id)), p.offset(sign * 4, -3 - bob), z: p.y - 1, flip: r.facingLeft)
            }
            if snow {
                if !r.pose.working && r.pose != .nap && r.pose != .fish && r.pose != .reel {
                    place(.climate(.scarf(r.id)), p.offset(0, -8 - Int(r.poseTime * 3) % 2), z: p.y + 1, flip: r.facingLeft)
                }
                if r.pose.walking && !reduced {
                    place(
                        .climate(.tracks), p.offset(r.facingLeft ? 11 : -11, 0), z: p.y - 2, flip: r.facingLeft, opacity: 0.67)
                }
            }
            if r.pose == .snowman {
                place(.climate(.snowman(min(3, Int(r.poseTime * 0.7)))), p.offset(-17, 5), z: p.y + 5)
                if r.poseTime < 5 && !reduced {
                    place(.detail(.puff(Int(r.poseTime * 3) % 3)), p.offset(-10, -5 - wave(4, 3)), z: p.y + 7, opacity: 0.7)
                }
            }
            if !reduced && weather.wet && r.pose.walking {
                place(.climate(.splash(Int(t * 11) % 4)), p.offset(r.facingLeft ? 3 : -3, 1), z: p.y + 2, opacity: 0.7)
            }
        }
    }
    mutating func machineEffects() {
        let active = town.activeSignals
        let low = !town.demo && town.conditions.lowBattery
        sequence = 1600
        if active.contains(.charging) || low {
            let pos = Point(279, 40)
            let level = active.contains(.charging) ? 1 + Int(t * 2.6) % 4 : 0
            place(.machine(.battery(level)), pos, z: 141)
            place(.detail(.glow(33, level == 0 ? coral : 0x40ffd2, false)), pos.offset(0, -10), z: 142, opacity: 0.50)
            if !reduced && level > 0 {
                for sign in [-1, 1] {
                    for i in 0..<5 {
                        let d = Int(mod(3, 0.6 * Double(i)) * 79)
                        let p = Point(288 + sign * (22 + d), 350 - d / 2)
                        place(.machine(.pulse), p, z: 105, flip: sign > 0, opacity: 0.96)
                        place(.detail(.glow(12, inkSign, false)), p, z: 107, opacity: 0.75)
                    }
                }
            }
        }
        sequence = 1640
        if active.contains(.offline) {
            let pos = Point(335, 57)
            place(.machine(.antenna(reduced || Int(t * 2) % 2 == 0)), pos, z: 145)
            if !reduced {
                place(.detail(.glow(29, 0xff3e58, false)), pos.offset(0, -23), z: 146, opacity: 0.56 + 0.4 * sin(t * 4))
                place(.detail(.spark(Int(t * 8) % 3)), pos.offset(12, -3), z: 148)
            }
        }
        sequence = 1660
        if active.contains(.memory) {
            let p = Point(155, 177)
            let stage = town.conditions.pressure == .critical || reduced ? 2 : 1 + Int(t * 0.55) % 2
            place(.machine(.stack(stage)), p, z: 176)
            if !reduced {
                place(.detail(.package), Point(175, 184), z: 184)
                place(.detail(.glow(14, coral, false)), p.offset(0, -50), z: 178, opacity: stage == 2 ? 0.75 : 0)
            }
        }
        sequence = 1680
        if active.contains(.music) {
            let p = Point(288, 195)
            place(.machine(.speakers(Int(t * 6) % 8)), p, z: 222)
            if !reduced {
                for i in 0..<6 {
                    let f = mod(2.9, Double(i) * 0.486) / 2.9
                    let x = (i % 2 == 0 ? 1 : -1) * (23 + Int(19 * f)) + wave(4, 4, Double(i))
                    let note = p.offset(x, -16 - Int(f * 39))
                    place(.machine(.note(i % 3)), note, z: 225, opacity: min(1, (1 - f) * 4))
                    place(
                        .detail(.glow(25, i % 2 == 0 ? 0xff62df : 0x52fff1, true)), p.offset(x, 19 + i * 5), z: 222,
                        opacity: 0.57 + 0.4 * sin(t * 6 + Double(i)))
                }
            }
        }
    }
}
