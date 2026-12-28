import CoreGraphics
import WorldCore

enum Graphic: Hashable {
    case terrain
    case set(Decor)
    case screen(Expression)
    case studio(AppBadge, Int)
    case falls(Int)
    case person(Int, Pose, Int)
    case vehicle(Int, Bool, Bool, Bool)
    case bubble(Bubble)
    case detail(Detail)
    case district(DistrictArt)
    case climate(ClimateArt)
    case machine(MachineArt)
    case flora(Plant, Int, Season)

    func make() -> Pad {
        switch self {
        case .terrain: return Scenery.terrain()
        case let .set(item): return Scenery.draw(item)
        case let .screen(face): return Buildings.terminal(face)
        case let .studio(badge, stage): return Buildings.studio(badge, stage)
        case let .falls(phase): return Scenery.waterfall(phase)
        case let .person(id, pose, phase): return Citizens.draw(id, pose, phase)
        case let .vehicle(type, up, full, rolling): return Traffic.draw(type, uphill: up, loaded: full, rolling: rolling)
        case let .bubble(b): return Citizens.bubble(b)
        case let .detail(d): return d.draw()
        case let .district(d): return d.draw()
        case let .climate(d): return d.draw()
        case let .machine(d): return d.draw()
        case let .flora(plant, n, season): return Flora.draw(plant, seed: n, season: season)
        }
    }
    var fullBright: Bool {
        switch self {
        case .machine, .climate(.fall), .climate(.lightning), .bubble, .detail(.glow), .detail(.sparkle), .detail(.star),
            .detail(.heart),
            .detail(.beacon), .detail(.spark), .detail(.arrow), .detail(.honk):
            return true
        default: return false
        }
    }
    var actor: Bool {
        switch self {
        case .climate, .district(.window), .person, .vehicle, .falls, .detail(.duck), .detail(.cat): return true
        default: return false
        }
    }
    /// Illuminated shop signs, in coordinates relative to the front corner.
    var sign: (Point, Int, Int)? {
        switch self {
        case .set(.landmark(.depot)): return (Point(12, -70), 17, 12)
        case .set(.landmark(.printer)): return (Point(15, -63), 14, 11)
        case .set(.landmark(.furnace)): return (Point(-22, -45), 12, 12)
        case .set(.landmark(.cafe)): return (Point(-6, -71), 13, 10)
        case .set(.landmark(.fountain)): return (Point(0, -41), 13, 9)
        case .studio(_, 7): return (Point(-7, -72), 14, 12)
        default: return nil
        }
    }
}

public struct Tile: Hashable {
    let graphic: Graphic
    let light: Sunlight
}

public struct SpriteLayer {
    public let id: Int
    public let tile: Tile
    public let point: Point
    public let depth: Double
    public let opacity: Double
    public let mirror: Bool
}

public struct PixelSprite {
    public let image: CGImage
    public let anchor: Point
}

/// The catalog keeps original art and one current lighting pass. GPU textures
/// are owned by the SpriteKit view and don't have to be recreated every frame.
public final class Catalog {
    private var original: [Graphic: Pad] = [:]
    private var lit: [Graphic: Pad] = [:]
    private var lastLight = Sunlight.day
    public init() {}
    func raster(_ tile: Tile) -> Pad {
        let g = tile.graphic
        if !tile.light.neutral {
            if lastLight != tile.light {
                lastLight = tile.light
                lit.removeAll(keepingCapacity: true)
            }
            if let a = lit[g] { return a }
        }
        let source: Pad
        if let p = original[g] {
            source = p
        } else {
            source = g.make().trimmed()
            original[g] = source
        }
        if tile.light.neutral { return source }
        let p = source.illuminated(tile.light, actor: g.actor)
        if tile.light.weather == .snow { p.dustSnow(on: g, source: source, light: tile.light) }
        if let (offset, rx, ry) = g.sign {
            let center = p.anchor + offset
            for y in max(0, center.y - ry)...min(p.h - 1, center.y + ry) {
                for x in max(0, center.x - rx)...min(p.w - 1, center.x + rx) {
                    let i = y * p.w + x
                    let color = source.pixels[i]
                    if (color >> 24) == 255 {
                        let d = max(Double(abs(x - center.x)) / Double(rx), Double(abs(y - center.y)) / Double(ry))
                        let factor = tile.light.lamps * (0.95 - 0.31 * d * d)
                        p.pixels[i] = mix(p.pixels[i], color, factor) | 0xff000000
                    }
                }
            }
        }
        lit[g] = p
        return p
    }
    public func sprite(_ tile: Tile) -> PixelSprite {
        let p = raster(tile)
        return PixelSprite(image: p.cgImage(), anchor: p.anchor)
    }
    public func image(_ layers: [SpriteLayer], scale: Int, backdrop: UInt32? = nil) -> CGImage {
        let frame = Pad(Map.width, Map.height)
        if let c = backdrop { frame.rect(0, 0, frame.w, frame.h, c) }
        for item in layers.sorted(by: { $0.depth < $1.depth }) {
            frame.paste(raster(item.tile), at: item.point, mirror: item.mirror, opacity: item.opacity)
        }
        return frame.cgImage(scale: scale)
    }
    public func opaque(at position: Point, in layers: [SpriteLayer]) -> Bool {
        for item in layers.reversed() where item.opacity > 0.25 {
            let local = position - item.point
            let pad = raster(item.tile)
            let x = pad.anchor.x + (item.mirror ? -local.x : local.x)
            if pad.at(x, pad.anchor.y + local.y) >> 24 > 128 { return true }
        }
        return false
    }
}
