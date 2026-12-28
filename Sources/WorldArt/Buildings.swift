import Foundation
import WorldCore

enum Buildings {
    static func art(_ kind: Landmark) -> Pad {
        switch kind {
        case .terminal: return terminal(.awake)
        case .depot: return depot()
        case .printer: return printer()
        case .furnace: return furnace()
        case .studio: return studio(.music, 7)
        case .cafe: return cafe()
        case .fountain: return fountain()
        }
    }
    static func shadow(_ p: Point, _ a: Int, _ b: Int, on ground: Pad, _ shift: Int = 12) {
        var pts = [
            p.offset(-a - 2, -a / 2), p.offset(-a + b, -(a + b) / 2), p.offset(b + shift, -b / 2 - 1),
            p.offset(shift + 2, 2), p.offset(-1, 2),
        ]
        if shift == 0 { pts[3] = p.offset(2, 2) }
        let mask = Pad(196, 100, Point(90, 96))
        mask.poly(pts.map { $0 - p + mask.anchor }, alpha(0x453956, 70))
        ground.paste(mask, at: p)
    }
}
