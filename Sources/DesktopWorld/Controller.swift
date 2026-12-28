import AppKit
import MacSignals
import SwiftUI
import WorldArt
import WorldCore

enum Page: Hashable { case city, residents, world, settings, sources, journal, landmark, home, growth }

@MainActor
final class Controller: NSObject, NSApplicationDelegate, NSWindowDelegate, ObservableObject {
    let args = CommandLine.arguments
    var checking: Bool { args.contains("--smoke-test") || args.contains("--profile") }
    let world = Town()
    let sensors = SystemBridge()
    private(set) var desktop: DesktopLayer!
    private(set) var status: NSStatusItem!
    private(set) var panel: NSPanel!
    private var hint: NSPanel?
    private var shortcut: ShortcutRegistration!
    private var menuTimer: Timer?
    private var wallClock: Timer?
    private var sleeping = false
    private var choosingFolder = false
    private var panelDismissed = -1.0
    private var test: AppCheck?
    private(set) var tools: HoverBar!
    private var saveStore: CityStore?
    private(set) var archiveFolder: URL?
    @Published private(set) var saveWarning: String?
    private var lastSnapshot = 0.0
    private var adjustedTour = false
    var mode: DeskMode { firstTour && !adjustedTour ? .expanded : preferences.mode }
    var islandSize: IslandSize { mode.corner ? .mini : preferences.size }
    var islandLocation: IslandLocation { mode.corner ? (mode == .left ? .left : .right) : preferences.location }
    private var layoutPreferences: Preferences {
        var values = preferences
        values.location = islandLocation
        values.size = islandSize
        return values
    }
    @Published private(set) var preferences = Preferences()
    @Published private(set) var visible = true
    @Published private(set) var load = LoadSample.initial
    @Published private(set) var shortcutMessage: String?
    @Published private(set) var sourceMessage: String?
    @Published private(set) var firstTour = false
    @Published var page = Page.city
    @Published var selected = 0
    @Published var place = Landmark.terminal

    var shortcutLabel: String { shortcut?.current?.display ?? "未注册" }
    var demo: Bool { world.demo }
    var displayedSky: SkyChoice {
        switch Sunlight(hour: world.hour).level {
        case 0...3: return .day
        case 4...12: return .sunset
        default: return .night
        }
    }
    var cityTime: String {
        let minutes = Int(world.hour * 60)
        return String(format: "%02d:%02d", minutes / 60, minutes % 60)
    }
    var activityLabel: String {
        if !visible { return "城市已隐藏" }
        if world.crowded { return "路口拥堵" }
        if world.isResting { return "休息时间" }
        if demo { return "巡游演示" }
        return "CPU \(Int((load.cpu*100).rounded()))%"
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if !checking {
            let id = Bundle.main.bundleIdentifier
            if let id,
                let current = NSRunningApplication.runningApplications(withBundleIdentifier: id)
                    .first(where: { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier })
            {
                current.activate(options: [])
                DistributedNotificationCenter.default().postNotificationName(
                    .init("com.pocketcity.show"), object: id, userInfo: nil, deliverImmediately: true)
                NSApp.terminate(nil)
                return
            }
            preferences = Preferences.restore()
            saveStore = .local
        } else if let i = args.firstIndex(of: "--smoke-test"), args.indices.contains(i + 1) {
            let folder = URL(fileURLWithPath: args[i + 1], isDirectory: true).appendingPathComponent(
                "save-" + UUID().uuidString, isDirectory: true)
            archiveFolder = folder
            saveStore = CityStore(directory: folder)
            if !args.contains("--check-first-tour") { preferences.mode = .expanded }
        }
        if let store = saveStore {
            do {
                if let save = try store.read() { world.restore(save) }
            } catch {
                saveStore = nil
                saveWarning = "存档无法读取，已保护原文件并暂停保存。"
            }
        }
        world.weatherChoice = preferences.weather
        world.seasonChoice = preferences.season
        updateWallClock()
        let initial = !preferences.hasSeenTour && !args.contains("--live") && (!checking || args.contains("--check-first-tour"))
        firstTour = initial && !args.contains("--demo")
        if initial { preferences.hasSeenTour = true }
        world.sky = args.contains("--night") ? .night : preferences.sky
        world.setDemo(
            !args.contains("--live")
                && (initial || preferences.demo || args.contains("--demo") || args.contains("--smoke-test")), once: firstTour)
        world.advance(0)
        desktop = DesktopLayer(town: world)
        desktop.scene.onTourComplete = { [weak self] in
            guard let self, self.firstTour, !self.demo else { return }
            self.setDemo(false)
        }
        desktop.onHome = { [weak self] id in self?.openHome(id) }
        desktop.onResident = { [weak self] id in self?.openResident(id) }
        desktop.onMenu = { [weak self] in self?.showPanel(.city) }
        desktop.onBuilding = { [weak self] landmark in
            self?.place = landmark
            self?.showPanel(.landmark)
        }
        desktop.onMove = { [weak self] x, y, screen in
            guard let self else { return }
            leaveCorner()
            preferences.location = .custom
            preferences.positionX = x
            preferences.positionY = y
            preferences.screen = screen
            apply()
        }
        sensors.onLoad = { [weak self] sample in
            guard let self else { return }
            load = sample
            world.setSystem(busy: sample.isBusy, idle: sample.isIdle)
        }
        sensors.onConditions = { [weak self] sample in
            guard let self else { return }
            world.setConditions(sample)
        }
        sensors.onEvent = { [weak self] event in self?.world.emit(event) }
        sensors.onApplicationIcon = { [weak self] title, icon in self?.desktop.scene.storeBadge(icon, for: title) }
        shortcut = ShortcutRegistration { [weak self] in self?.toggleVisibility() }
        if !shortcut.register(preferences.shortcut) {
            if let alt = Shortcut.allCases.first(where: { shortcut.register($0) }) {
                shortcutMessage = "原组合键被占用，已切换到 \(alt.display)"
                preferences.shortcut = alt
            } else {
                shortcutMessage = "未能注册快捷键，请使用菜单栏开关。"
            }
        }
        installMenu()
        tools = HoverBar(self)
        observeSystem()
        desktop.configure(layoutPreferences)
        desktop.show(true)
        syncTools()
        refreshSensors()
        persist()
        if checking {
            test = AppCheck(self)
            test?.begin()
        } else if args.contains("--show-panel") {
            showPanel(.city)
        } else if firstTour {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in self?.showHint() }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if desktop == nil { return true }
        if !visible { toggleVisibility() }
        showPanel(.city)
        return true
    }
    @objc private func reopen(_ note: Notification) {
        if !visible { toggleVisibility() }
        showPanel(.city)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationWillTerminate(_ notification: Notification) {
        saveCity()
        tools?.enabled = false
        menuTimer?.invalidate()
        wallClock?.invalidate()
        sensors.stop()
        desktop?.view.isPaused = true
        shortcut = nil
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        NotificationCenter.default.removeObserver(self)
        DistributedNotificationCenter.default().removeObserver(self)
        if let status { NSStatusBar.system.removeStatusItem(status) }
    }

    private func observeSystem() {
        let ns = NotificationCenter.default
        ns.addObserver(
            self, selector: #selector(layoutChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        ns.addObserver(self, selector: #selector(layoutChanged), name: .NSProcessInfoPowerStateDidChange, object: nil)
        ns.addObserver(self, selector: #selector(updateWallClock), name: .NSSystemClockDidChange, object: nil)
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [
            NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification,
            NSWorkspace.sessionDidResignActiveNotification,
        ] {
            workspace.addObserver(self, selector: #selector(sleep), name: name, object: nil)
        }
        for name in [
            NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification,
            NSWorkspace.sessionDidBecomeActiveNotification,
        ] {
            workspace.addObserver(self, selector: #selector(wake), name: name, object: nil)
        }
        workspace.addObserver(
            self, selector: #selector(layoutChanged), name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
            object: nil)
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(reopen(_:)),
            name: .init("com.pocketcity.show"), object: Bundle.main.bundleIdentifier)
        let timer = Timer(timeInterval: 30, target: self, selector: #selector(updateWallClock), userInfo: nil, repeats: true)
        timer.tolerance = 3
        RunLoop.main.add(timer, forMode: .common)
        wallClock = timer
    }
    @objc private func sleep() {
        sleeping = true
        saveCity()
        syncTools()
        desktop.suspend(true)
        refreshSensors()
    }
    @objc private func wake() {
        sleeping = false
        updateWallClock()
        desktop.suspend(!visible)
        syncTools()
        desktop.configure(layoutPreferences)
        refreshSensors()
    }
    @objc private func layoutChanged() {
        desktop.configure(layoutPreferences)
        tools?.place()
    }
    @objc private func updateWallClock() {
        world.setCalendar(Date())
        world.advance(0)
        if world.elapsed - lastSnapshot >= 55 { saveCity() }
    }

    func toggleVisibility() {
        visible.toggle()
        desktop.show(visible)
        if !visible {
            hideHint()
            saveCity()
        } else {
            updateWallClock()
        }
        syncTools()
        refreshSensors()
        updateToolTip()
    }
    func setDemo(_ enabled: Bool) {
        firstTour = false
        preferences.demo = enabled
        world.setDemo(enabled)
        desktop.configure(layoutPreferences)
        syncTools()
        if !visible && enabled { toggleVisibility() } else { refreshSensors() }
        persist()
        updateToolTip()
        objectWillChange.send()
    }
    func send(_ kind: EventKind) {
        if !visible { toggleVisibility() }
        world.emit(WorldEvent(kind, from: .manual))
        objectWillChange.send()
    }
    func resetLocation() {
        leaveCorner()
        preferences.location = .middle
        preferences.screen = ""
        apply()
    }
    func setScreen(_ screen: String) {
        preferences.screen = screen
        apply()
    }
    func binding<T>(_ key: WritableKeyPath<Preferences, T>) -> Binding<T> {
        Binding(
            get: { self.preferences[keyPath: key] },
            set: { [weak self] value in
                guard let self else { return }
                if key == \Preferences.location || key == \Preferences.size { leaveCorner() }
                preferences[keyPath: key] = value
                apply()
            })
    }
    func setShortcut(_ choice: Shortcut) {
        guard shortcut.register(choice) else {
            shortcutMessage = "\(choice.display) 已被占用，请选另一个。"
            return
        }
        preferences.shortcut = choice
        shortcutMessage = nil
        updateToolTip()
        persist()
    }
    func selectResident(_ id: Int) {
        selected = id
        desktop.scene.selected = id
    }
    func openResident(_ id: Int) {
        selectResident(id)
        showPanel(.residents)
    }
    func visit(_ action: VisitorAction) {
        if !visible { toggleVisibility() }
        world.visit(selected, action: action)
        saveCity()
        objectWillChange.send()
    }
    func navigate(_ to: Page) {
        page = to
        desktop.scene.selected = (to == .residents || to == .home) ? selected : nil
    }
    private func persist() {
        if !checking { preferences.save() }
    }
    private func apply() {
        let refresh = lastFinder != preferences.finder || lastMusic != preferences.music
        world.weatherChoice = preferences.weather
        world.seasonChoice = preferences.season
        world.sky = preferences.sky
        world.advance(0)
        desktop.configure(layoutPreferences)
        syncTools()
        if refresh { refreshSensors() }
        persist()
    }
    private var lastMusic = true
    private var lastFinder = true
    private func refreshSensors() {
        lastFinder = preferences.finder
        lastMusic = preferences.music
        if visible && !sleeping && !world.demo {
            sensors.start(folders: preferences.folders, finder: preferences.finder, music: preferences.music)
            sourceMessage = sensors.fileStreamHealthy ? nil : "系统未能启动监听，请检查文件夹权限。"
        } else {
            sensors.stop()
            world.pauseSensors()
            world.setSystem(busy: false, idle: false)
        }
    }
    func chooseFolder(_ purpose: WatchedFolder.Purpose) {
        guard !choosingFolder else { return }
        let dialog = NSOpenPanel()
        dialog.title = purpose == .downloads ? "选择下载目录" : "选择工作目录"
        dialog.message = purpose == .downloads ? "新文件会触发货车送货。只观察这里和子文件夹中的变化。" : "新增文件会触发搬箱，移出或删除会触发回收。只观察这里和子文件夹。"
        if purpose == .downloads {
            dialog.directoryURL = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        }
        dialog.prompt = "观察所选目录"
        dialog.canChooseDirectories = true
        dialog.canChooseFiles = false
        dialog.allowsMultipleSelection = false
        dialog.canCreateDirectories = false
        choosingFolder = true
        dialog.beginSheetModal(for: panel) { [weak self] response in
            guard let self else { return }
            self.choosingFolder = false
            if response == .OK, let url = dialog.url {
                self.addFolder(WatchedFolder(url, purpose: purpose))
            }
            self.panel.makeKeyAndOrderFront(nil)
        }
    }
    func addFolder(_ folder: WatchedFolder) {
        preferences.folders.removeAll { $0.path == folder.path }
        preferences.folders.append(folder)
        refreshSensors()
        persist()
    }
    func removeFolder(_ id: String) {
        preferences.folders.removeAll { $0.id == id }
        refreshSensors()
        persist()
    }
    private func syncTools() {
        tools?.enabled = preferences.toolbar && visible && !sleeping && !panel.isVisible
        tools?.place()
    }
    func saveCity() {
        guard let saveStore else { return }
        do {
            try saveStore.write(world.archive())
            lastSnapshot = world.elapsed
            if saveWarning != nil { saveWarning = nil }
        } catch {
            saveWarning = "存档写入失败，请检查磁盘空间或权限。"
        }
    }
    private func leaveCorner() {
        if mode.corner {
            preferences.size = islandSize
            preferences.location = islandLocation
        }
        adjustedTour = true
        preferences.mode = .expanded
    }
    func setMode(_ new: DeskMode) {
        adjustedTour = true
        preferences.mode = new
        apply()
    }
    func zoom(_ direction: Int) {
        let sizes = IslandSize.allCases
        let index = sizes.firstIndex(of: islandSize) ?? 0
        guard sizes.indices.contains(index + direction) else { return }
        leaveCorner()
        preferences.size = sizes[index + direction]
        apply()
    }
    func openHome(_ id: Int) {
        selectResident(id)
        showPanel(.home)
    }
    func sendHome() {
        if !visible { toggleVisibility() }
        world.sendHome(selected)
        objectWillChange.send()
    }
    func redecorate(_ color: Int) {
        world.redecorate(selected, color: color)
        saveCity()
        objectWillChange.send()
    }
    func preview(_ signal: CitySignal) {
        if !visible { toggleVisibility() }
        world.togglePreview(signal)
        objectWillChange.send()
    }
    func preview(_ stage: District) {
        if !visible { toggleVisibility() }
        world.preview(world.previewDistrict == stage ? nil : stage)
        objectWillChange.send()
    }
    func quit() { NSApp.terminate(nil) }
}

private final class ConsolePanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
    override func cancelOperation(_ sender: Any?) { orderOut(nil) }
}

extension Controller {
    private func installMenu() {
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = status.button {
            let icon = NSImage(cgImage: CityArt.statusIcon(), size: NSSize(width: 21, height: 18))
            icon.isTemplate = true
            button.image = icon
            button.setAccessibilityLabel("桌面背后的世界")
            button.target = self
            button.action = #selector(statusClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        updateToolTip()
        let bounds = NSRect(x: 0, y: 0, width: ConsoleView.width, height: ConsoleView.height)
        let container = ConsolePanel(
            contentRect: bounds, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        container.backgroundColor = .clear
        container.isOpaque = false
        container.hasShadow = true
        container.level = .popUpMenu
        container.isReleasedWhenClosed = false
        container.hidesOnDeactivate = false
        container.title = "桌面背后的世界 · 控制台"
        container.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary, .ignoresCycle]
        container.isMovableByWindowBackground = false
        container.delegate = self
        let host = NSHostingView(rootView: ConsoleView(model: self))
        host.frame = bounds
        container.contentView = host
        panel = container
    }
    private func updateToolTip() {
        status?.button?.toolTip = "桌面背后的世界 · 点开面板可退出，右键\(visible ? "隐藏" : "显示")城市 \(shortcutLabel)"
    }
    @objc private func statusClicked(_ sender: Any?) {
        if NSApp.currentEvent?.type == .rightMouseUp {
            toggleVisibility()
        } else if panel.isVisible {
            hidePanel()
        } else if ProcessInfo.processInfo.systemUptime - panelDismissed > 0.18 {
            showPanel(.city)
        }
    }
    func showPanel(_ to: Page) {
        hideHint()
        tools?.enabled = false
        navigate(to)
        positionUnderStatus(panel)
        panel.makeKeyAndOrderFront(nil)
        if menuTimer == nil {
            let timer = Timer(
                timeInterval: 0.42, target: self, selector: #selector(refreshConsole), userInfo: nil, repeats: true)
            timer.tolerance = 0.07
            RunLoop.main.add(timer, forMode: .common)
            menuTimer = timer
        }
    }
    private func positionUnderStatus(_ panel: NSPanel) {
        let button = status.button
        let statusWindow = button?.window
        let active = statusWindow?.screen ?? NSScreen.main ?? NSScreen.screens.first
        guard let screen = active else { return }
        let box = screen.visibleFrame.insetBy(dx: 8, dy: 6)
        let buttonX = statusWindow?.frame.midX ?? box.maxX
        let x = min(box.maxX - panel.frame.width, max(box.minX, buttonX - panel.frame.width / 2))
        let y = max(box.minY, box.maxY - panel.frame.height)
        panel.setFrameOrigin(NSPoint(x: x.rounded(), y: y.rounded()))
    }
    @objc private func refreshConsole() {
        if !panel.isVisible {
            hidePanel()
            return
        }
        objectWillChange.send()
    }
    func hidePanel() {
        desktop.scene.selected = nil
        panel.orderOut(nil)
        syncTools()
        menuTimer?.invalidate()
        menuTimer = nil
    }
    func windowDidResignKey(_ notification: Notification) {
        if choosingFolder { return }
        DispatchQueue.main.async { [weak self] in
            guard let self, !self.choosingFolder, !self.panel.isKeyWindow, self.panel.isVisible else { return }
            self.panelDismissed = ProcessInfo.processInfo.systemUptime
            self.hidePanel()
        }
    }
    private func showHint() {
        guard !panel.isVisible, visible else { return }
        let box = NSRect(x: 0, y: 0, width: 278, height: 68)
        let toast = NSPanel(contentRect: box, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        toast.isOpaque = false
        toast.backgroundColor = .clear
        toast.hasShadow = true
        toast.level = .statusBar
        toast.hidesOnDeactivate = false
        toast.isReleasedWhenClosed = false
        toast.ignoresMouseEvents = true
        toast.contentView = NSHostingView(rootView: WelcomeHint(shortcut: shortcutLabel))
        positionUnderStatus(toast)
        toast.orderFrontRegardless()
        hint = toast
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in self?.hideHint() }
    }
    private func hideHint() {
        hint?.orderOut(nil)
        hint = nil
    }
}
