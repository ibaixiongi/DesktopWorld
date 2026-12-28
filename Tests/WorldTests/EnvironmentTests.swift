import Foundation
import XCTest

@testable import MacSignals
@testable import WorldArt
@testable import WorldCore

final class EnvironmentTests: XCTestCase {
    func testSeasonsAndQuarterHourWeatherUseLocalClock() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
        let town = Town()
        for (month, season) in [(3, Season.spring), (7, .summer), (9, .autumn), (1, .winter)] {
            let local = try XCTUnwrap(
                calendar.date(from: DateComponents(year: 2026, month: month, day: 15, hour: 13, minute: 30)))
            town.setCalendar(local, calendar: calendar)
            town.advance(0)
            XCTAssertEqual(town.hour, 13.5)
            XCTAssertEqual(town.season, season)
            let weather = town.weather
            XCTAssertEqual(weather, season.weather(day: town.dayIndex, quarter: 54))
            town.setCalendar(local.addingTimeInterval(899), calendar: calendar)
            XCTAssertEqual(weather, town.weather)
        }
        town.seasonChoice = .summer
        town.weatherChoice = .snow
        town.setDemo(true)
        town.advance(20)
        XCTAssertEqual(town.weather, .snow)
        XCTAssertEqual(town.season, .summer)
        town.weatherChoice = .automatic
        town.seasonChoice = .automatic
        XCTAssertEqual(town.weather, .storm)
        XCTAssertEqual(town.season, .summer)
    }
    func testRealAndSimulatedSignalsAreIndependent() {
        let town = Town()
        var sample = MachineConditions()
        sample.supply = .charging
        sample.battery = 48
        sample.online = false
        sample.pressure = .critical
        sample.playing = true
        town.setConditions(sample)
        XCTAssertEqual(town.activeSignals, Set(CitySignal.allCases))
        let before = town.journal.count
        town.setConditions(sample)
        XCTAssertEqual(town.journal.count, before, "identical samples are ignored")
        town.togglePreview(.charging)
        town.togglePreview(.charging)
        XCTAssertTrue(town.activeSignals.contains(.charging), "a preview cannot turn off the real event")
        sample.supply = .battery
        sample.battery = 15
        sample.online = true
        sample.pressure = .normal
        sample.playing = false
        town.setConditions(sample)
        XCTAssertTrue(town.conditions.lowBattery)
        XCTAssertTrue(town.activeSignals.isEmpty)
        for signal in CitySignal.allCases { town.togglePreview(signal) }
        XCTAssertEqual(town.activeSignals, Set(CitySignal.allCases))
        town.advance(15)
        XCTAssertEqual(town.activeSignals.count, 4)
        town.advance(1.5)
        XCTAssertTrue(town.activeSignals.isEmpty)
        XCTAssertEqual(town.conditions, sample)
        town.pauseSensors()
        XCTAssertEqual(town.conditions, MachineConditions())
    }
    func testOneTourVisitsEveryStageAndSignal() {
        let town = Town()
        town.setDemo(true, once: true)
        var stages = Set<District>(), signals = Set<CitySignal>()
        var weathers = Set<Weather>(), seasons = Set<Season>()
        var poses = Set<Pose>()
        for _ in 0..<216 {
            town.advance(0.25)
            stages.insert(town.shownDistrict)
            signals.formUnion(town.activeSignals)
            weathers.insert(town.weather)
            seasons.insert(town.season)
            poses.formUnion(town.residents.map(\.pose))
        }
        XCTAssertEqual(stages, Set(District.allCases))
        XCTAssertEqual(signals, Set(CitySignal.allCases))
        XCTAssertEqual(weathers, [.clear, .rain, .snow, .storm])
        XCTAssertEqual(seasons, [.spring, .summer, .autumn, .winter])
        XCTAssertTrue(poses.contains(.dance))
        XCTAssertFalse(town.demo)
        XCTAssertEqual(town.activeSeconds, 0)
    }
    func testMachineReactionsAndLongRunningJobs() {
        for (signal, pose) in [(CitySignal.charging, Pose.cheer), (.offline, .hammer), (.memory, .pack), (.music, .dance)] {
            let town = Town()
            town.preview(signal)
            var seen = false
            for _ in 0..<60 {
                town.advance(0.25)
                if town.residents.contains(where: { $0.pose == pose }) { seen = true }
            }
            XCTAssertTrue(seen, signal.title)
        }
        let town = Town()
        town.emit(WorldEvent(.copy, from: .manual))
        let carrier = town.residents.first { $0.job == .copy }
        XCTAssertNotNil(carrier)
        for signal in CitySignal.allCases { town.preview(signal) }
        town.advance(20)
        XCTAssertNil(carrier?.job)
        XCTAssertEqual(carrier?.completed, 1)
    }

    func testFirstSnowAndEndOfMusicHandBackLeisureTime() {
        let t = Town()
        t.weatherChoice = .snow
        t.advance(0.4)
        XCTAssertTrue(t.residents.contains { $0.buildingSnowman })
        t.weatherChoice = .clear
        t.advance(0.4)
        XCTAssertFalse(t.residents.contains { $0.buildingSnowman })
        t.togglePreview(.music)
        let dancers = t.residents.filter { $0.signal == .music }
        XCTAssertGreaterThanOrEqual(dancers.count, 2)
        t.advance(3)
        t.togglePreview(.music)
        XCTAssertFalse(t.residents.contains { $0.signal == .music })
    }

    func testSnowmanAndReturningHome() {
        let town = Town()
        town.sky = .night
        town.weatherChoice = .snow
        var snow = false, window = false
        for _ in 0..<150 {
            town.advance(0.5)
            snow = snow || town.residents.contains { $0.pose == .snowman }
            window = window || town.residents.contains { $0.indoors }
        }
        XCTAssertTrue(snow)
        XCTAssertTrue(window)
    }
    func testStableUniqueIDsAndReducedMotion() {
        let t = Town()
        t.preview(.airship)
        t.sky = .night
        for signal in CitySignal.allCases { t.preview(signal) }
        for weather in [Weather.clear, .snow, .storm, .rain] {
            t.weatherChoice = weather
            t.advance(0.35)
            for reduced in [false, true] {
                let frame = Composition(t, selected: 0, reducedMotion: reduced).layers
                XCTAssertEqual(frame.count, Set(frame.map(\.id)).count)
                XCTAssertTrue(frame.allSatisfy { $0.opacity > 0 && $0.opacity <= 1 && $0.depth.isFinite })
                let machines = frame.filter {
                    if case .machine = $0.tile.graphic { return true }
                    return false
                }
                XCTAssertGreaterThanOrEqual(machines.count, 4)
                let particles = frame.filter {
                    if case .climate(.fall) = $0.tile.graphic { return true }
                    return false
                }
                XCTAssertEqual(particles.isEmpty, reduced || weather == .clear)
                let wheel = frame.contains {
                    if case .district(.wheel) = $0.tile.graphic { return true }
                    return false
                }
                XCTAssertTrue(wheel)
            }
        }
    }
    func testArtVariesByHouseAndDecoration() throws {
        let town = Town()
        func pixels(_ image: CGImage) throws -> Data {
            try XCTUnwrap(image.dataProvider?.data) as Data
        }
        var homes = Set<Data>()
        for resident in town.residents {
            var variants = Set<Data>()
            for color in 0..<4 {
                town.redecorate(resident.id, color: color)
                let picture = CityArt.room(resident)
                let data = try pixels(picture)
                variants.insert(data)
                if color == 0 { homes.insert(data) }
            }
            XCTAssertEqual(variants.count, 4)
        }
        XCTAssertEqual(homes.count, 12)
        let before = try pixels(CityArt.room(town.residents[1]))
        town.visit(1, action: .coffee)
        XCTAssertNotEqual(try pixels(CityArt.room(town.residents[1])), before)
        for district in District.allCases { XCTAssertGreaterThan(CityArt.landmark(district).width, 12) }
        for signal in CitySignal.allCases { XCTAssertGreaterThan(CityArt.signal(signal).height, 15) }
    }
    func testPlayerRecognitionExcludesBrowsersAndUnknownProcesses() {
        XCTAssertTrue(MusicReader.identifiers.contains("com.apple.music"))
        XCTAssertTrue(MusicReader.identifiers.contains("com.spotify.client"))
        XCTAssertFalse(MusicReader.identifiers.contains("com.apple.safari"))
        XCTAssertFalse(MusicReader.identifiers.contains("com.google.chrome"))
        let (supply, percent) = PowerReader.read()
        if let percent { XCTAssertTrue((0...100).contains(percent)) }
        if supply == .charging { XCTAssertNotNil(percent) }
    }
}
