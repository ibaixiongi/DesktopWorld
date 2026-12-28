import AppKit
import SpriteKit
import WorldArt
import WorldCore

enum IslandSize: Int, CaseIterable, Identifiable {
    case mini = 4, small = 0, normal, large, largest
    var id: Int { rawValue }
    var title: String { ["小", "中", "大", "全幅", "迷你"][rawValue] }
    /// The three common sizes use whole backing pixels on Retina screens.
    /// Leave space for two larger sizes even on a small MacBook display.
    func fitting(_ available: CGSize) -> CGSize {
        let maxWidth = min(available.width, available.height * 1.5)
        let cap: CGFloat
        switch self {
        case .mini: cap = min(288, maxWidth * 0.33)
        case .small: cap = min(576, maxWidth * 0.64)
        case .normal: cap = min(864, maxWidth * 0.86)
        case .large: cap = min(1152, maxWidth * 0.93)
        case .largest: cap = maxWidth
        }
        // Keep the 3:2 aspect ratio, including when fitting the usable screen.
        let unit = max(1, floor(cap / 3))
        return CGSize(width: unit * 3, height: unit * 2)
    }
}

enum IslandLocation: Int, CaseIterable, Identifiable {
    case left, middle, right, custom
    var id: Int { rawValue }
    var label: String { ["左下", "居中", "右下", "自定"][rawValue] }
}

private final class IslandPanel: NSPanel {
    override var canBecomeMain: Bool { false }
    override var canBecomeKey: Bool { false }
}

private final class InteractionView: NSView {
    weak var owner: DesktopLayer?
    var origin: NSPoint?
    var start: NSPoint?
    var dragged = false
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    func pixel(_ location: NSPoint) -> Point {
        let p = convert(location, from: nil)
        return Point(Int(p.x * CGFloat(Map.width) / bounds.width), Int(p.y * CGFloat(Map.height) / bounds.height))
    }
    override func mouseDown(with event: NSEvent) {
        guard let owner, owner.scene.containsPixel(pixel(event.locationInWindow)) else { return }
        origin = window?.frame.origin
        start = NSEvent.mouseLocation
        dragged = false
    }
    override func mouseDragged(with event: NSEvent) {
        guard let origin, let start, let owner else { return }
        let pointer = NSEvent.mouseLocation
        let dx = pointer.x - start.x, dy = pointer.y - start.y
        if !dragged && hypot(dx, dy) < 3 { return }
        dragged = true
        owner.drag(to: NSPoint(x: (origin.x + dx).rounded(), y: (origin.y + dy).rounded()))
    }
    override func mouseUp(with event: NSEvent) {
        guard let owner, start != nil else { return }
        start = nil
        if dragged { owner.didDrag() } else { owner.select(at: pixel(event.locationInWindow)) }
    }
    override func rightMouseDown(with event: NSEvent) { owner?.onMenu?() }
}

@MainActor
final class DesktopLayer {
    let scene: CityScene
    let view: SKView
    let window: NSPanel
    private let interaction: InteractionView
    var onHome: ((Int) -> Void)?
    var onResident: ((Int) -> Void)?
    var onBuilding: ((Landmark) -> Void)?
    var onMenu: (() -> Void)?
    var onMove: ((Double, Double, String) -> Void)?
    init(town: Town) {
        let size = NSSize(width: Map.width, height: Map.height)
        let bounds = NSRect(origin: .zero, size: size)
        scene = CityScene(town: town)
        view = SKView(frame: bounds)
        window = IslandPanel(
            contentRect: bounds, styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false)
        interaction = InteractionView(frame: bounds)
        window.title = "桌面背后的世界"
        window.isReleasedWhenClosed = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.animationBehavior = .none
        window.ignoresMouseEvents = true
        window.hidesOnDeactivate = false
        window.isMovable = false
        window.isExcludedFromWindowsMenu = true
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        let root = NSView(frame: bounds)
        root.wantsLayer = true
        root.layer?.backgroundColor = NSColor.clear.cgColor
        window.contentView = root
        view.allowsTransparency = true
        view.ignoresSiblingOrder = true
        view.isAsynchronous = false
        view.preferredFramesPerSecond = 24
        view.autoresizingMask = [.width, .height]
        interaction.autoresizingMask = [.width, .height]
        interaction.owner = self
        root.addSubview(view)
        root.addSubview(interaction)
        view.presentScene(scene)
    }

    static func screenID(_ screen: NSScreen) -> String {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.stringValue ?? "-"
    }
    func layout(_ preferences: Preferences) {
        guard
            let screen = NSScreen.screens.first(where: { Self.screenID($0) == preferences.screen })
                ?? NSScreen.main ?? NSScreen.screens.first
        else { return }
        let frame = screen.visibleFrame.insetBy(dx: 6, dy: 6)
        let size = preferences.size.fitting(frame.size)
        let w = size.width, h = size.height
        let fx = preferences.location == .custom ? preferences.positionX : Double(preferences.location.rawValue) * 0.5
        let fy = preferences.location == .custom ? preferences.positionY : (preferences.location == .middle ? 0.44 : 0)
        let x = frame.minX + (frame.width - w) * min(1, max(0, fx))
        let y = frame.minY + (frame.height - h) * min(1, max(0, fy))
        window.setFrame(NSRect(x: x.rounded(), y: y.rounded(), width: w, height: h), display: true)
    }
    func configure(_ p: Preferences) {
        let level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        window.level = p.pinned ? .floating : level
        window.ignoresMouseEvents = p.clickThrough
        scene.reduceMotion = p.eco || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        scene.updateFrameRate()
        layout(p)
    }
    func show(_ visible: Bool) {
        scene.resetClock()
        view.isPaused = !visible
        if visible { window.orderFrontRegardless() } else { window.orderOut(nil) }
    }
    func suspend(_ pause: Bool) {
        scene.resetClock()
        view.isPaused = pause
    }
    func drag(to point: NSPoint) { window.setFrameOrigin(point) }
    func didDrag() {
        guard let screen = window.screen ?? NSScreen.main else { return }
        let frame = screen.visibleFrame.insetBy(dx: 6, dy: 6)
        let x = (window.frame.minX - frame.minX) / max(1, frame.width - window.frame.width)
        let y = (window.frame.minY - frame.minY) / max(1, frame.height - window.frame.height)
        onMove?(min(1, max(0, x)), min(1, max(0, y)), Self.screenID(screen))
    }
    func underPointer(_ global: NSPoint) -> Bool {
        guard window.isVisible, window.frame.contains(global) else { return false }
        let p = interaction.pixel(window.convertPoint(fromScreen: global))
        return scene.containsPixel(p)
    }
    func select(at point: Point) {
        if let id = scene.inspectWindow(point) {
            onHome?(id)
            return
        }
        if let id = scene.inspectResident(point) {
            onResident?(id)
            return
        }
        let places = Landmark.allCases.filter { place in
            let offset = point - place.base
            return abs(offset.x) < (place == .terminal ? 61 : 40) && offset.y <= 2
                && offset.y >= (place == .terminal ? -120 : -74)
        }
        if let place = places.min(by: {
            $0.base.offset(0, -28).distance(to: point) < $1.base.offset(0, -28).distance(to: point)
        }) {
            onBuilding?(place)
        } else {
            onMenu?()
        }
    }
}
