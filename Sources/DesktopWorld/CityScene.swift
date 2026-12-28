import AppKit
import SpriteKit
import WorldArt
import WorldCore

/// The scene contains only sprites. Geometry, collisions with the art and the
/// offline previews all work in the same 576 × 384 top-left pixel grid.
final class CityScene: SKScene {
    struct Material {
        let texture: SKTexture
        let anchor: Point
        let size: CGSize
    }
    final class Slot {
        let node = SKSpriteNode()
        var tile: Tile?
        var anchor = Point.zero
        var used = 0
        init() {
            node.anchorPoint = CGPoint(x: 0, y: 1)
            node.blendMode = .alpha
        }
    }

    let town: Town
    private let catalog = Catalog()
    private var clock: TimeInterval?
    private var slots = [Int: Slot]()
    private var textures = [Tile: Material]()
    private var light: Sunlight?
    private var frames = 0
    private var highMotion = true
    private var previousRate = 0
    private var loweredForLoad = false
    private var batterySaving = false
    private var recentIcons: [(String, SKTexture)] = []
    private let plaque = SKSpriteNode(
        color: NSColor(calibratedRed: 0.15, green: 0.21, blue: 0.34, alpha: 1),
        size: CGSize(width: 22, height: 20))
    private let appMark = SKSpriteNode()
    private(set) var layers: [SpriteLayer] = []
    var onTourComplete: (@MainActor () -> Void)?
    var selected: Int?
    var reduceMotion = false
    var frameCount: Int { frames }
    var textureCount: Int { textures.count }

    init(town: Town) {
        self.town = town
        super.init(size: CGSize(width: Map.width, height: Map.height))
        scaleMode = .aspectFit
        anchorPoint = .zero
        backgroundColor = .clear
        let sign = Landmark.studio.base.offset(-7, -72)
        plaque.position = CGPoint(x: sign.x, y: Map.height - sign.y)
        plaque.zPosition = CGFloat(Landmark.studio.base.y) + 0.06
        plaque.isHidden = true
        appMark.size = CGSize(width: 20, height: 20)
        appMark.zPosition = 0.01
        plaque.addChild(appMark)
        addChild(plaque)
    }
    required init?(coder: NSCoder) { fatalError("CityScene is constructed in code") }
    func resetClock() { clock = nil }
    /// Installed apps can lend the billboard their real icon. Keep only tiny
    /// downsampled textures in memory. No icon files are copied to the bundle.
    @MainActor func storeBadge(_ icon: NSImage, for name: String) {
        guard let source = icon.cgImage(forProposedRect: nil, context: nil, hints: nil),
            let context = CGContext(
                data: nil, width: 20, height: 20, bitsPerComponent: 8, bytesPerRow: 80,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return }
        context.interpolationQuality = .high
        context.draw(source, in: CGRect(x: 0, y: 0, width: 20, height: 20))
        guard let small = context.makeImage() else { return }
        let texture = SKTexture(cgImage: small)
        texture.filteringMode = .nearest
        recentIcons.removeAll { $0.0 == name }
        recentIcons.append((name, texture))
        if recentIcons.count > 8 { recentIcons.removeFirst() }
    }
    var hasBadge: Bool { !plaque.isHidden && appMark.texture != nil }
    override func didMove(to view: SKView) {
        resetClock()
        display()
    }
    override func update(_ currentTime: TimeInterval) {
        // Never replay the entire interval following screen lock or sleep.
        let dt = min(0.18, max(0, currentTime - (clock ?? currentTime)))
        clock = currentTime
        let wasDemo = town.demo
        town.advance(dt)
        if wasDemo && !town.demo, let onTourComplete {
            DispatchQueue.main.async { onTourComplete() }
        }
        display()
    }
    func containsPixel(_ p: Point) -> Bool { catalog.opaque(at: p, in: layers) }
    func inspectWindow(_ p: Point) -> Int? {
        guard (54...155).contains(p.x) && (30...110).contains(p.y) else { return nil }
        return town.residents.min { $0.home.window.distance(to: p) < $1.home.window.distance(to: p) }
            .flatMap { $0.home.window.distance(to: p) <= 9 ? $0.id : nil }
    }
    func inspectResident(_ p: Point) -> Int? {
        town.residents.filter { r in
            abs(r.cityPoint.x - p.x) < (r.indoors ? 6 : 13) && (-5...(r.indoors ? 6 : 26)).contains(r.cityPoint.y - p.y)
        }.min { a, b in
            a.cityPoint.offset(0, a.indoors ? 0 : -10).distance(to: p)
                < b.cityPoint.offset(0, b.indoors ? 0 : -10).distance(to: p)
        }?.id
    }
    private func material(_ tile: Tile) -> Material {
        if let m = textures[tile] { return m }
        let sprite = catalog.sprite(tile)
        let texture = SKTexture(cgImage: sprite.image)
        texture.filteringMode = .nearest
        let m = Material(
            texture: texture, anchor: sprite.anchor,
            size: CGSize(width: sprite.image.width, height: sprite.image.height))
        textures[tile] = m
        return m
    }
    private func rebuildAtlas() {
        let atlas = catalog.atlas(for: layers)
        let page = SKTexture(cgImage: atlas.image)
        page.filteringMode = .nearest
        let width = CGFloat(atlas.image.width), height = CGFloat(atlas.image.height)
        textures.removeAll(keepingCapacity: true)
        for (tile, cell) in atlas.cells {
            let b = cell.bounds
            let rect = CGRect(x: b.minX / width, y: 1 - b.maxY / height, width: b.width / width, height: b.height / height)
            let texture = SKTexture(rect: rect, in: page)
            texture.filteringMode = .nearest
            textures[tile] = Material(texture: texture, anchor: cell.anchor, size: b.size)
        }
        // A hidden node must not retain a previous light level's complete page.
        for slot in slots.values {
            slot.tile = nil
            slot.node.texture = nil
        }
    }
    func updateFrameRate() {
        // The demonstration can play at full speed. When the real CPU is
        // already busy, the queue of slow cars needs fewer frames.
        loweredForLoad = town.systemBusy && !town.demo
        batterySaving = town.conditions.lowBattery || town.conditions.pressure == .critical
        let lowPower =
            reduceMotion || loweredForLoad || town.conditions.lowBattery || town.conditions.pressure == .critical
            || ProcessInfo.processInfo.isLowPowerModeEnabled
        let target = lowPower ? 12 : (highMotion ? 30 : 15)
        if let view, view.preferredFramesPerSecond != target {
            view.preferredFramesPerSecond = target
        }
        previousRate = target
    }
    private func display() {
        frames &+= 1
        let sun = Sunlight(hour: town.hour, weather: town.weather)
        let busy = town.demo || town.jobs > 0 || town.truck != nil || town.congestion > 0.05 || selected != nil
        if busy != highMotion || previousRate == 0 || loweredForLoad != (town.systemBusy && !town.demo)
            || batterySaving != (town.conditions.lowBattery || town.conditions.pressure == .critical)
        {
            highMotion = busy
            updateFrameRate()
        }
        layers = Composition(town, selected: selected, reducedMotion: reduceMotion || batterySaving).layers
        if sun != light || textures.count > 880 {
            light = sun
            rebuildAtlas()
        }
        if town.storeys == 7, town.studioOrigin == .system,
            let icon = recentIcons.last(where: { $0.0 == town.studioName })?.1
        {
            if appMark.texture !== icon { appMark.texture = icon }
            if plaque.isHidden { plaque.isHidden = false }
        } else if !plaque.isHidden {
            plaque.isHidden = true
        }
        for layer in layers {
            let slot: Slot
            if let found = slots[layer.id] {
                slot = found
            } else {
                slot = Slot()
                addChild(slot.node)
                slots[layer.id] = slot
            }
            let node = slot.node
            slot.used = frames
            if slot.tile != layer.tile {
                let m = material(layer.tile)
                slot.tile = layer.tile
                slot.anchor = m.anchor
                node.texture = m.texture
                node.size = m.size
            }
            let scale: CGFloat = layer.mirror ? -1 : 1
            if node.xScale != scale { node.xScale = scale }
            let x = layer.point.x + (layer.mirror ? slot.anchor.x + 1 : -slot.anchor.x)
            let y = Map.height - layer.point.y + slot.anchor.y
            let pos = CGPoint(x: x, y: y)
            if node.position != pos { node.position = pos }
            if node.zPosition != layer.depth { node.zPosition = layer.depth }
            if node.alpha != layer.opacity { node.alpha = layer.opacity }
            if node.isHidden { node.isHidden = false }
        }
        for slot in slots.values where slot.used != frames && !slot.node.isHidden {
            slot.node.isHidden = true
        }
    }
}
