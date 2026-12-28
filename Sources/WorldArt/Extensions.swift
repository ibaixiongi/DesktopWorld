import CoreGraphics
import Foundation
import WorldCore

extension Composition {
    mutating func districts() {
        let level = town.shownDistrict.rawValue
        sequence = 1000
        place(.district(.housing), .zero, z: 75)
        if level >= District.turbine.rawValue {
            let farm = Point(530, 106)
            place(.district(.turbine), farm, z: 69)
            let speed: Double = town.activeSignals.contains(.charging) ? 11 : 5
            place(.district(.rotor(Int(t * speed) % 12)), farm.offset(2, -67), z: 71)
        }
        sequence = 1010
        if level >= District.tram.rawValue {
            place(.district(.cable), .zero, z: 94)
            let f = (sin(t * 0.48) + 1) * 0.5
            let p = Point(126, 37).lerp(to: Point(224, 33), f).offset(0, Int(20 * f * (1 - f)))
            place(.district(.cabin), p, z: 97)
        }
        sequence = 1020
        if level >= District.pier.rawValue {
            let pier = Point(485, 356)
            place(.district(.port), pier, z: 310)
            let ferry = pier.offset(31 + wave(0.56, 8), -23 - wave(0.56, 4) + wave(3.2, 1))
            place(.district(.ferry), ferry, z: 355)
            if !reduced {
                let lamp = pier.offset(-19, -85)
                place(.detail(.glow(28, 0xffcc55, false)), lamp, z: 318, opacity: 0.6 + 0.35 * sin(2.3 * t))
                for i in 0..<3 {
                    let a = mod(2.3, Double(i) * 0.78)
                    place(
                        .detail(.puff(i)), ferry.offset(-4 - Int(a * 6), -30 - Int(a * 8)), z: 356,
                        opacity: (1 - a / 2.3) * 0.62)
                }
            }
        }
        sequence = 1030
        if level >= District.carnival.rawValue {
            let park = Point(84, 354)
            place(.district(.park), park, z: 305)
            place(.district(.wheel(Int(t * 3.4) % 64)), park.offset(1, -51), z: 350)
            if !reduced {
                for i in 0..<7 {
                    let angle = t * 0.6 + Double(i) * Double.pi * 2 / 7
                    let p = park.offset(Int(32 * cos(angle)), -51 + Int(33 * sin(angle)))
                    place(.detail(.glow(11, 0xff7060, false)), p, z: 351, opacity: light.lamps * 0.6)
                }
            }
        }
        sequence = 1050
        if level >= District.airship.rawValue {
            let x = Int(mod(43, 7) / 43 * 672) - 48
            let alpha = min(1, Double(min(x + 30, Map.width + 30 - x)) / 65)
            place(.district(.airship(Int(t * 9) % 3)), Point(x, 28 + wave(1.25, 3)), z: 59, opacity: alpha)
        }
        if let id = selected, town.residents.indices.contains(id) {
            let p = town.residents[id].home.window
            place(.detail(.glow(16, 0xffcd35, false)), p, z: 113, opacity: 0.84)
        }
        if !reduced && t - town.grandOpening < 5 {
            let time = t - town.grandOpening
            for i in 0...26 {
                let v = mod(2, Double(i) * 0.1) / 2
                let p = Point(288 + Int(cos(Double(i) * 2.3) * v * 126), 65 + Int(v * v * 79 - sin(v * Double.pi) * 43))
                place(.detail(.sparkle(1 + i % 3)), p, z: 382, opacity: min(1, 5 - time, 1 - v))
            }
        }
    }
}
