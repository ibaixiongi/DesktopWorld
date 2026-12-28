import WorldArt
import WorldCore
import XCTest

final class ConversationTests: XCTestCase {
    func testIndividualResponsesAndPersonalCooldown() {
        let town = Town()
        let messages = town.residents.map { r -> String in
            XCTAssertTrue(town.visit(r.id, action: .greet))
            XCTAssertNotNil(r.responseIcon)
            return r.thought
        }
        XCTAssertEqual(Set(messages).count, town.residents.count)
        XCTAssertEqual(town.residents[6].visiblePose, .nap)
        XCTAssertEqual(town.residents[6].responseIcon, .zzz)
        XCTAssertEqual(town.residents[7].visiblePose, .fish)
        XCTAssertEqual(town.residents[10].visiblePose, .wave)
        XCTAssertFalse(town.visit(-1, action: .coffee))
        XCTAssertFalse(town.visit(town.residents.count, action: .coffee))
        let r = town.residents[3]
        let energy = r.energy, happy = r.happiness
        XCTAssertTrue(town.visit(3, action: .coffee))
        XCTAssertGreaterThan(r.energy, energy)
        XCTAssertGreaterThan(r.happiness, happy)
        XCTAssertFalse(town.visit(3, action: .coffee))
        XCTAssertTrue(town.visit(4, action: .coffee))
        XCTAssertNil(town.residents[5].job)
        town.advance(4.5)
        XCTAssertTrue(town.residents.allSatisfy { $0.responseIcon == nil })
        XCTAssertFalse(town.visit(3, action: .coffee))
        town.advance(26)
        XCTAssertTrue(town.visit(3, action: .coffee))
    }

    func testMeetingWorkersKeepsTheirJobsAndGraphicsIntact() throws {
        let town = Town()
        for kind in [EventKind.copy, .trash, .download, .launch] { town.emit(WorldEvent(kind)) }
        town.advance(1.5)
        let workers = town.residents.filter { $0.job != nil }
        XCTAssertEqual(workers.count, 4)
        for r in workers {
            let before = r.pose
            XCTAssertTrue(town.visit(r.id, action: .coffee))
            XCTAssertEqual(r.visiblePose, before)
        }
        let all = Composition(town, selected: workers.first?.id).layers
        XCTAssertEqual(all.count, Set(all.map(\.id)).count)
        XCTAssertEqual(all.count, Set(all.map(\.depth)).count)
        let coffee = try XCTUnwrap(workers.first(where: { $0.job == .copy }))
        XCTAssertTrue(coffee.thought.contains("原件"))
        town.advance(20)
        XCTAssertEqual(town.jobs, 0)
        XCTAssertTrue(workers.allSatisfy { $0.completed == 1 && $0.responseIcon == nil })
    }
}
