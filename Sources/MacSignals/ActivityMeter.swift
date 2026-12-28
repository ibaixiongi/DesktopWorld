import CoreGraphics
import Darwin
import Foundation

public struct LoadSample: Equatable, Sendable {
    public let cpu: Double
    public let secondsIdle: Double
    public let isBusy: Bool
    public let isIdle: Bool
    public static let initial = LoadSample(cpu: 0, secondsIdle: 0, isBusy: false, isIdle: false)
}

struct CPUCounters {
    let user, system, idle, nice: UInt32
    func fraction(since old: CPUCounters) -> Double? {
        // Mach counters are 32-bit ticks and can wrap on long-running machines.
        let busy = Double(user &- old.user) + Double(system &- old.system) + Double(nice &- old.nice)
        let total = busy + Double(idle &- old.idle)
        return total > 0 ? busy / total : nil
    }
}

struct LoadGate {
    var upper = 0.78
    var lower = 0.59
    var busy = false
    private var consecutive = 0
    mutating func sample(_ value: Double) -> Bool {
        if busy ? value <= lower : value >= upper {
            consecutive += 1
            if consecutive >= 2 {
                busy.toggle()
                consecutive = 0
            }
        } else {
            consecutive = 0
        }
        return busy
    }
}

public final class ActivityMeter {
    private let hostPort: mach_port_t
    private var previous: CPUCounters?
    private var gate = LoadGate()
    private var lastCPU = 0.0
    public init() {
        hostPort = mach_host_self()
        previous = readTicks()
    }
    deinit { mach_port_deallocate(mach_task_self_, hostPort) }
    private func readTicks() -> CPUCounters? {
        var info = host_cpu_load_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.stride / MemoryLayout<integer_t>.stride)
        let capacity = Int(count)
        let status = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: capacity) {
                host_statistics(hostPort, HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        guard status == KERN_SUCCESS else { return nil }
        let (user, system, idle, nice) = info.cpu_ticks
        return CPUCounters(user: user, system: system, idle: idle, nice: nice)
    }
    public func sample() -> LoadSample {
        if let current = readTicks() {
            if let prev = previous, let value = current.fraction(since: prev) { lastCPU = value }
            previous = current
        }
        // Only the elapsed time is queried. No event tap, key code or location.
        let idle =
            [
                CGEventType.mouseMoved, .keyDown, .leftMouseDown, .rightMouseDown, .scrollWheel,
                .leftMouseDragged, .otherMouseDown, .flagsChanged,
            ].map {
                CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0)
            }.min() ?? 0
        return LoadSample(cpu: lastCPU, secondsIdle: idle, isBusy: gate.sample(lastCPU), isIdle: idle >= 60)
    }
}
