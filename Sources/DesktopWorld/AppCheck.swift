import AppKit
import Foundation
import MacSignals
import SpriteKit
import WorldArt
import WorldCore

/// An opt-in local smoke test. Captures only this process's own SpriteKit
/// texture and control view. It never requests screen recording permission.
@MainActor
final class AppCheck {
    private unowned let model: Controller
    private let folder: URL
    private var messages: [String] = []
    private var failures = 0
    private var start = ProcessInfo.processInfo.systemUptime
    private var startFrame = 0
    private var hiddenFrame = 0
    private var quitObserver: NSObjectProtocol?
    init(_ model: Controller) {
        self.model = model
        let args = model.args
        let option = args.contains("--profile") ? "--profile" : "--smoke-test"
        let i = (args.firstIndex(of: option) ?? 0) + 1
        let path = args.indices.contains(i) ? args[i] : FileManager.default.temporaryDirectory.path
        folder = URL(fileURLWithPath: path, isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }
    private func cpu() -> Double {
        var usage = rusage()
        getrusage(RUSAGE_SELF, &usage)
        return Double(usage.ru_utime.tv_sec + usage.ru_stime.tv_sec) + Double(usage.ru_utime.tv_usec + usage.ru_stime.tv_usec)
            / 1e6
    }
    private func log(_ line: String) {
        messages.append(line)
        try? messages.joined(separator: "\n").write(
            to: folder.appendingPathComponent("report.txt"), atomically: true, encoding: .utf8)
        print(line)
    }
    private func expect(_ value: Bool, _ title: String) {
        if !value { failures += 1 }
        log((value ? "PASS " : "FAIL ") + title)
    }
    private func later(_ interval: Double, _ action: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + interval) { action() }
    }
    func begin() {
        log("DesktopWorld runtime verification")
        checkMigration()
        log("Screens \(NSScreen.screens.map { $0.visibleFrame }) / island \(model.desktop.window.frame)")
        start = ProcessInfo.processInfo.systemUptime
        startFrame = model.desktop.scene.frameCount
        if model.args.contains("--check-first-tour") {
            expect(
                model.mode == .expanded && model.world.activeSeconds == 0, "first launch starts expanded, city time untouched")
            expect(model.demo && model.firstTour && !model.sensors.watching, "first launch starts the tour")
            later(4) { self.pauseTour() }
        } else if model.args.contains("--profile") {
            model.setDemo(false)
            later(2) { self.profile() }
        } else {
            later(0.3) { self.firstFrame() }
        }
    }
    private func checkMigration() {
        do {
            var legacy = Preferences()
            legacy.hasSeenTour = true
            legacy.location = .custom
            legacy.positionX = 0.34
            legacy.size = .small
            legacy.clickThrough = false
            legacy.eco = true
            let data = try JSONEncoder().encode(legacy)
            guard var values = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                expect(false, "preferences are not an object")
                return
            }
            for key in ["desk", "hover", "player", "months", "climate"] { values.removeValue(forKey: key) }
            var restored = try JSONDecoder().decode(Preferences.self, from: JSONSerialization.data(withJSONObject: values))
            expect(
                restored.mode == .expanded && restored.size == .small && restored.location == .custom
                    && restored.positionX == 0.34 && !restored.clickThrough && restored.eco && restored.hasSeenTour,
                "v1 preferences retain layout and settings")
            expect(
                restored.weather == .automatic && restored.season == .automatic && restored.toolbar && restored.music,
                "v1 preferences gain local weather and controls")
            restored.mode = .left
            restored.weather = .storm
            restored.season = .summer
            restored.toolbar = false
            restored.music = false
            let updated = try JSONDecoder().decode(Preferences.self, from: JSONEncoder().encode(restored))
            expect(
                updated.mode == .left && updated.weather == .storm && updated.season == .summer && !updated.music
                    && !updated.toolbar, "v2 options round trip")
        } catch { expect(false, "preference migration failed") }
    }
    private func pauseTour() {
        model.toggleVisibility()
        let time = model.world.elapsed
        later(1.4) {
            self.expect(!self.model.visible && abs(self.model.world.elapsed - time) < 0.15, "tour clock pauses when hidden")
            self.model.toggleVisibility()
            self.expect(self.model.demo && !self.model.sensors.watching, "showing resumes the active tour")
            self.later(5) { self.waitForTour() }
        }
    }
    private func waitForTour() {
        let wall = ProcessInfo.processInfo.systemUptime - start
        if model.firstTour && wall < 85 {
            later(0.4) { self.waitForTour() }
            return
        }
        let total = model.world.elapsed - model.world.demoBegan
        log(String(format: "Introduction %.2fs, %d SpriteKit frames", total, model.desktop.scene.frameCount - startFrame))
        expect(
            model.mode == .right && model.islandSize == .mini && model.world.activeSeconds < 1.2,
            "tour docks right without earning live time")
        expect(!model.firstTour && !model.demo && model.sensors.watching, "introduction returns to live mode")
        expect(abs(total - Town.tourDuration) < 1.2, "ends at the 54-second boundary")
        expect(model.world.totals[.copy] == 2 && model.world.jobs == 0, "no duplicate task at the end of the tour")
        expect(EventKind.allCases.allSatisfy { (model.world.totals[$0] ?? 0) > 0 }, "all six scenarios ran")
        finish()
    }
    private func profile(_ step: Int = 0) {
        let name = ["Live", "Traffic", "Low power", "Hidden"][step]
        let period: [Double] = [10, 8, 7, 5]
        let start = ProcessInfo.processInfo.systemUptime
        let c = cpu(), frames = model.desktop.scene.frameCount
        later(period[step]) {
            let span = ProcessInfo.processInfo.systemUptime - start
            let rate = Double(self.model.desktop.scene.frameCount - frames) / span
            let fraction = 100 * (self.cpu() - c) / span
            let desired = self.model.desktop.view.preferredFramesPerSecond
            self.log(
                String(
                    format: "%@ %.2f fps (target %d), %.2f%% of one CPU core, %d textures",
                    name, rate, desired, fraction, self.model.desktop.scene.textureCount))
            if step < 3 {
                self.expect(rate > 1, "\(name) rendering")
            }
            switch step {
            case 0:
                self.model.send(.cpu)
                self.model.send(.download)
            case 1: self.model.binding(\.eco).wrappedValue = true
            case 2: self.model.toggleVisibility()
            default:
                self.expect(frames == self.model.desktop.scene.frameCount, "hidden rendering suspended")
                self.finish()
                return
            }
            self.later(0.8) { self.profile(step + 1) }
        }
    }
    private func firstFrame() {
        let layer = model.desktop!
        let view = layer.view
        let wall = ProcessInfo.processInfo.systemUptime - start
        if layer.scene.frameCount < startFrame + 10 && wall < 9 {
            later(0.12) { self.firstFrame() }
            return
        }
        log(String(format: "First 10 frames within %.2f s", wall))
        expect(layer.window.isVisible && view.scene === layer.scene, "SpriteKit scene attached to a visible panel")
        expect(
            layer.window.ignoresMouseEvents && !layer.window.isOpaque && view.allowsTransparency,
            "transparent window and click-through")
        expect(model.shortcutLabel != "未注册", "global hotkey registered as " + model.shortcutLabel)
        expect(
            layer.scene.frameCount > startFrame + 2 && model.world.elapsed > 0, "render loop \(layer.scene.frameCount) frames")
        expect(layer.scene.containsPixel(Point(288, 175)) && !layer.scene.containsPixel(.zero), "per-pixel hit testing")
        expect(model.world.residents.allSatisfy { layer.scene.inspectResident($0.position) != nil }, "residents tappable")
        if let image = view.texture(from: layer.scene, crop: CGRect(origin: .zero, size: layer.scene.size))?.cgImage() {
            do {
                try image.writePNG(folder.appendingPathComponent("spritekit.png"))
                expect(image.width >= Map.width, "SpriteKit texture \(image.width) × \(image.height)")
                let rep = NSBitmapImageRep(cgImage: image)
                expect(
                    rep.colorAt(x: 0, y: 0)?.alphaComponent == 0
                        && rep.colorAt(x: image.width / 2, y: image.height / 2)?.alphaComponent == 1,
                    "actual render has transparent background and opaque center")
            } catch { expect(false, "texture write \(error)") }
        } else {
            expect(false, "SpriteKit texture unavailable")
        }
        expect(model.demo && !model.sensors.watching, "demo starts with system feeds stopped")
        model.status.button?.performClick(nil)
        expect(model.panel.isVisible, "menu bar button opens controls")
        later(0.55) {
            self.expect(self.model.demo, "opening controls preserves the active tour")
            self.screenshot(0)
        }
    }
    private func screenshot(_ i: Int) {
        let stages: [(Page, String)] = [
            (.city, "console"), (.residents, "residents"), (.settings, "settings"),
            (.world, "world"), (.growth, "growth"), (.home, "home"),
            (.sources, "sources"), (.journal, "journal"), (.landmark, "landmark"),
        ]
        guard stages.indices.contains(i) else {
            clickChecks()
            return
        }
        let entry = stages[i]
        model.navigate(entry.0)
        later(0.32) {
            if let v = self.model.panel.contentView, let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) {
                v.cacheDisplay(in: v.bounds, to: rep)
                do {
                    guard let data = rep.representation(using: .png, properties: [:]) else {
                        throw CocoaError(.fileWriteUnknown)
                    }
                    try data.write(to: self.folder.appendingPathComponent(entry.1 + ".png"))
                    self.expect(data.count > 8000, "rendered \(entry.1) view")
                } catch { self.expect(false, "control view snapshot \(error)") }
            } else {
                self.expect(false, "control view \(entry.1) missing")
            }
            self.screenshot(i + 1)
        }
    }
    /// Send clicks to this application's event queue only. The tests never
    /// move the pointer, install an event tap, or click another process.
    private func click(_ panel: NSPanel, _ x: CGFloat, _ y: CGFloat, after: @escaping @MainActor () -> Void) {
        let location = NSPoint(x: x, y: panel.frame.height - y)
        let time = ProcessInfo.processInfo.systemUptime
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            if let event = NSEvent.mouseEvent(
                with: type, location: location, modifierFlags: [], timestamp: time,
                windowNumber: panel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)
            {
                NSApp.postEvent(event, atStart: false)
            }
        }
        later(0.24, after)
    }
    private func clickChecks() {
        click(model.panel, 144, 496) {
            self.expect(self.model.page == .residents, "click residents tab")
            self.click(self.model.panel, 284, 396) {
                self.expect(
                    self.model.selected == 10 && self.model.desktop.scene.selected == 10, "choose resident in directory")
                self.click(self.model.panel, 98, 440) {
                    let resident = self.model.world.residents[10]
                    self.expect(resident.responseIcon != nil, "greet the selected resident")
                    self.click(self.model.panel, 280, 440) {
                        self.expect(resident.coffeeWait > 25, "share a coffee with the resident")
                        self.checkHouse()
                    }
                }
            }
        }
    }
    private func clickDashboard() {
        click(model.panel, 54, 498) {
            self.expect(self.model.page == .city, "click city tab")
            let count = self.model.world.totals[.cpu] ?? 0
            self.click(self.model.panel, 192, 289) {
                self.expect(self.model.world.totals[.cpu] == count + 1, "dispatch traffic from dashboard")
                self.click(self.model.panel, 66, 147) {
                    self.expect(!self.model.demo && self.model.sensors.watching, "switch to live mode from dashboard")
                    self.clickIsland()
                }
            }
        }
    }
    private func clickIsland() {
        model.hidePanel()
        model.binding(\.clickThrough).wrappedValue = false
        let panel = model.desktop.window
        let ratio = panel.frame.width / CGFloat(Map.width)
        let person = model.world.residents[7]
        let p = person.position.offset(0, -10)
        click(panel, CGFloat(p.x) * ratio, CGFloat(p.y) * ratio) {
            self.expect(
                self.model.panel.isVisible && self.model.page == .residents && self.model.selected == 7,
                "tap a resident on the island")
            self.model.hidePanel()
            let q = Landmark.terminal.base.offset(0, -77)
            self.click(panel, CGFloat(q.x) * ratio, CGFloat(q.y) * ratio) {
                self.expect(
                    self.model.panel.isVisible && self.model.page == .landmark && self.model.place == .terminal,
                    "tap the terminal on the island")
                self.checkWindows()
            }
        }
    }
    private func checks() {
        model.hidePanel()
        model.binding(\.clickThrough).wrappedValue = false
        expect(!model.desktop.window.ignoresMouseEvents, "interactive mode")
        model.binding(\.pinned).wrappedValue = false
        expect(model.desktop.window.level.rawValue < NSWindow.Level.normal.rawValue, "desktop depth")
        if let screen = model.desktop.window.screen {
            let bounds = screen.visibleFrame.insetBy(dx: 6, dy: 6)
            let sizes = IslandSize.allCases.map { $0.fitting(bounds.size) }
            expect(
                Set(sizes.map(\.width)).count == sizes.count
                    && sizes.allSatisfy {
                        $0.width <= bounds.width && $0.height <= bounds.height && $0.width * 2 == $0.height * 3
                    }, "five distinct island sizes fit the screen")
        }
        model.binding(\.size).wrappedValue = .small
        expect(model.desktop.window.frame.width <= CGFloat(Map.width), "island resize")
        model.binding(\.pinned).wrappedValue = true
        model.binding(\.sky).wrappedValue = .night
        model.setDemo(false)
        expect(model.sensors.watching, "live mode starts feeds")
        model.binding(\.music).wrappedValue = false
        expect(!model.world.conditions.playing && model.sensors.watching, "music can be disabled independently of other feeds")
        model.binding(\.music).wrappedValue = true
        expect(model.tools.enabled, "toolbar enabled in live mode")
        model.world.setSystem(busy: true, idle: false)
        model.desktop.scene.updateFrameRate()
        expect(model.desktop.view.preferredFramesPerSecond == 12, "lower frame target in response to real CPU pressure")
        model.world.setSystem(busy: false, idle: false)
        model.desktop.scene.updateFrameRate()
        self.injectWorkspaceEvent()
        model.send(.cpu)
        later(1.2) {
            self.expect(self.model.world.conditions.online != nil, "live network monitor delivered initial route")
            self.expect(self.model.world.conditions.supply != .unknown, "live IOKit power state")
            self.expect(self.model.world.congestion > 0.4, "manual CPU traffic")
            self.expect(Sunlight(hour: self.model.world.hour).night == 1, "night override")
            if self.model.world.studioOrigin == .system {
                self.expect(self.model.desktop.scene.hasBadge, "installed app icon on completed building")
            }
            self.expect(ShortcutRegistration.sendTestEvent(), "Carbon received hide command")
            self.hiddenFrame = self.model.desktop.scene.frameCount
            let progress = self.model.world.activeSeconds
            self.later(0.55) {
                self.expect(
                    !self.model.desktop.window.isVisible && self.model.desktop.view.isPaused && !self.model.sensors.watching,
                    "hidden state and feeds")
                self.expect(
                    !self.model.tools.enabled && !self.model.tools.window.isVisible
                        && self.model.world.activeSeconds - progress < 0.1, "hidden toolbar, sensors and city time paused")
                self.expect(self.model.desktop.scene.frameCount - self.hiddenFrame < 2, "hidden frame clock stopped")
                self.expect(ShortcutRegistration.sendTestEvent(), "Carbon received show command")
                self.later(0.55) {
                    self.expect(
                        self.model.desktop.scene.frameCount > self.hiddenFrame + 1 && self.model.sensors.watching,
                        "resumed frames and feeds")
                    self.checkFolders()
                }
            }
        }
    }
    /// Test the full path from the live FSEvents stream through SystemBridge
    /// to the renderer, in a fresh directory under the requested output path.
    private func checkFolders() {
        let fm = FileManager.default
        let root = folder.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let work = root.appendingPathComponent("Work", isDirectory: true)
        let downloads = root.appendingPathComponent("Downloads", isDirectory: true)
        let input = root.appendingPathComponent("fixture.txt")
        let target = work.appendingPathComponent("copy.txt")
        let partial = downloads.appendingPathComponent("data.crdownload")
        let final = downloads.appendingPathComponent("data.txt")
        let original = model.world.totals
        let observed = [WatchedFolder(work, purpose: .files), WatchedFolder(downloads, purpose: .downloads)]
        func closeTest() {
            for item in observed { model.removeFolder(item.id) }
            try? fm.removeItem(at: root)
            expect(model.preferences.folders.isEmpty, "test folders detached")
            checkQuit()
        }
        do {
            try fm.createDirectory(at: work, withIntermediateDirectories: true)
            try fm.createDirectory(at: downloads, withIntermediateDirectories: true)
            try Data("DesktopWorld".utf8).write(to: input)
            model.binding(\.finder).wrappedValue = false
            model.binding(\.clickThrough).wrappedValue = true
            for item in observed { model.addFolder(item) }
            expect(model.sensors.fileStreamHealthy, "live folder stream available")
            try fm.copyItem(at: input, to: target)
            try Data("Example".utf8).write(to: partial)
            try fm.moveItem(at: partial, to: final)
            func received(_ kind: EventKind) -> Bool {
                model.world.totals[kind, default: 0] == original[kind, default: 0] + 1
            }
            waitForSignal({ received(.copy) && received(.download) }) {
                self.expect(
                    received(.copy) && self.model.world.residents.contains { $0.job == .copy }, "real copy dispatches a mover")
                self.expect(received(.download) && self.model.world.truck != nil, "finished download dispatches a truck")
                do { try fm.removeItem(at: target) } catch {
                    self.expect(false, "delete fixture \(error)")
                    closeTest()
                    return
                }
                self.waitForSignal({ received(.trash) }) {
                    self.expect(
                        received(.trash) && self.model.world.residents.contains { $0.job == .trash },
                        "real deletion dispatches recycling")
                    closeTest()
                }
            }
        } catch {
            expect(false, "create private test files \(error)")
            closeTest()
        }
    }
    private func waitForSignal(
        _ condition: @escaping @MainActor () -> Bool, attempts: Int = 40, then: @escaping @MainActor () -> Void
    ) {
        if condition() || attempts == 0 {
            then()
            return
        }
        later(0.15) { self.waitForSignal(condition, attempts: attempts - 1, then: then) }
    }
    private func injectWorkspaceEvent() {
        guard let finder = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.finder").first else {
            log("No Finder process in this session, using a simulation")
            model.send(.launch)
            return
        }
        let before = model.world.totals[.launch] ?? 0
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didActivateApplicationNotification] {
            center.post(name: name, object: NSWorkspace.shared, userInfo: [NSWorkspace.applicationUserInfoKey: finder])
        }
        expect(model.world.totals[.launch] == before + 1, "workspace callbacks and launch/activation deduplication")
        model.world.advance(15)
    }
    /// The last check must reach the normal AppKit termination path. A missing
    /// button, or a button that merely hides the panel, will hit the timeout.
    private func checkQuit() {
        let keyboard = model.args.contains("--check-quit-key")
        let strip = model.args.contains("--check-toolbar-quit")
        let name =
            strip
            ? "toolbar Quit button terminates app"
            : keyboard ? "Command-Q quits from the residents page" : "header Quit button terminates the app from the dashboard"
        if strip {
            model.hidePanel()
            model.binding(\.clickThrough).wrappedValue = true
            showTools()
        } else {
            model.showPanel(keyboard ? .residents : .city)
        }
        later(0.4) { [self] in
            self.quitObserver = NotificationCenter.default.addObserver(
                forName: NSApplication.willTerminateNotification, object: NSApp, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.expect(true, name)
                    self.log("Completed with \(self.failures) failures")
                }
            }
            let panel = self.model.panel!
            if keyboard,
                let event = NSEvent.keyEvent(
                    with: .keyDown, location: .zero, modifierFlags: .command, timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: panel.windowNumber, context: nil, characters: "q", charactersIgnoringModifiers: "q",
                    isARepeat: false, keyCode: 12)
            {
                _ = panel.performKeyEquivalent(with: event)
            } else if strip {
                self.showTools()
                self.click(self.model.tools.window, 276, 20) {}
            } else if !keyboard {
                self.click(panel, 331, 32) {}
            }
            self.later(2) {
                if let observer = self.quitObserver { NotificationCenter.default.removeObserver(observer) }
                self.expect(false, name)
                self.finish()
            }
        }
    }
    private func finish() {
        log("Completed with \(failures) failures")
        NSApp.terminate(nil)
    }
}

extension AppCheck {
    private func capture(_ window: NSWindow, _ label: String) {
        guard let v = window.contentView, let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) else {
            expect(false, "capture " + label)
            return
        }
        v.cacheDisplay(in: v.bounds, to: rep)
        do {
            guard let data = rep.representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
            try data.write(to: folder.appendingPathComponent(label + ".png"))
            expect(data.count > 1500, "rendered " + label)
        } catch { expect(false, "snapshot " + label) }
    }
    private func checkHouse() {
        click(model.panel, 310, 272) {
            let r = self.model.world.residents[10]
            self.expect(
                self.model.page == .home && r.history.coffees == 1 && r.history.greetings == 1,
                "open the selected home with a souvenir and diary")
            self.capture(self.model.panel, "souvenir")
            self.click(self.model.panel, 176, 323) {
                self.expect(r.history.decor == 3, "customize room by swatch")
                self.verifySave()
                self.checkWorld()
            }
        }
    }
    private func verifySave() {
        do {
            guard let directory = model.archiveFolder, let save = try CityStore(directory: directory).read() else {
                expect(false, "missing isolated save")
                return
            }
            let loaded = Town()
            loaded.restore(save)
            let h = loaded.residents[10].history
            expect(
                h.coffees == 1 && h.greetings == 1 && h.decor == 3 && h.notes.contains(where: { $0.item == .coffee }),
                "reload persisted room and diary")
            expect(loaded.activeSeconds == 0, "demo time is excluded from growth")
        } catch { expect(false, "reload test profile \(error)") }
    }
    private func checkWorld() {
        click(model.panel, 241, 496) {
            self.expect(self.model.page == .world, "open World tab")
            self.click(self.model.panel, 337, 277) {
                self.expect(
                    self.model.world.weatherChoice == .snow && self.model.world.weather == .snow, "snow override through UI")
                self.click(self.model.panel, 272, 248) {
                    self.expect(self.model.world.seasonChoice == .autumn, "autumn override through UI")
                    self.checkSignals(0)
                }
            }
        }
    }
    private func checkSignals(_ index: Int) {
        if index == 4 {
            capture(model.panel, "signals")
            for signal in CitySignal.allCases where model.world.previewing(signal) { model.preview(signal) }
            model.binding(\.weather).wrappedValue = .automatic
            model.binding(\.season).wrappedValue = .automatic
            click(model.panel, 178, 163) {
                self.expect(self.model.page == .growth, "open city growth timeline")
                self.click(self.model.panel, 335, 429) {
                    self.expect(
                        self.model.world.previewDistrict == .airship && self.model.world.shownDistrict == .airship
                            && self.model.world.activeSeconds == 0, "preview final district without unlocking it")
                    self.click(self.model.panel, 335, 429) {
                        self.expect(self.model.world.previewDistrict == nil, "end district preview")
                        self.clickDashboard()
                    }
                }
            }
            return
        }
        let signal = CitySignal.allCases[index]
        click(model.panel, index % 2 == 0 ? 90 : 273, index < 2 ? 355 : 417) {
            self.expect(
                self.model.world.previewing(signal) && self.model.world.activeSignals.contains(signal),
                "simulate " + signal.title)
            self.checkSignals(index + 1)
        }
    }
    private func checkWindows() {
        model.hidePanel()
        let panel = model.desktop.window
        expect(
            Profile.all.allSatisfy { model.desktop.scene.inspectWindow(Residence($0.id).window) == $0.id },
            "twelve unique clickable doors")
        let p = Residence(5).window, ratio = panel.frame.width / CGFloat(Map.width)
        click(panel, CGFloat(p.x) * ratio, CGFloat(p.y) * ratio) {
            self.expect(
                self.model.page == .home && self.model.selected == 5 && self.model.panel.isVisible,
                "open an apartment from the island")
            self.model.hidePanel()
            self.checkToolbar()
        }
    }
    private func showTools() {
        let frame = model.desktop.window.frame
        let point = NSPoint(x: frame.midX, y: frame.midY)
        let now = ProcessInfo.processInfo.systemUptime
        model.tools.update(at: point, now: now)
        model.tools.update(at: point, now: now + 0.36)
    }
    private func checkToolbar() {
        guard let bar = model.tools, let screen = model.desktop.window.screen else {
            expect(false, "hover panel missing")
            checks()
            return
        }
        model.binding(\.clickThrough).wrappedValue = true
        let original = model.desktop.window.frame
        let safe = screen.visibleFrame.insetBy(dx: 6, dy: 6)
        model.setMode(.left)
        let left = model.desktop.window.frame
        expect(abs(left.minX - safe.minX) < 1 && abs(left.minY - safe.minY) < 1 && left.width <= 288, "dock at lower left")
        model.setMode(.expanded)
        expect(original == model.desktop.window.frame, "restore full size and position")
        model.setMode(.right)
        let right = model.desktop.window.frame
        expect(abs(right.maxX - safe.maxX) < 1 && abs(right.minY - safe.minY) < 1, "dock at lower right")
        let off = NSPoint(x: safe.minX - 100, y: safe.maxY + 100)
        let now = ProcessInfo.processInfo.systemUptime
        bar.update(at: off, now: now)
        bar.update(at: off, now: now + 0.8)
        let pointer = NSPoint(x: right.midX, y: right.midY)
        bar.update(at: pointer, now: now + 1)
        expect(!bar.window.isVisible, "pointer crossing alone does not show controls")
        bar.update(at: pointer, now: now + 1.4)
        expect(
            bar.window.isVisible && !bar.window.ignoresMouseEvents && !bar.window.canBecomeKey
                && model.desktop.window.ignoresMouseEvents, "interactive hover strip preserves click-through")
        expect(screen.visibleFrame.contains(bar.window.frame), "toolbar stays inside usable screen")
        later(0.18) {
            self.capture(bar.window, "toolbar")
            self.showTools()
            self.click(bar.window, 92, 22) {
                self.expect(
                    self.model.islandSize == .small && self.model.desktop.window.frame.width > right.width, "toolbar zoom in")
                self.showTools()
                self.click(bar.window, 59, 22) {
                    self.expect(self.model.islandSize == .mini, "toolbar zoom out")
                    self.showTools()
                    self.click(bar.window, 159, 22) {
                        self.expect(!self.model.desktop.window.ignoresMouseEvents, "toolbar toggles passthrough")
                        let old = self.model.desktop.window.frame
                        bar.startDrag(pointer)
                        bar.drag(NSPoint(x: pointer.x - 48, y: pointer.y + 37))
                        bar.endDrag()
                        let moved = self.model.desktop.window.frame
                        self.expect(
                            abs(old.minX - moved.minX - 48) < 1.5 && abs(moved.minY - old.minY - 37) < 1.5
                                && self.model.preferences.location == .custom, "toolbar drag persists custom location")
                        let departure = ProcessInfo.processInfo.systemUptime
                        bar.update(at: off, now: departure)
                        bar.update(at: off, now: departure + 1)
                        self.expect(!bar.window.isVisible, "dismiss hover toolbar after departure")
                        self.model.binding(\.toolbar).wrappedValue = false
                        self.expect(!bar.enabled, "toolbar switch disables polling")
                        self.model.binding(\.toolbar).wrappedValue = true
                        self.checks()
                    }
                }
            }
        }
    }
}
