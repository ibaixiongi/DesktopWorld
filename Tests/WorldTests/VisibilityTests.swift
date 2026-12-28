import WorldCore
import XCTest

@testable import WorldArt

final class VisibilityTests: XCTestCase {
    /// Replay the tour, then clip each sprite's actual nontransparent pixels
    /// against the foreground. A numeric regression check catches obscured jobs.
    func testJobVisibility() {
        let world = Town(), catalog = Catalog()
        world.setDemo(true)
        world.sky = .day
        var fractions: [Pose: [Double]] = [:]
        var unseen: [Pose: [String]] = [:]
        for _ in 0..<108 {
            world.advance(0.5)
            let layers = Composition(world).layers.sorted { $0.depth < $1.depth }
            let sprites = layers.map { catalog.raster($0.tile) }
            for (i, layer) in layers.enumerated() {
                guard case let .person(_, pose, _) = layer.tile.graphic else { continue }
                let sprite = sprites[i]
                var silhouette = sprite.pixels
                let pixels = silhouette.filter { $0 != 0 }.count
                let width = sprite.w, height = sprite.h
                let x = layer.point.x - (layer.mirror ? width - 1 - sprite.anchor.x : sprite.anchor.x)
                let y = layer.point.y - sprite.anchor.y
                for j in (i + 1)..<layers.count where layers[j].opacity > 0.6 {
                    let obstacle = sprites[j]
                    let foreground = layers[j]
                    let dx =
                        foreground.point.x - x - (foreground.mirror ? obstacle.w - 1 - obstacle.anchor.x : obstacle.anchor.x)
                    let dy = foreground.point.y - y - obstacle.anchor.y
                    if dx >= width || dx + obstacle.w <= 0 || dy >= height || dy + obstacle.h <= 0 { continue }
                    for v in max(dy, 0)..<min(height, dy + obstacle.h) {
                        for u in max(dx, 0)..<min(width, dx + obstacle.w) {
                            let pixel = obstacle.at(foreground.mirror ? obstacle.w - 1 - u + dx : u - dx, v - dy)
                            if pixel >> 24 > 160 { silhouette[v * width + (layer.mirror ? width - 1 - u : u)] = 0 }
                        }
                    }
                }
                let ratio = Double(silhouette.filter { $0 != 0 }.count) / Double(pixels)
                fractions[pose, default: []].append(ratio)
                if ratio < 0.4 {
                    unseen[pose, default: []].append(
                        String(format: "%.1fs @%d,%d", world.elapsed, layer.point.x, layer.point.y))
                }
            }
        }
        for pose in [Pose.carry, .haul, .hammer, .fish, .reel, .romance, .nap, .chat] {
            let values = fractions[pose] ?? []
            let ratio = values.reduce(0, +) / Double(max(1, values.count))
            print("On screen \(pose.rawValue) \(Int(ratio*100))%, obscured at \(unseen[pose,default:[]].prefix(8))")
            XCTAssertGreaterThan(values.count, 1)
            XCTAssertGreaterThan(ratio, 0.80, pose.rawValue)
        }
    }
}
