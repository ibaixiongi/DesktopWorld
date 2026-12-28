import WorldCore

/// A facade can be decorated in ordinary left-to-right pixel coordinates.
struct Face {
    let canvas: Pad
    let origin: Point
    let slope: Int
    init(_ canvas: Pad, _ origin: Point, slope: Int) {
        self.canvas = canvas
        self.origin = origin
        self.slope = slope
    }
    func p(_ u: Int, _ v: Int) -> Point { origin.offset(u, v + slope * (u >> 1)) }
    func dot(_ u: Int, _ v: Int, _ c: Ink) { canvas.dot(p(u, v), c) }
    func rect(_ u: Int, _ v: Int, _ w: Int, _ h: Int, _ c: Ink) {
        guard w > 0 && h > 0 else { return }
        for x in u..<(u + w) {
            let pos = p(x, v)
            canvas.rect(pos.x, pos.y, 1, h, c)
        }
    }
    func box(_ u: Int, _ v: Int, _ w: Int, _ h: Int, _ fill: Ink, _ edge: Ink = outline, cut: Int = 0) {
        for i in 0..<w {
            let end = min(i, w - 1 - i)
            let delta = max(0, cut - end)
            rect(u + i, v + delta, 1, h - 2 * delta, edge)
            if end != 0 { rect(u + i, v + delta + 1, 1, h - 2 * delta - 2, fill) }
        }
    }
    func line(_ u: Int, _ v: Int, _ x: Int, _ y: Int, _ c: Ink) {
        canvas.line(p(u, v), p(x, y), c)
    }
    func pattern(_ u: Int, _ v: Int, _ rows: [String], _ colors: [Character: Ink], scale: Int = 1) {
        for (j, row) in rows.enumerated() {
            for (i, key) in row.enumerated() {
                if let c = colors[key] { rect(u + i * scale, v + j * scale, scale, scale, c) }
            }
        }
    }
    func window(_ u: Int, _ v: Int, _ w: Int, _ h: Int, lit: Bool = true, sill: Ink? = nil, frame: Bool = true) {
        box(u, v, w, h, slope > 0 ? 0x34759b : 0x38507b, 0x36334e)
        rect(u + 1, v + 2, w - 2, h - 3, lit ? inkGlass : 0x5796b7)
        rect(u + 1, v + 2, w - 2, 1, lit ? 0xbaf8ef : 0x6aafc8)
        rect(u + 2, v + 3, 1, h - 5, lit ? 0xbaf8ef : 0x71bdd0)
        if w > 6 {
            line(u + w - 4, v + 2, u + 2, v + h - 3, lit ? 0xbaf8ef : 0x82c8dd)
            if frame { rect(u + w / 2, v + 1, 1, h - 2, 0x41466a) }
        }
        if h >= 10 && frame { rect(u, v + 4, w, 1, 0x3c4562) }
        if let sill {
            rect(u - 1, v + h, w + 2, 1, 0x51435a)
            rect(u - 1, v + h - 1, w + 2, 1, sill)
        }
    }
}

struct Paint {
    var top: Ink
    var left: Ink
    var right: Ink
    init(_ top: Ink, _ left: Ink, _ right: Ink) {
        self.top = top
        self.left = left
        self.right = right
    }
    static let ivory = Paint(0xfff8db, 0xffdfa6, 0xd59778)
    static let butter = Paint(0xffe483, 0xffb04b, 0xd36343)
    static let rust = Paint(0xff9766, 0xeb6146, 0x983d4a)
    static let rose = Paint(0xffc6a1, 0xff846f, 0xba4662)
    static let steel = Paint(0xa6cbda, 0x7599b5, 0x526788)
    static let navy = Paint(0x64759a, 0x435373, 0x303453)
    static let teal = Paint(0x89edd2, 0x3ac2ae, 0x28758b)
    static let blue = Paint(0x94dcff, 0x529ccc, 0x405990)
    static let timber = Paint(0xffd07d, 0xd68a4e, 0x95514a)
}

extension Pad {
    func flatFace() -> Face { Face(self, .zero, slope: 0) }
    /// Front-low corner, left face width, right face width, height above the ground.
    @discardableResult func block(
        _ base: Point, _ a: Int, _ b: Int, _ height: Int, _ colors: Paint,
        edge: Ink = outline, trim: Bool = true
    ) -> (Face, Face) {
        let top = base.offset(0, -height)
        let l = Face(self, top.offset(-a, -(a >> 1)), slope: 1)
        let r = Face(self, top, slope: -1)
        l.rect(0, 0, a, height + 1, colors.left)
        r.rect(0, 0, b + 1, height + 1, colors.right)
        if height > 1 {
            l.rect(0, 0, 1, height, edge)
            r.rect(b, 0, 1, height, edge)
            l.rect(0, height, a, 1, edge)
            r.rect(0, height, b + 1, 1, edge)
            r.rect(0, 0, 1, height, trim ? edge : colors.right)
            if trim && a > 2 && b > 2 {
                l.rect(a - 1, 0, 1, height, mix(colors.left, colors.top, 0.55))
                r.rect(1, 0, 1, height, mix(colors.right, colors.left, 0.4))
            }
        }
        roof(top, a, b, colors.top, edge)
        return (l, r)
    }
    func roof(_ base: Point, _ a: Int, _ b: Int, _ color: Ink, _ edge: Ink? = nil) {
        let left = base.offset(-a, -(a >> 1)), right = base.offset(b, -(b >> 1))
        let back = left.offset(b, -(b >> 1))
        poly([left, back, right, base], color)
        if let edge {
            for i in 0...a {
                dot(left.offset(i, i >> 1), edge)
                dot(back.offset(i, i >> 1), edge)
            }
            for i in 0...b {
                dot(left.offset(i, -(i >> 1)), edge)
                dot(base.offset(i, -(i >> 1)), edge)
            }
        }
    }
    func crate(_ p: Point, _ n: Int = 8, bright: Bool = false) {
        let (face, side) = block(p, n, n, n - 1, bright ? .butter : .timber)
        let band: Ink = bright ? 0xfff6cd : 0xffe3a3
        face.rect(n / 2 - 1, 1, 2, n / 2, band)
        side.rect(2, n - 4, 2, 2, 0xffdda0)
        if n >= 8 {
            face.rect(1, n - 4, 3, 2, milk)
            face.dot(2, n - 3, 0x835348)
        }
        for k in 1..<n {
            rect(p.x - n / 2 + k - 1, p.y - n + 1 - n / 4 - (k >> 1), 2, 1, band)
        }
    }
    func wire(_ a: Point, _ b: Point, _ dip: Int, _ c: Ink = outline, bulbs: Bool = false) {
        let span = max(abs(b.x - a.x), 1)
        for i in 0...span {
            let f = Double(i) / Double(span)
            let p = a.lerp(to: b, f).offset(0, Int((4 * Double(dip) * f * (1 - f)).rounded()))
            dot(p, c)
            if bulbs && i % 7 == 3 {
                rect(p.x - 1, p.y + 1, 3, 3, outline)
                rect(p.x - 1, p.y + 1, 2, 2, i % 2 == 0 ? inkLight : coral)
            }
        }
    }
}
