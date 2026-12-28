import CoreServices
import Foundation
import WorldCore

public struct WatchedFolder: Codable, Equatable, Hashable, Identifiable, Sendable {
    public enum Purpose: String, Codable, Sendable { case files = "文件", downloads = "下载" }
    public let path: String
    public let purpose: Purpose
    public var id: String { path }
    public var displayName: String { URL(fileURLWithPath: path).lastPathComponent }
    public init(_ url: URL, purpose: Purpose) {
        self.path = url.standardizedFileURL.resolvingSymlinksInPath().path
        self.purpose = purpose
    }
}

/// Event paths live only until the batch is reconciled on the utility queue.
/// The simulation receives event types and counts, never paths or file contents.
struct Change {
    var path: String
    var fileID: UInt64
    var created: Bool
    var removed: Bool
    var renamed: Bool
    var cloned: Bool
    var exists: Bool
}
enum FileClassifier {
    private static let temporary = [
        ".crdownload", ".download", ".part", ".opdownload", ".partial", ".tmp", ".temp", ".aria2", ".fdownload",
    ]
    private static func visible(_ relative: String) -> Bool {
        let pieces = relative.lowercased().split(separator: "/")
        for part in pieces {
            if part.first == "." || part.first == "~" || part.last == "~" || temporary.contains(where: { part.hasSuffix($0) }) {
                return false
            }
        }
        return !pieces.dropLast().contains(where: { $0.hasSuffix(".app") || $0 == "node_modules" })
    }
    static func events(for batch: [Change], in roots: [WatchedFolder]) -> [WorldEvent] {
        let roots = roots.sorted { $0.path.count > $1.path.count }
        var appeared = Set<UInt64>(), vanished = Set<UInt64>()
        var usable = [(Change, WatchedFolder.Purpose)]()
        for c in batch {
            guard let folder = roots.first(where: { c.path.hasPrefix($0.path + "/") }),
                visible(String(c.path.dropFirst(folder.path.count)))
            else { continue }
            usable.append((c, folder.purpose))
            if c.fileID != 0 && c.renamed {
                if c.exists { appeared.insert(c.fileID) } else { vanished.insert(c.fileID) }
            }
        }
        // A rename within the watched tree emits two records with the same
        // file ID. The exceptional temporary -> final download is visible once.
        let moves = appeared.intersection(vanished)
        var counts = [EventKind: Int]()
        for (c, purpose) in usable {
            if moves.contains(c.fileID) { continue }
            if !c.exists && (c.removed || c.renamed) {
                // APFS can repeat Created and Cloned on the later Removed event.
                // The final path state decides, after pairing internal renames.
                counts[.trash, default: 0] += 1
            } else if c.exists && (c.created || c.renamed || c.cloned) {
                let kind: EventKind = purpose == .downloads && !c.cloned ? .download : .copy
                counts[kind, default: 0] += 1
            }
        }
        return EventKind.allCases.compactMap { kind in
            counts[kind].map { WorldEvent(kind, from: .system, count: min(999, $0)) }
        }
    }
}

private final class StreamSink {
    let roots: [WatchedFolder]
    let queue: DispatchQueue
    let publish: ([WorldEvent]) -> Void
    var pending: [String: Change] = [:]
    var scheduled = false
    init(_ roots: [WatchedFolder], queue: DispatchQueue, publish: @escaping ([WorldEvent]) -> Void) {
        self.roots = roots
        self.queue = queue
        self.publish = publish
    }
    func receive(_ rows: NSArray, _ flags: UnsafePointer<FSEventStreamEventFlags>, _ count: Int) {
        let create = UInt32(kFSEventStreamEventFlagItemCreated)
        let remove = UInt32(kFSEventStreamEventFlagItemRemoved)
        let rename = UInt32(kFSEventStreamEventFlagItemRenamed)
        let clone = UInt32(kFSEventStreamEventFlagItemCloned)
        for i in 0..<min(rows.count, count) {
            if pending.count >= 1500 { break }
            let f = flags[i]
            guard f & (create | remove | rename | clone) != 0,
                let row = rows[i] as? [String: Any], let path = row["path"] as? String
            else { continue }
            let old = pending[path]
            let inode = (row["fileID"] as? NSNumber)?.uint64Value ?? 0
            pending[path] = Change(
                path: path, fileID: inode, created: f & create != 0 || old?.created == true,
                removed: f & remove != 0 || old?.removed == true,
                renamed: f & rename != 0 || old?.renamed == true,
                cloned: f & clone != 0 || old?.cloned == true, exists: false)
        }
        guard !scheduled && !pending.isEmpty else { return }
        scheduled = true
        queue.asyncAfter(deadline: .now() + 0.42) { [weak self] in self?.flush() }
    }
    private func flush() {
        var changes = Array(pending.values)
        pending.removeAll(keepingCapacity: true)
        scheduled = false
        for i in changes.indices {
            changes[i].exists = FileManager.default.fileExists(atPath: changes[i].path)
        }
        let events = FileClassifier.events(for: changes, in: roots)
        if !events.isEmpty { publish(events) }
    }
}

/// One native stream, regardless of how many folders are selected. No scanning
/// or polling. The stream owns its callback sink through the CoreServices context.
public final class FolderObserver {
    private let worker = DispatchQueue(label: "city.folder-events", qos: .utility)
    private var stream: FSEventStreamRef?
    public init() {}
    public func stop() {
        guard let stream else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
        self.stream = nil
    }
    deinit { stop() }

    @discardableResult
    public func start(_ folders: [WatchedFolder], onEvents: @escaping ([WorldEvent]) -> Void) -> Bool {
        stop()
        guard !folders.isEmpty else { return true }
        let sink = StreamSink(folders, queue: worker, publish: onEvents)
        // Keep the initial reference through FSEventStreamCreate's C retain callback.
        defer { withExtendedLifetime(sink) {} }
        var context = FSEventStreamContext(
            version: 0, info: Unmanaged.passUnretained(sink).toOpaque(),
            retain: { info in
                _ = Unmanaged<StreamSink>.fromOpaque(info!).retain()
                return info
            },
            release: { info in Unmanaged<StreamSink>.fromOpaque(info!).release() },
            copyDescription: nil
        )
        let flags =
            kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagUseExtendedData
        guard
            let ref = FSEventStreamCreate(
                nil,
                { _, raw, n, rows, flags, _ in
                    guard let raw else { return }
                    let sink = Unmanaged<StreamSink>.fromOpaque(raw).takeUnretainedValue()
                    let array = Unmanaged<NSArray>.fromOpaque(rows).takeUnretainedValue()
                    sink.receive(array, flags, n)
                }, &context, folders.map(\.path) as CFArray, FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
                0.32, FSEventStreamCreateFlags(flags))
        else { return false }
        FSEventStreamSetDispatchQueue(ref, worker)
        guard FSEventStreamStart(ref) else {
            FSEventStreamInvalidate(ref)
            FSEventStreamRelease(ref)
            return false
        }
        stream = ref
        return true
    }
}
