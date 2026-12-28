import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers
import WorldCore

typealias Ink = UInt32
let outline: Ink = 0x302f4c
let deep: Ink = 0x20223e
let milk: Ink = 0xfff6d3
let lemon: Ink = 0xffd455
let coral: Ink = 0xf86950
let shine: Ink = 0xfcfffb
let jade: Ink = 0x3dc6ac
let inkGlass: Ink = 0x64cde2
let inkGleam: Ink = 0xbaf8ee
let inkLight: Ink = 0xffef92
let inkSign: Ink = 0x87f9d6

@inline(__always) func rgb(_ r: Int, _ g: Int, _ b: Int) -> Ink {
    UInt32(UInt8(clamping: r)) << 16 | UInt32(UInt8(clamping: g)) << 8 | UInt32(UInt8(clamping: b))
}
@inline(__always) func channels(_ c: Ink) -> (Int, Int, Int) {
    (Int((c >> 16) & 255), Int((c >> 8) & 255), Int(c & 255))
}
func mix(_ a: Ink, _ b: Ink, _ amount: Double) -> Ink {
    let (ar, ag, ab) = channels(a), (br, bg, bb) = channels(b)
    return rgb(ar + Int(Double(br - ar) * amount), ag + Int(Double(bg - ag) * amount), ab + Int(Double(bb - ab) * amount))
}
func alpha(_ c: Ink, _ a: Int) -> Ink { (c & 0x00ffffff) | UInt32(UInt8(clamping: a)) << 24 }

/// A tiny CPU rasterizer for authoring the original pixel sprites. Pixels are straight
/// ARGB here. The scene uploads a premultiplied copy once per sprite/light combination.
final class Pad {
    let w: Int
    let h: Int
    var pixels: [Ink]
    var anchor: Point
    init(_ w: Int, _ h: Int, _ anchor: Point = .zero) {
        self.w = w
        self.h = h
        self.anchor = anchor
        pixels = [Ink](repeating: 0, count: w * h)
    }
    @inline(__always) func at(_ x: Int, _ y: Int) -> Ink {
        guard x >= 0 && y >= 0 && x < w && y < h else { return 0 }
        return pixels[y * w + x]
    }
    @inline(__always) func dot(_ x: Int, _ y: Int, _ color: Ink) {
        guard x >= 0 && y >= 0 && x < w && y < h else { return }
        pixels[y * w + x] = color < 0x01000000 ? color | 0xff000000 : color
    }
    func dot(_ p: Point, _ color: Ink) { dot(p.x, p.y, color) }
    @inline(__always) func blend(_ x: Int, _ y: Int, _ color: Ink) {
        guard x >= 0 && y >= 0 && x < w && y < h else { return }
        let a = Int(color >> 24)
        if a == 0 { return }
        let i = y * w + x
        let old = pixels[i]
        if a == 255 || old == 0 {
            pixels[i] = color
            return
        }
        let b = (Int(old >> 24) * (255 - a) + 127) / 255
        let out = a + b
        let (r, g, bl) = channels(color), (r0, g0, b0) = channels(old)
        pixels[i] = alpha(rgb((r * a + r0 * b) / out, (g * a + g0 * b) / out, (bl * a + b0 * b) / out), out)
    }
    func rect(_ x: Int, _ y: Int, _ width: Int, _ height: Int, _ color: Ink) {
        let x1 = max(0, x), x2 = min(w, x + width), y1 = max(0, y), y2 = min(h, y + height)
        guard x1 < x2 && y1 < y2 else { return }
        let c = color < 0x01000000 ? color | 0xff000000 : color
        for row in y1..<y2 {
            for i in (row * w + x1)..<(row * w + x2) { pixels[i] = c }
        }
    }
    func box(_ x: Int, _ y: Int, _ width: Int, _ height: Int, _ fill: Ink, _ border: Ink = outline, cut: Int = 1) {
        for i in 0..<height {
            let offset = max(0, cut - min(i, height - 1 - i))
            rect(x + offset, y + i, width - 2 * offset, 1, border)
            if i > 0 && i < height - 1 {
                rect(x + offset + 1, y + i, width - 2 * offset - 2, 1, fill)
            }
        }
    }
    func line(_ a: Point, _ b: Point, _ color: Ink) {
        var x = a.x, y = a.y
        let dx = abs(b.x - x), sx = x < b.x ? 1 : -1
        let dy = -abs(b.y - y), sy = y < b.y ? 1 : -1
        var err = dx + dy
        while true {
            dot(x, y, color)
            if x == b.x && y == b.y { break }
            let e2 = err * 2
            if e2 >= dy {
                err += dy
                x += sx
            }
            if e2 <= dx {
                err += dx
                y += sy
            }
        }
    }
    func line(_ x: Int, _ y: Int, _ xx: Int, _ yy: Int, _ color: Ink) {
        line(Point(x, y), Point(xx, yy), color)
    }
    func path(_ points: [Point], _ color: Ink, closed: Bool = false) {
        for (p, q) in zip(points, points.dropFirst()) { line(p, q, color) }
        if closed, let p = points.first, let q = points.last { line(p, q, color) }
    }
    func poly(_ pts: [Point], _ fill: Ink, _ stroke: Ink? = nil) {
        guard pts.count >= 3 else { return }
        let lo = max(pts.map(\.y).min()!, 0), hi = min(pts.map(\.y).max()!, h - 1)
        guard hi >= lo else { return }
        for y in lo...hi {
            var xs = [Int]()
            var prev = pts.last!
            for p in pts {
                if (p.y > y) != (prev.y > y) {
                    let t = Double(y - prev.y) / Double(p.y - prev.y)
                    xs.append(Int((Double(prev.x) + Double(p.x - prev.x) * t).rounded()))
                }
                prev = p
            }
            xs.sort()
            for i in stride(from: 0, to: xs.count - 1, by: 2) {
                rect(xs[i], y, xs[i + 1] - xs[i] + 1, 1, fill)
            }
        }
        path(pts, stroke ?? fill, closed: true)
    }
    func oval(_ x: Int, _ y: Int, _ rx: Int, _ ry: Int, _ fill: Ink, _ stroke: Ink? = nil) {
        guard rx >= 0 && ry >= 0 else { return }
        if let stroke {
            oval(x, y, rx, ry, stroke)
            oval(x, y, rx - 1, ry - 1, fill)
            return
        }
        if ry == 0 {
            rect(x - rx, y, 2 * rx + 1, 1, fill)
            return
        }
        for dy in -ry...ry {
            let t = Double(dy) / (Double(ry) + 0.25)
            let dx = Int((sqrt(1 - t * t) * Double(rx)).rounded())
            rect(x - dx, y + dy, 2 * dx + 1, 1, fill)
        }
    }
    func paste(_ pad: Pad, at pos: Point, mirror: Bool = false, opacity: Double = 1) {
        let left = pos.x - (mirror ? pad.w - pad.anchor.x - 1 : pad.anchor.x)
        let top = pos.y - pad.anchor.y
        let y0 = max(0, -top), y1 = min(pad.h, h - top)
        let x0 = max(0, -left), x1 = min(pad.w, w - left)
        guard x0 < x1 && y0 < y1 else { return }
        for y in y0..<y1 {
            for x in x0..<x1 {
                var c = pad.pixels[y * pad.w + (mirror ? pad.w - 1 - x : x)]
                if c == 0 { continue }
                if opacity < 1 { c = alpha(c, Int(Double(c >> 24) * opacity)) }
                blend(left + x, top + y, c)
            }
        }
    }
    func bordered(_ c: Ink = outline) {
        let original = pixels
        for i in 0..<pixels.count where original[i] == 0 {
            let x = i % w, y = i / w
            if (x > 0 && original[i - 1] != 0) || (x + 1 < w && original[i + 1] != 0)
                || (y > 0 && original[i - w] != 0) || (y + 1 < h && original[i + w] != 0)
            {
                pixels[i] = c | 0xff000000
            }
        }
    }
    func cgImage(scale: Int = 1) -> CGImage {
        precondition(scale >= 1)
        let width = w * scale, height = h * scale
        var raster = [Ink](repeating: 0, count: width * height)
        for y in 0..<h {
            for x in 0..<w {
                var c = pixels[y * w + x]
                if c == 0 { continue }
                let a = Int(c >> 24)
                if a != 255 {
                    let (r, g, b) = channels(c)
                    c = alpha(rgb((r * a + 127) / 255, (g * a + 127) / 255, (b * a + 127) / 255), a)
                }
                for i in 0..<scale {
                    for j in 0..<scale { raster[(y * scale + i) * width + x * scale + j] = c }
                }
            }
        }
        let bytes = raster.withUnsafeBytes { Data($0) }
        let bitmap = CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue
        return CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
            bytesPerRow: 4 * width, space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: bitmap), provider: CGDataProvider(data: bytes as CFData)!,
            decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    }
}

extension CGImage {
    public func writePNG(_ url: URL) throws {
        guard let output = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { throw CocoaError(.fileWriteUnknown) }
        CGImageDestinationAddImage(output, self, nil)
        if !CGImageDestinationFinalize(output) { throw CocoaError(.fileWriteUnknown) }
    }
}
