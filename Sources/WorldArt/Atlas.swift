import CoreGraphics
import WorldCore

/// A single nearest-filtered page for the visible tiles. Rebuilt only when
/// the quantized lighting changes. New animation frames remain lazy.
public struct PixelAtlas {
    public struct Cell {
        public let bounds: CGRect
        public let anchor: Point
    }
    public let image: CGImage
    public let cells: [Tile: Cell]
}

extension Catalog {
    public func atlas(for layers: [SpriteLayer]) -> PixelAtlas {
        let width = 1024
        var seen = Set<Tile>()
        var sprites = [(Tile, Pad)]()
        for layer in layers where seen.insert(layer.tile).inserted {
            sprites.append((layer.tile, raster(layer.tile)))
        }
        sprites.sort { $0.1.h > $1.1.h }
        var x = 1, y = 1, shelf = 0
        var cells = [Tile: PixelAtlas.Cell]()
        for (tile, p) in sprites {
            if x + p.w + 1 > width {
                x = 1
                y += shelf + 2
                shelf = 0
            }
            cells[tile] = .init(bounds: CGRect(x: x, y: y, width: p.w, height: p.h), anchor: p.anchor)
            x += p.w + 2
            shelf = max(shelf, p.h)
        }
        let page = Pad(width, y + shelf + 1)
        for (tile, p) in sprites {
            guard let cell = cells[tile] else { continue }
            let offset = Int(cell.bounds.minY) * width + Int(cell.bounds.minX)
            for row in 0..<p.h {
                let start = offset + row * width
                let source = row * p.w
                page.pixels.replaceSubrange(start..<(start + p.w), with: p.pixels[source..<(source + p.w)])
            }
        }
        return PixelAtlas(image: page.cgImage(), cells: cells)
    }
}
