import CoreGraphics
import Foundation
import WorldCore
import XCTest

@testable import WorldArt

final class ArtTests: XCTestCase {
    func testDayDuskAndNightAtlasCellsMatchOriginalSprites() throws {
        let town = Town(), art = Catalog()
        town.setDemo(true)
        town.advance(23.5)
        for sky in [SkyChoice.day, .sunset, .night] {
            town.sky = sky
            town.advance(0)
            let layers = Composition(town, selected: 1).layers
            let atlas = art.atlas(for: layers)
            XCTAssertEqual(Set(layers.map(\.tile)), Set(atlas.cells.keys))
            let extent = CGRect(x: 0, y: 0, width: atlas.image.width, height: atlas.image.height)
            let bytes = try XCTUnwrap(atlas.image.dataProvider?.data)
            let data = try XCTUnwrap(CFDataGetBytePtr(bytes))
            for (tile, cell) in atlas.cells {
                let rect = cell.bounds
                XCTAssertTrue(extent.contains(rect.insetBy(dx: -1, dy: -1)))
                let sprite = art.sprite(tile)
                XCTAssertEqual(Int(rect.width), sprite.image.width)
                XCTAssertEqual(Int(rect.height), sprite.image.height)
                XCTAssertEqual(cell.anchor, sprite.anchor)
                let original = try XCTUnwrap(sprite.image.dataProvider?.data)
                let source = try XCTUnwrap(CFDataGetBytePtr(original))
                let start = Int(rect.minY) * atlas.image.bytesPerRow + Int(rect.minX) * 4
                let equal = (0..<sprite.image.height).allSatisfy { y in
                    memcmp(
                        data.advanced(by: start + y * atlas.image.bytesPerRow),
                        source.advanced(by: y * sprite.image.bytesPerRow), sprite.image.bytesPerRow) == 0
                }
                XCTAssertTrue(equal, "atlas mismatch at \(sky) \(tile.graphic)")
                withExtendedLifetime(original) {}
            }
            withExtendedLifetime(bytes) {}
        }
    }

    func testLowPowerRetainsTheEntireWorkforceAndEvents() {
        let town = Town()
        town.sky = .night
        for kind in [EventKind.copy, .trash, .launch, .download, .cpu] { town.emit(WorldEvent(kind)) }
        town.advance(2)
        let regular = Composition(town).layers
        let quiet = Composition(town, reducedMotion: true).layers
        XCTAssertLessThan(quiet.count, regular.count)
        for layers in [regular, quiet] {
            let people = layers.compactMap { layer -> Int? in
                if case let .person(id, _, _) = layer.tile.graphic { return id }
                return nil
            }
            XCTAssertEqual(people.sorted(), Array(0..<12))
            XCTAssertTrue(
                layers.contains {
                    if case .vehicle(6, _, true, _) = $0.tile.graphic { return true }
                    return false
                })
            XCTAssertTrue(
                layers.contains {
                    if case .studio(_, 1...6) = $0.tile.graphic { return true }
                    return false
                })
        }
    }
}
