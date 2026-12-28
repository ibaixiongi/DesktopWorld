import AppKit
import CoreAudio
import Foundation
import IOKit.ps
import Network
import WorldCore

enum PowerReader {
    static func read() -> (Supply, Int?) {
        guard let blob = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else { return (.unknown, nil) }
        let sources = IOPSCopyPowerSourcesList(blob)?.takeRetainedValue() as? [CFTypeRef] ?? []
        for item in sources {
            guard let value = IOPSGetPowerSourceDescription(blob, item)?.takeUnretainedValue() as? [String: Any],
                value[kIOPSTypeKey] as? String == kIOPSInternalBatteryType
            else { continue }
            let wall = value[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue
            let charging = value[kIOPSIsChargingKey] as? Bool ?? false
            let capacity = value[kIOPSCurrentCapacityKey] as? Int
            let maxCapacity = max(1, value[kIOPSMaxCapacityKey] as? Int ?? 100)
            return (
                charging ? .charging : (wall ? .external : .battery),
                capacity.map { min(100, max(0, Int((Double($0) * 100 / Double(maxCapacity)).rounded()))) }
            )
        }
        if let source = IOPSGetProvidingPowerSourceType(blob)?.takeUnretainedValue() {
            if (source as String) == kIOPSACPowerValue { return (.external, nil) }
        }
        return (.unknown, nil)
    }
}

/// Only an output-running flag is requested for known music players. There is
/// no audio tap, microphone access, track metadata request or Apple Event.
enum MusicReader {
    static let identifiers: Set<String> = [
        "com.apple.music", "com.apple.itunes", "com.spotify.client", "com.netease.163music",
        "com.tencent.qqmusicmac", "com.tencent.qqmusic", "com.tidal.desktop", "com.amazon.music",
        "com.apple.podcasts", "com.apple.classical", "com.roonlabs.roon", "com.foobar2000.foobar2000",
    ]
    static let notifications = [
        "com.apple.Music.playerInfo": "com.apple.music",
        "com.apple.iTunes.playerInfo": "com.apple.itunes",
        "com.spotify.client.PlaybackStateChanged": "com.spotify.client",
    ]
    static func playing(_ pid: pid_t) -> Bool? {
        guard #available(macOS 14.2, *) else { return nil }
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyTranslatePIDToProcessObject,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        let system = AudioObjectID(kAudioObjectSystemObject)
        guard AudioObjectHasProperty(system, &address) else { return nil }
        var query = pid
        var id = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout.size(ofValue: id))
        guard AudioObjectGetPropertyData(system, &address, UInt32(MemoryLayout<pid_t>.size), &query, &size, &id) == noErr,
            id != kAudioObjectUnknown
        else { return nil }
        address.mSelector = kAudioProcessPropertyIsRunningOutput
        var output: UInt32 = 0
        size = UInt32(MemoryLayout.size(ofValue: output))
        guard AudioObjectGetPropertyData(id, &address, 0, nil, &size, &output) == noErr else { return nil }
        return output != 0
    }
}

@MainActor
final class CitySensors: NSObject {
    private var path: NWPathMonitor?
    private var pressure: DispatchSourceMemoryPressure?
    private var current = MachineConditions()
    private var publish: ((MachineConditions) -> Void)?
    private var notified = [String: Bool]()
    private var nextPower = 0.0
    private var nextMusic = 0.0
    private var musicEnabled = true
    private var generation = UUID()

    func start(music: Bool, onChange: @escaping (MachineConditions) -> Void) {
        stop()
        publish = onChange
        musicEnabled = music
        let token = generation
        let monitor = NWPathMonitor()
        path = monitor
        monitor.pathUpdateHandler = { [weak self] update in
            let available = update.status == .satisfied
            DispatchQueue.main.async {
                guard let self, self.generation == token else { return }
                self.current.online = available
                self.send()
            }
        }
        monitor.start(queue: DispatchQueue(label: "city.connection-state", qos: .utility))
        let memory = DispatchSource.makeMemoryPressureSource(eventMask: [.normal, .warning, .critical], queue: .main)
        pressure = memory
        memory.setEventHandler { [weak self] in
            guard let self, self.generation == token, let flags = self.pressure?.data else { return }
            self.current.pressure = flags.contains(.critical) ? .critical : (flags.contains(.warning) ? .warning : .normal)
            self.send()
        }
        memory.resume()
        if music {
            for notification in MusicReader.notifications.keys {
                DistributedNotificationCenter.default().addObserver(
                    self, selector: #selector(playerChanged(_:)),
                    name: .init(notification), object: nil, suspensionBehavior: .deliverImmediately)
            }
        }
        poll()
    }
    func stop() {
        generation = UUID()
        path?.cancel()
        path = nil
        pressure?.cancel()
        pressure = nil
        DistributedNotificationCenter.default().removeObserver(self)
        notified.removeAll()
        publish = nil
        current = MachineConditions()
        nextMusic = 0
        nextPower = 0
    }
    private func send() { publish?(current) }

    @objc private func playerChanged(_ note: Notification) {
        guard musicEnabled, let id = MusicReader.notifications[note.name.rawValue],
            let state = note.userInfo?["Player State"] as? String
        else { return }
        notified[id] = state.lowercased() == "playing"
        nextMusic = 0
        poll()
    }
    func poll() {
        let time = ProcessInfo.processInfo.systemUptime
        var changed = false
        if time >= nextPower {
            (current.supply, current.battery) = PowerReader.read()
            nextPower = time + 4
            changed = true
        }
        if musicEnabled && time >= nextMusic {
            let players = NSWorkspace.shared.runningApplications.compactMap { app -> (String, pid_t)? in
                guard let id = app.bundleIdentifier?.lowercased(), MusicReader.identifiers.contains(id) else { return nil }
                return (id, app.processIdentifier)
            }
            notified = notified.filter { key, _ in players.contains { $0.0 == key } }
            current.playing = players.contains { id, pid in
                notified[id] ?? MusicReader.playing(pid) ?? false
            }
            nextMusic = time + 2.9
            changed = true
        }
        if changed { send() }
    }
}
