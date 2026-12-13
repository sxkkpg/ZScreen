import XCTest
@testable import EasyConnKit

final class SpeedFilterTests: XCTestCase {
    func testJitterWhileStoppedReadsZero() {
        var f = SpeedFilter()
        let t = Date()
        XCTAssertEqual(f.update(speed: 1.4, accuracy: 1.6, at: t), 0)
        XCTAssertEqual(f.update(speed: 1.2, accuracy: 0.5, at: t), 0)
        XCTAssertEqual(f.update(speed: -1, accuracy: -1, at: t), 0)
    }

    func testHysteresis() {
        var f = SpeedFilter()
        let t = Date()
        XCTAssertEqual(f.update(speed: 4 / 3.6, accuracy: 0.3, at: t), 0)
        XCTAssertEqual(f.update(speed: 20 / 3.6, accuracy: 0.3, at: t), 20)
        XCTAssertEqual(f.update(speed: 4 / 3.6, accuracy: 0.3, at: t), 4)
        XCTAssertEqual(f.update(speed: 2 / 3.6, accuracy: 0.3, at: t), 0)
        XCTAssertFalse(f.moving)
    }

    func testStaleFixDropsToZero() {
        var f = SpeedFilter()
        let t = Date()
        XCTAssertEqual(f.update(speed: 10, accuracy: 0.5, at: t), 36)
        XCTAssertFalse(f.expire(now: t.addingTimeInterval(1)))
        XCTAssertTrue(f.expire(now: t.addingTimeInterval(3)))
        XCTAssertFalse(f.moving)
        XCTAssertFalse(f.expire(now: t.addingTimeInterval(4)))
    }
}
