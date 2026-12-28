import Foundation
import XCTest

@testable import WorldCore

final class ContinuityTests: XCTestCase {
    private var now: Date { Date(timeIntervalSince1970: 1_801_000_000) }
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 0)!
        return c
    }
    private func city() -> Town {
        let t = Town()
        t.setCalendar(now, calendar: calendar)
        t.sky = .day
        t.weatherChoice = .clear
        return t
    }

    func testDoorNumbersAndArrivals() {
        let t = city()
        XCTAssertEqual(Set(t.residents.map { $0.home.address }).count, 12)
        XCTAssertEqual(Set(t.residents.map { $0.home.window }).count, 12)
        XCTAssertEqual(Set(t.residents.map { $0.home.name }).count, 12)
        let r = t.residents[0]
        XCTAssertTrue(t.sendHome(0))
        XCTAssertFalse(t.sendHome(0))
        XCTAssertTrue(r.onWayHome)
        XCTAssertFalse(t.sendHome(4), "Do not interrupt a date")
        XCTAssertFalse(t.sendHome(80))
        for _ in 0..<80 where !r.indoors { t.advance(0.25) }
        XCTAssertTrue(r.indoors)
        XCTAssertEqual(r.position, r.home.entrance.point)
        let commute = Streets.route(from: Stop.west.point, to: Residence(11).entrance)
        XCTAssertEqual(commute, [Stop.homeGate.point, Stop.coralHouse.point, Stop.mintHouse.point, Stop.honeyHouse.point])
        XCTAssertEqual(r.cityPoint, r.home.window)
        XCTAssertEqual(r.thought, r.home.habit)
        XCTAssertTrue(r.history.notes.contains { $0.item == .returned })
        let energy = r.energy
        t.advance(6)
        XCTAssertGreaterThan(r.energy, energy)
        t.advance(29)
        XCTAssertFalse(r.indoors)
    }

    func testGiftSurvivesRestartAndIsMentionedOnceNextDay() throws {
        let town = city(), r = town.residents[0]
        XCTAssertTrue(town.visit(0, action: .coffee))
        XCTAssertFalse(town.visit(0, action: .coffee))
        town.redecorate(0, color: 2)
        town.redecorate(0, color: 100)
        let snapshot = town.archive(now: now)
        let data = try JSONEncoder().encode(snapshot)
        let loaded = city()
        loaded.restore(try JSONDecoder().decode(CityArchive.self, from: data), now: now.addingTimeInterval(7))
        XCTAssertEqual(loaded.residents[0].history, r.history)
        XCTAssertEqual(loaded.residents[0].history.decor, 2)
        XCTAssertEqual(loaded.residents[0].coffeeWait, 23, accuracy: 0.001)
        let later = now.addingTimeInterval(86400)
        loaded.restore(snapshot, now: later)
        loaded.setCalendar(later, calendar: calendar)
        let person = loaded.residents[0]
        XCTAssertEqual(person.coffeeWait, 0)
        XCTAssertEqual(person.energy, 1)
        XCTAssertEqual(person.history.notes.first?.age(on: loaded.dayIndex), "昨天")
        XCTAssertTrue(loaded.visit(0, action: .greet))
        XCTAssertTrue(person.thought.contains("昨天的咖啡"))
        loaded.advance(5)
        XCTAssertTrue(loaded.visit(0, action: .greet))
        XCTAssertFalse(person.thought.contains("昨天的咖啡"))
        XCTAssertEqual(person.history.greetings, 2)
        XCTAssertEqual(person.history.notes.filter { $0.item == .greeting }.count, 1)
    }

    func testBoundedDiaryAndPrivateSnapshot() throws {
        let t = city(), r = t.residents[7]
        for item in Keepsake.allCases { r.history.remember(item, day: 1) }
        XCTAssertEqual(r.history.notes.count, 8)
        t.emit(WorldEvent(.launch, from: .system, appName: "ConfidentialInbox", badge: .mail))
        t.advance(48)
        let snapshot = t.archive(now: now)
        let json = String(decoding: try JSONEncoder().encode(snapshot), as: UTF8.self)
        for key in ["ConfidentialInbox", "studioName", "playing", "appName", "journal", "/Users/", "online", "battery", "</"] {
            XCTAssertFalse(json.contains(key))
        }
        let copy = city()
        copy.restore(snapshot, now: now)
        for (a, b) in zip(t.residents, copy.residents) {
            XCTAssertEqual(a.completed, b.completed)
            XCTAssertEqual(a.bonds, b.bonds)
            XCTAssertEqual(a.catches, b.catches)
            XCTAssertEqual(a.history, b.history)
            XCTAssertEqual(a.happiness, b.happiness)
            XCTAssertEqual(a.energy, b.energy)
        }
    }

    func testAtomicRecoveryAndFutureFormatProtection() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let store = CityStore(directory: dir)
        defer { try? FileManager.default.removeItem(at: dir) }
        let t = city()
        XCTAssertNil(try store.read())
        let first = t.archive(now: now)
        try store.write(first)
        t.visit(2, action: .coffee)
        let second = t.archive(now: now)
        try store.write(second)
        XCTAssertEqual(try store.read(), second)
        try Data([1, 2, 3]).write(to: store.primary, options: .atomic)
        XCTAssertEqual(try store.read(), first)
        try store.write(second)
        XCTAssertEqual(try store.read(), second)
        var newer = first
        newer.schema = 9
        let future = try JSONEncoder().encode(newer)
        try future.write(to: store.primary)
        XCTAssertThrowsError(try store.read())
        XCTAssertThrowsError(try store.write(second))
        XCTAssertEqual(try Data(contentsOf: store.primary), future)
        try Data().write(to: store.primary)
        try Data().write(to: store.previous)
        XCTAssertThrowsError(try store.read())
        XCTAssertThrowsError(try store.write(second))
    }

    func testProgressClockAndTimeline() {
        let t = city()
        XCTAssertEqual(t.district, .town)
        t.advance(40)
        t.setSystem(busy: false, idle: true)
        t.advance(20)
        XCTAssertEqual(t.activeSeconds, 40, accuracy: 0.001)
        t.setDemo(true)
        t.advance(47)
        XCTAssertEqual(t.shownDistrict, .airship)
        t.setDemo(false)
        t.setSystem(busy: false, idle: false)
        t.preview(.carnival)
        XCTAssertEqual(t.shownDistrict, .carnival)
        XCTAssertEqual(t.district, .town)
        t.advance(18.1)
        XCTAssertEqual(t.shownDistrict, .town)
        XCTAssertEqual(t.activeSeconds, 58.1, accuracy: 0.0001)
        t.advance(241.9)
        XCTAssertEqual(t.district, .turbine)
        XCTAssertEqual(t.constructionProgress, 0, accuracy: 0.00001)
        XCTAssertEqual(t.grandOpening, t.elapsed, accuracy: 0.001)
        XCTAssertEqual(t.journal.filter { $0.message.contains("微风电站") }.count, 1)
        for stage in District.allCases.dropFirst(2) {
            t.advanceProgress(stage.seconds - t.activeSeconds - 0.1)
            XCTAssertNotEqual(t.district, stage)
            t.advanceProgress(0.1)
            XCTAssertEqual(t.district, stage)
        }
        XCTAssertEqual(t.constructionProgress, 1)
        let restored = Town()
        restored.restore(t.archive(now: now), now: now.addingTimeInterval(86400))
        XCTAssertEqual(restored.activeSeconds, 28800, accuracy: 0.001)
        XCTAssertEqual(restored.shownDistrict, .airship)
    }

    func testInvalidValuesCannotSelectInvalidSprites() {
        let t = city()
        var save = t.archive(now: now)
        save.people[0].history.decor = 29
        save.people[0].bonds = [0: 20, 1: 5, 120: 7]
        save.people[0].completed = -1
        save.people[0].coffeeWait = 999
        save.people[0].energy = 5
        save.activeSeconds = -42
        t.restore(save, now: now.addingTimeInterval(-86400))
        XCTAssertEqual(t.residents[0].history.decor, 3)
        XCTAssertEqual(t.residents[0].bonds, [1: 5])
        XCTAssertEqual(t.residents[0].completed, 0)
        XCTAssertEqual(t.residents[0].coffeeWait, 30)
        XCTAssertEqual(t.residents[0].energy, 1)
        XCTAssertEqual(t.activeSeconds, 0)
    }
}
