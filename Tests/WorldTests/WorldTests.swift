import WorldCore
import XCTest

final class WorldTests: XCTestCase {
    func testProjection() {
        XCTAssertEqual(Map.project(0, 0), Point(288, 58))
    }
}
