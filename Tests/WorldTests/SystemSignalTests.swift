import Foundation
import WorldCore
import XCTest

@testable import MacSignals

final class SystemSignalTests: XCTestCase {
    func testAPFSRepeatsCreationFlagsOnRemoval() {
        let root = WatchedFolder(URL(fileURLWithPath: "/private/tmp/town-events"), purpose: .files)
        var copy = Change(
            path: root.path + "/document.txt", fileID: 73, created: true, removed: false, renamed: false, cloned: true,
            exists: true)
        XCTAssertEqual(FileClassifier.events(for: [copy], in: [root]), [WorldEvent(.copy, from: .system)])
        copy.exists = false
        copy.removed = true
        XCTAssertEqual(FileClassifier.events(for: [copy], in: [root]), [WorldEvent(.trash, from: .system)])
        copy.removed = false
        copy.renamed = true
        XCTAssertEqual(FileClassifier.events(for: [copy], in: [root]), [WorldEvent(.trash, from: .system)])
        var renamed = copy
        renamed.path = root.path + "/new-name.txt"
        renamed.exists = true
        XCTAssertTrue(FileClassifier.events(for: [copy, renamed], in: [root]).isEmpty)
    }

    func testCPUHysteresisAndCounterWrap() {
        let a = CPUCounters(user: .max - 4, system: 4, idle: 4, nice: 12)
        let b = CPUCounters(user: 5, system: 9, idle: 9, nice: 12)
        XCTAssertEqual(b.fraction(since: a), 0.75)
        XCTAssertNil(b.fraction(since: b))
        var g = LoadGate()
        XCTAssertFalse(g.sample(0.92))
        XCTAssertFalse(g.sample(0.56))
        XCTAssertFalse(g.sample(0.82))
        XCTAssertTrue(g.sample(0.78))
        XCTAssertTrue(g.sample(0.75))
        XCTAssertTrue(g.sample(0.4))
        XCTAssertTrue(g.sample(0.82))
        XCTAssertTrue(g.sample(0.45))
        XCTAssertFalse(g.sample(0.59))
    }
    func testRealCPUSampler() {
        let meter = ActivityMeter()
        let sample = meter.sample()
        XCTAssertTrue((0...1).contains(sample.cpu))
        XCTAssertTrue(sample.secondsIdle.isFinite && sample.secondsIdle >= 0)
    }
    func testFileChangesAndPrivacy() {
        let main = WatchedFolder(URL(fileURLWithPath: "/private/tmp/town-test"), purpose: .files)
        let downloads = WatchedFolder(URL(fileURLWithPath: main.path + "/drop"), purpose: .downloads)
        func change(_ path: String, _ inode: UInt64 = 0, _ exists: Bool = true) -> Change {
            Change(
                path: main.path + path, fileID: inode, created: inode == 0, removed: false, renamed: inode > 0, cloned: false,
                exists: exists)
        }
        let batch = [
            change("/old", 1, false), change("/new", 1), change("/.cache/clip"), change("/.DS_Store"),
            change("ish/incorrect-root"), change("/drop/example.crdownload", 2, false), change("/drop/example", 2),
            change("/box"), change("/another"), change("/removed", 3, false), change("/drop/partial.part"),
        ]
        let events = FileClassifier.events(for: batch, in: [main, downloads])
        XCTAssertEqual(
            events,
            [
                WorldEvent(.copy, from: .system, count: 2), WorldEvent(.trash, from: .system),
                WorldEvent(.download, from: .system),
            ])
    }

    func testRealFolderEvents() throws {
        let fm = FileManager.default
        let testBase = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent(".build")
        let root = testBase.appendingPathComponent("DesktopWorld-" + UUID().uuidString)
        let work = root.appendingPathComponent("Work")
        let downloads = root.appendingPathComponent("Downloads")
        try fm.createDirectory(at: work, withIntermediateDirectories: true)
        try fm.createDirectory(at: downloads, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: root) }
        let source = root.appendingPathComponent("source.txt")
        try Data("Tiny city fixture".utf8).write(to: source)
        let dest = work.appendingPathComponent("duplicate.txt")
        let renamed = work.appendingPathComponent("edited-name.txt")
        let scratch = downloads.appendingPathComponent("tiny.crdownload")
        let download = downloads.appendingPathComponent("tiny.txt")
        let create = expectation(description: "file copied")
        let trash = expectation(description: "local test file deleted")
        let arrived = expectation(description: "browser partial finished")
        let watch = FolderObserver()
        let folders = [WatchedFolder(work, purpose: .files), WatchedFolder(downloads, purpose: .downloads)]
        let lock = NSLock()
        var history: [WorldEvent] = []
        let ok = watch.start(folders) { events in
            lock.lock()
            defer { lock.unlock() }
            for event in events {
                history.append(event)
                switch event.kind {
                case .copy: create.fulfill()
                case .trash: trash.fulfill()
                case .download: arrived.fulfill()
                default: XCTFail("Unexpected event")
                }
            }
        }
        defer { watch.stop() }
        _ = try XCTUnwrap(ok ? true : nil, "Cannot start file stream")
        try fm.copyItem(at: source, to: dest)
        wait(for: [create], timeout: 6)
        try fm.moveItem(at: dest, to: renamed)
        try Data([1, 2, 3, 4]).write(to: scratch)
        try fm.moveItem(at: scratch, to: download)
        wait(for: [arrived], timeout: 6)
        try fm.removeItem(at: renamed)
        wait(for: [trash], timeout: 6)
        lock.lock()
        let result = history
        lock.unlock()
        XCTAssertEqual(result.map(\.kind), [.copy, .download, .trash])
        XCTAssertEqual(result.map(\.count), [1, 1, 1])
    }
}
