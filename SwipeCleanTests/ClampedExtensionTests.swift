import XCTest
@testable import SwipeClean

final class ClampedExtensionTests: XCTestCase {

    // MARK: - Basic Clamping

    func testValueWithinRange() {
        XCTAssertEqual(5.clamped(to: 0...10), 5)
        XCTAssertEqual(0.5.clamped(to: 0.0...1.0), 0.5)
    }

    func testValueBelowRange() {
        XCTAssertEqual((-5).clamped(to: 0...10), 0)
        XCTAssertEqual((-1.5).clamped(to: -1.0...1.0), -1.0)
    }

    func testValueAboveRange() {
        XCTAssertEqual(15.clamped(to: 0...10), 10)
        XCTAssertEqual(2.5.clamped(to: -1.0...1.0), 1.0)
    }

    func testValueAtBoundaries() {
        XCTAssertEqual(0.clamped(to: 0...10), 0)
        XCTAssertEqual(10.clamped(to: 0...10), 10)
    }

    // MARK: - Negative Ranges

    func testNegativeRange() {
        XCTAssertEqual((-3).clamped(to: -5...(-1)), -3)
        XCTAssertEqual(0.clamped(to: -5...(-1)), -1)
        XCTAssertEqual((-10).clamped(to: -5...(-1)), -5)
    }

    // MARK: - CGFloat (used for swipe progress)

    func testCGFloatClamping() {
        let progress: CGFloat = 1.5
        XCTAssertEqual(progress.clamped(to: -1.0...1.0), 1.0)

        let negative: CGFloat = -2.0
        XCTAssertEqual(negative.clamped(to: -1.0...1.0), -1.0)

        let normal: CGFloat = 0.7
        XCTAssertEqual(normal.clamped(to: -1.0...1.0), 0.7)
    }

    // MARK: - Single Point Range

    func testSinglePointRange() {
        XCTAssertEqual(5.clamped(to: 3...3), 3)
        XCTAssertEqual(1.clamped(to: 3...3), 3)
    }

    // MARK: - Double Precision

    func testDoublePrecision() {
        let rotation: Double = 20.0
        let maxRotation: Double = 15.0
        let clamped = rotation.clamped(to: -maxRotation...maxRotation)
        XCTAssertEqual(clamped, 15.0)
    }
}
