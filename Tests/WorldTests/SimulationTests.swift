import WorldArt
import WorldCore
import XCTest

final class SimulationTests: XCTestCase {
    func testIntroductionEndsOnceWithoutDispatchingAnotherLoop() {
        let town = Town()
        town.localHour = 1.75
        town.setDemo(true, once: true)
        town.advance(Town.tourDuration - 0.01)
        XCTAssertTrue(town.demo)
        town.advance(0.01)
        XCTAssertFalse(town.demo)
        XCTAssertEqual(town.hour, 1.75)
        XCTAssertEqual(town.totals[.copy], 2)
        XCTAssertEqual(town.jobs, 0)
        XCTAssertEqual(town.pendingCount, 0)
        town.advance(30)
        XCTAssertEqual(town.totals[.copy], 2)
        town.setDemo(true, once: true)
        town.advance(4)
        town.setDemo(true)
        town.advance(Town.tourDuration)
        XCTAssertTrue(town.demo)
        XCTAssertEqual(town.totals[.copy], 5)
    }

    func testEveryPavementIsReachable() {
        for a in Stop.allCases {
            for b in Stop.allCases where a != b {
                let points = Streets.route(from: a.point, to: b)
                XCTAssertEqual(points.last, b.point)
                XCTAssertEqual(points.count, Set(points).count)
                let route = [a.point] + points
                for (s, t) in zip(route, route.dropFirst()) { XCTAssertLessThan(s.distance(to: t), 107) }
            }
        }
    }

    func testConcurrentJobsProgressAndFinish() {
        let town = Town()
        for kind in [EventKind.copy, .trash, .launch, .download] { town.emit(WorldEvent(kind)) }
        XCTAssertEqual(town.jobs, 4)
        XCTAssertNotNil(town.truck)
        town.advance(1.6)
        let poses = town.residents.map(\.pose)
        XCTAssertTrue(poses.contains(.carry))
        XCTAssertTrue(poses.contains(.hammer))
        XCTAssertTrue(poses.contains(.haul))
        XCTAssertTrue((1...6).contains(town.storeys))
        let point = town.truck?.position
        town.advance(5.7)
        XCTAssertNotEqual(point, town.truck?.position)
        XCTAssertEqual(town.truck?.cargo, false)
        XCTAssertEqual(town.storeys, 7)
        town.advance(9)
        XCTAssertNil(town.truck)
        XCTAssertEqual(town.jobs, 0)
        XCTAssertEqual(town.residents.map(\.completed).reduce(0, +), 4)
    }

    func testStudioUsesRealNameAndBadge() {
        XCTAssertEqual(AppBadge.recognize("Safari"), .compass)
        XCTAssertEqual(AppBadge.recognize("照片"), .camera)
        XCTAssertEqual(AppBadge.recognize("Astronomy"), .star)
        let town = Town()
        town.emit(WorldEvent(.launch, from: .system, appName: "终端", badge: .terminal))
        town.advance(0.5)
        XCTAssertEqual(town.studioName, "终端")
        XCTAssertEqual(town.studioBadge, .terminal)
        XCTAssertEqual(town.storeys, 0)
        town.advance(9)
        XCTAssertEqual(town.storeys, 7)
    }

    func testQueueCoalescesAndTimeOfDay() {
        let town = Town()
        for _ in 0..<1000 { town.emit(WorldEvent(.copy, from: .system)) }
        XCTAssertEqual(town.jobs, 1)
        XCTAssertEqual(town.pendingCount, 1)
        town.advance(40)
        XCTAssertEqual(town.pendingCount, 0)
        XCTAssertEqual(town.totals[.copy], 1000)
        town.localHour = 1.3
        town.advance(0)
        XCTAssertEqual(town.hour, 1.3)
        town.sky = .day
        town.advance(0)
        XCTAssertEqual(Sunlight(hour: town.hour), .day)
    }

    func testJamDissipatesAndRealActivityOverrides() {
        let town = Town()
        XCTAssertEqual(town.vehicles.count, 4)
        town.emit(WorldEvent(.cpu))
        town.advance(2)
        XCTAssertEqual(town.congestion, 1)
        XCTAssertGreaterThanOrEqual(town.vehicles.count, 15)
        town.advance(17)
        XCTAssertEqual(town.congestion, 0)
        town.setSystem(busy: true, idle: false)
        town.advance(4)
        XCTAssertEqual(town.congestion, 1)
        town.setSystem(busy: false, idle: true)
        town.advance(4)
        XCTAssertEqual(town.congestion, 0)
        XCTAssertTrue(town.isResting)
    }

    func testLongTourRolesAndFairness() {
        let town = Town()
        town.setDemo(true)
        let active = town.jobs
        town.emit(WorldEvent(.trash, from: .system))
        XCTAssertEqual(town.jobs, active)
        var activities = Set<Pose>()
        var visited = Set<Sunlight>()
        for _ in 0..<1200 {
            town.advance(0.25)
            visited.insert(Sunlight(hour: town.hour))
            for r in town.residents {
                activities.insert(r.pose)
                XCTAssertTrue((0...1).contains(r.energy))
                XCTAssertTrue((0...1).contains(r.happiness))
                XCTAssertTrue((0..<Map.width).contains(r.position.x))
                XCTAssertTrue((0..<Map.height).contains(r.position.y))
                if let p = r.partner { XCTAssertEqual(town.residents[p].partner, r.id) }
            }
        }
        XCTAssertGreaterThan(visited.count, 10)
        XCTAssertLessThanOrEqual(town.journal.count, 60)
        for p in [Pose.carry, .haul, .hammer, .romance, .chat, .nap, .fish, .sip, .dance, .read] {
            XCTAssertTrue(activities.contains(p), "Missing \(p)")
        }
        XCTAssertGreaterThan(town.residents[4].bonds[5] ?? 0, 2)
        for kind in EventKind.allCases { XCTAssertGreaterThan(town.totals[kind] ?? 0, 0) }
        town.setDemo(false)
        town.advance(30)
        XCTAssertEqual(town.jobs, 0)
        XCTAssertEqual(town.pendingCount, 0)
    }

    func testStableLayerIdentifiersAndTransparency() {
        let town = Town()
        let catalog = Catalog()
        town.setDemo(true)
        var counts = Set<Int>()
        for _ in 0..<58 {
            town.advance(1)
            let layers = Composition(town, selected: 2).layers
            counts.insert(layers.count)
            XCTAssertEqual(layers.count, Set(layers.map(\.id)).count)
            XCTAssertEqual(layers.count, Set(layers.map(\.depth)).count)
            XCTAssertTrue(layers.allSatisfy { (0...1).contains($0.opacity) })
        }
        XCTAssertGreaterThan(counts.count, 4)
        let layers = Composition(town).layers
        XCTAssertTrue(catalog.opaque(at: Point(288, 220), in: layers))
        XCTAssertFalse(catalog.opaque(at: .zero, in: layers))
        let image = catalog.image(layers, scale: 1)
        XCTAssertEqual(image.width, Map.width)
        XCTAssertEqual(image.height, Map.height)
        XCTAssertEqual(image.alphaInfo, .premultipliedFirst)
    }
}
