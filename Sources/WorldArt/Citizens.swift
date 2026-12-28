import WorldCore

enum Citizens {
    struct Outfit {
        let shirt: Paint
        let hair: Ink
        let skin: Ink
        let accessory: Ink
        init(_ shirt: Paint, _ hair: Ink, _ skin: Ink, _ accessory: Ink) {
            self.shirt = shirt
            self.hair = hair
            self.skin = skin
            self.accessory = accessory
        }
    }
    static let outfits = [
        Outfit(.rust, 0x7c3f35, 0xffcc92, 0xff7651),
        Outfit(.teal, 0x3b3c55, 0xd58b5e, 0x59d7b6),
        Outfit(.blue, 0x92444c, 0xffc087, 0xffc642),
        Outfit(.butter, 0x553348, 0xffdaa2, 0x529beb),
        Outfit(.rose, 0xbd4d66, 0xffd9ac, 0xff9ba2),
        Outfit(.teal, 0x286977, 0xffc38f, 0x80ce69),
        Outfit(Paint(0xd6c7ff, 0x9983e8, 0x615fa1), 0x67497e, 0xffd8a1, 0xb2a2ff),
        Outfit(.butter, 0x904e45, 0xe69a68, 0xffdc87),
        Outfit(.rust, 0xc4533e, 0xffc793, 0xfac239),
        Outfit(.blue, 0x3a3857, 0xb87556, 0x83e8f7),
        Outfit(Paint(0xffd8ac, 0x9d6862, 0x704255), 0x56384d, 0xffcc91, 0xffefc8),
        Outfit(Paint(0xcded8e, 0x6cb274, 0x357066), 0x5a4051, 0xffd4a5, 0xb3dd62),
    ]

    /// Sprites face right. Reflection happens in the scene, not the pixel cache.
    static func draw(_ id: Int, _ pose: Pose, _ phase: Int) -> Pad {
        let a = Pad(72, 52, Point(28, 41)), b = a.anchor
        let o = outfits[id]
        let frame = phase % 4
        let tick = frame % 2
        let handsUp = pose == .cheer || pose == .dance
        let moving = pose.walking
        let seated = pose == .nap || pose == .fish || pose == .reel
        var bob = moving ? tick : ((frame == 1 || frame == 2) ? 1 : 0)
        if seated { bob = -3 }
        if handsUp { bob = (frame == 1 ? 3 : tick) }
        if pose == .pack || pose == .collect || pose == .hammer { bob = frame == 2 ? -2 : 0 }
        let hip = b.offset(0, -4 - bob)
        let head = hip.offset(0, -9)
        let trouser: Ink = id % 2 == 1 ? 0x354b71 : 0x474068
        if pose == .nap {
            a.oval(b.x + 1, b.y - 2, 10, 3, 0xa2546e, outline)
            a.rect(b.x - 8, b.y - 3, 17, 2, 0xff806d)
            for i in 0...3 { a.rect(b.x - 7 + 4 * i, b.y - 3, 2, 2, 0xffe69f) }
        }
        for leg in [0, 1] {
            let stride = moving ? [-2, 0, 2, 0][(frame + leg * 2) % 4] : 0
            let shift = leg == 0 ? -2 : 2
            let x = b.x + shift + stride
            let height = (moving && (frame + leg * 2) % 4 == 1) ? 2 : 0
            if !seated {
                let foot = b.offset(shift + stride, -height - (handsUp ? bob : 0))
                a.line(hip.offset(shift, 0), foot.offset(0, -1), outline)
                a.line(hip.offset(shift - 1, 0), foot.offset(-1, -1), trouser)
                a.box(x - 2, foot.y - 2, 5, 3, 0x563d52, outline, cut: 1)
                a.dot(x + 1, foot.y - 1, milk)
            } else {
                a.box(b.x + leg * 4, b.y - 3, 6, 4, trouser)
                a.rect(b.x + leg * 4 + 3, b.y - 3, 2, 2, 0x735269)
            }
        }
        if id == 4 || id == 8 || id == 10 {
            a.box(head.x - 7, head.y - 2, 5, 10, o.hair, outline, cut: 2)
            a.rect(head.x - 6, head.y + 1, 1, 4, mix(o.hair, 0xffc482, 0.34))
        }
        // Clothes, collars, aprons, backpacks.
        let body = hip.offset(0, -4)
        let x = body.x, top = body.y
        a.box(x - 5, top - 1, 10, 8, o.shirt.right, outline, cut: 1)
        a.rect(x - 3, top, 7, 5, o.shirt.left)
        a.rect(x - 3, top + 3, 7, 1, o.shirt.top)
        a.rect(x + 1, top + 1, 2, 2, milk)
        if id == 0 || id == 7 || id == 11 {
            a.box(x - 7, top, 5, 7, id == 0 ? 0xe08442 : 0x825355)
            a.rect(x - 6, top + 1, 3, 1, 0xffc45e)
        }
        if id == 3 || id == 10 {
            a.rect(x - 1, top + 1, 4, 5, milk)
            a.rect(x, top + 3, 2, 2, coral)
        }
        if pose == .hammer || id == 2 {
            a.rect(x - 3, top + 3, 7, 2, 0x724643)
            a.rect(x, top + 3, 2, 2, lemon)
        }
        let arm = moving ? [2, 0, -2, 0][frame] : 0
        func hand(_ from: Point, _ to: Point) {
            for i in -1...1 { a.line(from.offset(i, 0), to.offset(i, 0), i == 0 ? o.shirt.left : outline) }
            a.box(to.x - 2, to.y - 2, 4, 4, o.skin, outline)
            a.dot(to.x, to.y - 1, mix(o.skin, milk, 0.4))
        }
        let shoulder = body.offset(-3, 1)
        let right = body.offset(3, 1)
        let animated = pose == .wave || pose == .chat || pose == .romance
        let armLift = animated ? 3 + tick * 2 : (handsUp ? 8 : 0)
        hand(right, right.offset(2 - arm / 2 + (animated ? 2 : 0), 3 - armLift))
        hand(shoulder, shoulder.offset(arm - 1 - (handsUp ? 2 : 0), handsUp ? -4 + 2 * tick : 3))
        drawHead(a, at: head, id: id, pose: pose, blink: phase > 3, frame: frame)
        accessories(a, at: b, pose: pose, frame: frame, bob: bob, skin: o.skin)
        return a
    }

    private static func drawHead(_ a: Pad, at p: Point, id: Int, pose: Pose, blink: Bool, frame: Int) {
        let o = outfits[id], h = p.x, y = p.y
        let hairLight = mix(o.hair, 0xffc482, 0.34)
        a.box(h - 6, y - 5, 13, 11, o.hair, outline, cut: 3)
        a.box(h - 3, y - 3, 10, 9, o.skin, outline, cut: 2)
        a.rect(h - 4, y - 1, 2, 4, o.skin)
        a.rect(h - 2, y + 4, 6, 1, mix(o.skin, 0xc86053, 0.32))
        a.rect(h - 4, y - 4, 8, 2, o.hair)
        a.rect(h - 4, y - 2, 3, 2, o.hair)
        a.rect(h - 4, y - 4, 6, 1, hairLight)
        a.rect(h + 2, y - 3, 2, 2, o.hair)
        a.rect(h - 5, y - 2, 1, 3, hairLight)
        a.rect(h - 5, y + 1, 2, 2, o.skin)
        for xx in [h, h + 4] {
            if blink || pose == .nap {
                a.rect(xx - 1, y + 1, 2, 1, outline)
            } else if pose == .cheer || pose == .romance {
                a.dot(xx - 1, y + 1, outline)
                a.dot(xx, y, outline)
            } else {
                a.rect(xx, y, 1, 2, deep)
                if id == 11 {
                    a.rect(xx - 1, y - 1, 3, 1, 0x574655)
                    a.rect(xx - 1, y + 2, 3, 1, 0x574655)
                }
            }
        }
        a.rect(h - 2, y + 2, 2, 1, 0xf07369)
        a.dot(h + 5, y + 2, 0xf07369)
        if [.wave, .chat, .romance, .cheer, .dance].contains(pose) { a.rect(h + 1, y + 3, 2, frame % 2 + 1, 0x973b48) }
        if pose == .hammer || id == 2 {
            a.box(h - 6, y - 8, 13, 6, 0xffb91f, outline, cut: 3)
            a.box(h - 7, y - 5, 16, 3, 0xffda52, outline)
            a.rect(h - 1, y - 8, 3, 4, 0xffdf59)
            a.rect(h + 4, y - 4, 3, 1, shine)
            return
        }
        switch id {
        case 0, 1, 3:
            a.box(h - 6, y - 7, 13, 6, o.accessory, outline, cut: 3)
            a.rect(h - 5, y - 4, 11, 2, o.accessory)
            a.rect(h - 4, y - 6, 5, 1, milk)
            a.rect(h + 1, y - 4, 8, 2, outline)
            a.rect(h + 2, y - 4, 6, 1, o.accessory)
            if id == 1 { a.rect(h - 1, y - 7, 2, 4, milk) }
            if id == 3 { a.dot(h + 3, y - 5, milk) }
        case 4, 8:
            a.box(h - 8, y - 6, 6, 6, o.hair, outline, cut: 2)
            a.box(h - 7, y - 4, 5, 4, o.accessory, outline)
            a.rect(h - 5, y - 5, 2, 5, o.accessory)
            a.dot(h - 5, y - 3, milk)
            if id == 8 { a.rect(h, y - 6, 3, 2, hairLight) }
        case 5:
            a.box(h - 2, y - 8, 4, 5, 0x7abd5a)
            a.box(h + 1, y - 9, 5, 4, 0xa8e059)
        case 6:
            a.box(h - 6, y - 7, 12, 5, o.accessory, outline, cut: 2)
            a.box(h - 8, y - 8, 5, 5, milk)
            a.rect(h - 4, y - 4, 9, 2, milk)
        case 7:
            a.box(h - 7, y - 8, 13, 6, 0xf7b450, outline, cut: 3)
            a.rect(h - 6, y - 5, 12, 2, coral)
            a.box(h - 9, y - 4, 19, 4, 0xffdc74, outline)
        case 9:
            a.rect(h - 5, y - 5, 10, 1, 0x537b9d)
            a.box(h - 7, y - 3, 5, 6, inkGlass)
            a.rect(h - 6, y - 1, 3, 1, inkGleam)
            a.rect(h - 7, y - 9, 2, 7, outline)
            a.rect(h - 7, y - 9, 3, 3, coral)
        case 10:
            a.box(h - 5, y - 7, 11, 4, milk)
            a.rect(h - 2, y - 7, 3, 2, 0xf47250)
        default:
            a.rect(h - 3, y - 6, 3, 3, hairLight)
            a.rect(h - 5, y, 3, 1, outline)
        }
    }
}
