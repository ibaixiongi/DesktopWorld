import AppKit
import Foundation
import WorldCore

/// Coordinates the low-frequency system feeds. Runs only in live mode while
/// the island is visible and the user's session is active.
@MainActor
public final class SystemBridge: NSObject {
    public var onLoad: ((LoadSample) -> Void)?
    public var onEvent: ((WorldEvent) -> Void)?
    public var onConditions: ((MachineConditions) -> Void)?
    private let extra = CitySensors()
    public var onApplicationIcon: ((String, NSImage) -> Void)?
    public private(set) var watching = false
    public private(set) var fileStreamHealthy = true
    private var clock: Timer?
    private var meter: ActivityMeter?
    private var folderObserver = FolderObserver()
    private var pasteboardEnabled = false
    private var lastChange = 0
    private var lastFileCopy: TimeInterval = -.infinity
    private var launches = [pid_t: TimeInterval]()
    private var watchID = UUID()
    private let workspace = NSWorkspace.shared
    public override init() { super.init() }

    public func start(folders: [WatchedFolder], finder: Bool, music: Bool = true) {
        stop()
        watching = true
        meter = ActivityMeter()
        pasteboardEnabled = finder
        if finder { lastChange = NSPasteboard.general.changeCount }
        let center = workspace.notificationCenter
        center.addObserver(
            self, selector: #selector(opened(_:)), name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        center.addObserver(
            self, selector: #selector(opened(_:)), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        let token = watchID
        extra.start(music: music) { [weak self] snapshot in
            guard let self, self.watchID == token, self.watching else { return }
            self.onConditions?(snapshot)
        }
        fileStreamHealthy = folderObserver.start(folders) { [weak self] events in
            DispatchQueue.main.async {
                guard let self, self.watching, self.watchID == token else { return }
                for event in events {
                    if event.kind == .copy && ProcessInfo.processInfo.systemUptime - self.lastFileCopy < 4 { continue }
                    self.onEvent?(event)
                }
            }
        }
        let timer = Timer(timeInterval: 1.5, target: self, selector: #selector(poll), userInfo: nil, repeats: true)
        timer.tolerance = 0.24
        RunLoop.main.add(timer, forMode: .common)
        clock = timer
    }

    public func stop() {
        watching = false
        watchID = UUID()
        clock?.invalidate()
        clock = nil
        workspace.notificationCenter.removeObserver(self)
        folderObserver.stop()
        extra.stop()
        meter = nil
        launches.removeAll(keepingCapacity: true)
        lastFileCopy = -.infinity
    }

    @objc private func opened(_ note: Notification) {
        guard watching,
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
            app.activationPolicy == .regular, app.processIdentifier != ProcessInfo.processInfo.processIdentifier
        else { return }
        let now = ProcessInfo.processInfo.systemUptime
        launches = launches.filter { now - $0.value < 90 }
        if launches[app.processIdentifier] != nil { return }
        launches[app.processIdentifier] = now
        let title = app.localizedName ?? "新应用"
        if let icon = app.icon { onApplicationIcon?(String(title.prefix(48)), icon) }
        onEvent?(WorldEvent(.launch, from: .system, appName: title, badge: .recognize(title, app.bundleIdentifier ?? "")))
    }

    @objc private func poll() {
        guard watching else { return }
        if let meter { onLoad?(meter.sample()) }
        extra.poll()
        guard pasteboardEnabled else { return }
        let board = NSPasteboard.general
        let count = board.changeCount
        guard count != lastChange else { return }
        lastChange = count
        // Only check advertised data types, only while Finder is frontmost.
        // Never fetch the URL, pasteboard text or the contents of a file.
        if workspace.frontmostApplication?.bundleIdentifier == "com.apple.finder",
            board.types?.contains(.fileURL) == true
        {
            lastFileCopy = ProcessInfo.processInfo.systemUptime
            onEvent?(WorldEvent(.copy, from: .system))
        }
    }
}
