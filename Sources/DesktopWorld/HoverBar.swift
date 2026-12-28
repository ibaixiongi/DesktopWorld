import AppKit
import SwiftUI
import WorldCore

private final class ToolPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
private final class FirstClickHost<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// The tiny strip is the only interactive window in click-through mode. Sampling
/// the pointer while visible requires neither event taps nor Input Monitoring.
@MainActor
final class HoverBar: NSObject {
    unowned let model: Controller
    let window: NSPanel
    private var timer: Timer?
    private var enter: TimeInterval?
    private var leave: TimeInterval?
    private var dragOrigin: NSPoint?
    private var startingPoint: NSPoint?
    private var dragMoved = false
    var enabled = false {
        didSet {
            guard enabled != oldValue else { return }
            if enabled {
                let t = Timer(timeInterval: 0.16, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
                t.tolerance = 0.036
                RunLoop.main.add(t, forMode: .common)
                timer = t
            } else {
                timer?.invalidate()
                timer = nil
                dismiss()
            }
        }
    }
    init(_ model: Controller) {
        self.model = model
        let bounds = NSRect(x: 0, y: 0, width: 318, height: 44)
        window = ToolPanel(
            contentRect: bounds, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        super.init()
        window.title = "桌面背后的世界 · 快捷工具"
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.hidesOnDeactivate = false
        window.isReleasedWhenClosed = false
        window.isMovable = false
        window.animationBehavior = .none
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        let host = FirstClickHost(rootView: ToolStrip(model: model, bar: self))
        host.frame = bounds
        window.contentView = host
    }

    func place() {
        guard let screen = model.desktop.window.screen ?? NSScreen.main else { return }
        let safe = screen.visibleFrame.insetBy(dx: 6, dy: 6)
        let frame = model.desktop.window.frame
        let size = window.frame.size
        let x = min(safe.maxX - size.width, max(safe.minX, frame.midX - size.width / 2))
        // Park over the empty upper margin when the island fills the screen.
        let y = min(safe.maxY - size.height, max(safe.minY, frame.maxY + 3))
        let point = NSPoint(x: x.rounded(), y: y.rounded())
        if window.frame.origin != point { window.setFrameOrigin(point) }
        let level = NSWindow.Level(rawValue: model.desktop.window.level.rawValue + 1)
        if window.level != level { window.level = level }
    }
    private func dismiss() {
        enter = nil
        leave = nil
        dragOrigin = nil
        startingPoint = nil
        if window.isVisible { window.orderOut(nil) }
    }
    @objc private func tick() {
        if dragOrigin != nil && NSEvent.pressedMouseButtons & 1 == 0 { endDrag() }
        update(at: NSEvent.mouseLocation, now: ProcessInfo.processInfo.systemUptime, pressing: NSEvent.pressedMouseButtons != 0)
    }
    func update(at pointer: NSPoint, now: TimeInterval, pressing: Bool = false) {
        guard enabled, model.desktop.window.isVisible, !model.desktop.view.isPaused else {
            dismiss()
            return
        }
        if dragOrigin != nil || pressing {
            enter = nil
            return
        }
        if window.isVisible {
            let inStrip = window.frame.insetBy(dx: -8, dy: -9).contains(pointer)
            let inBoard = model.desktop.window.frame.insetBy(dx: -4, dy: -5).contains(pointer)
            if inStrip || inBoard {
                leave = nil
                return
            }
            if let leave {
                if now - leave > 0.48 { dismiss() }
            } else {
                leave = now
            }
        } else if model.desktop.underPointer(pointer) {
            if let enter {
                if now - enter >= 0.24 {
                    place()
                    window.orderFrontRegardless()
                    leave = nil
                }
            } else {
                enter = now
            }
        } else {
            enter = nil
        }
    }
    func startDrag(_ at: NSPoint) {
        startingPoint = at
        dragOrigin = model.desktop.window.frame.origin
        dragMoved = false
    }
    func drag(_ pointer: NSPoint) {
        guard let start = startingPoint, let origin = dragOrigin else { return }
        let x = pointer.x - start.x, y = pointer.y - start.y
        guard dragMoved || hypot(x, y) > 2 else { return }
        dragMoved = true
        model.desktop.drag(to: NSPoint(x: (origin.x + x).rounded(), y: (origin.y + y).rounded()))
        place()
    }
    func endDrag() {
        guard dragOrigin != nil else { return }
        if dragMoved { model.desktop.didDrag() }
        dragOrigin = nil
        startingPoint = nil
        place()
    }
}

private final class GripView: NSView {
    weak var bar: HoverBar?
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
    override func mouseDown(with event: NSEvent) { bar?.startDrag(NSEvent.mouseLocation) }
    override func mouseDragged(with event: NSEvent) { bar?.drag(NSEvent.mouseLocation) }
    override func mouseUp(with event: NSEvent) { bar?.endDrag() }
}
private struct Grip: NSViewRepresentable {
    unowned let bar: HoverBar
    func makeNSView(context: Context) -> GripView {
        let view = GripView()
        view.bar = bar
        view.toolTip = "拖动城市"
        view.setAccessibilityLabel("拖动城市")
        return view
    }
    func updateNSView(_ view: GripView, context: Context) {}
}
private struct ToolStrip: View {
    @ObservedObject var model: Controller
    unowned let bar: HoverBar
    private func icon(
        _ name: String, _ title: String, highlight: Bool = false, enabled: Bool = true, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: name).font(.system(size: 14, weight: .semibold))
                .frame(width: 28, height: 29)
                .foregroundStyle(highlight ? ConsoleInk.jade : ConsoleInk.navy)
                .background(highlight ? ConsoleInk.sea : ConsoleInk.light, in: RoundedRectangle(cornerRadius: 7))
                .contentShape(Rectangle())
        }.disabled(!enabled).opacity(enabled ? 1 : 0.34).help(title).accessibilityLabel(title)
    }
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                .font(.system(size: 15, weight: .semibold)).foregroundStyle(ConsoleInk.muted)
                .frame(width: 29, height: 31).overlay(Grip(bar: bar))
            icon("minus.magnifyingglass", "缩小城市", enabled: model.islandSize != .mini) { model.zoom(-1) }
            icon("plus.magnifyingglass", "放大城市", enabled: model.islandSize != .largest) { model.zoom(1) }
            icon(
                model.mode.corner ? "arrow.up.left.and.arrow.down.right" : "arrow.down.right.square",
                model.mode.corner ? "恢复自由布局" : "收进右下角", highlight: model.mode.corner
            ) {
                model.setMode(model.mode.corner ? .expanded : .right)
            }
            icon(
                model.preferences.clickThrough ? "cursorarrow.rays" : "hand.point.up.left.fill",
                model.preferences.clickThrough ? "关闭穿透，点选小人" : "开启鼠标穿透", highlight: !model.preferences.clickThrough
            ) {
                model.binding(\.clickThrough).wrappedValue.toggle()
            }
            icon("square.grid.2x2.fill", "打开城市控制台") { model.showPanel(.city) }
            icon("eye.slash", "隐藏城市（" + model.shortcutLabel + "）") { model.toggleVisibility() }
            Button {
                model.quit()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "power")
                    Text("退出")
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(.white).frame(width: 63, height: 28)
            }.buttonStyle(KeycapStyle(fill: Color(hex: 0xbf383c), edge: Color(hex: 0x822938)))
                .help("完全退出并保存进度").accessibilityLabel("退出桌面背后的世界")
        }
        .buttonStyle(.plain)
        .frame(width: 318, height: 44)
        .background(ConsoleInk.paper, in: RoundedRectangle(cornerRadius: 13))
        .overlay(RoundedRectangle(cornerRadius: 13).strokeBorder(ConsoleInk.navy.opacity(0.6), lineWidth: 1))
        .environment(\.colorScheme, .light)
    }
}
