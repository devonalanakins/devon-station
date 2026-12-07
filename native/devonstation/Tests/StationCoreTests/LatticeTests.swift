import XCTest
@testable import StationCore

final class LatticeTests: XCTestCase {
    func testCoordinateSetAndEdges() {
        let points = Set(Lattice.points)
        XCTAssertEqual(points.count, 75)
        XCTAssertEqual(Lattice.points.count, points.count)
        XCTAssertEqual(Set(points.map(\.x)), Set(-2...2))
        XCTAssertEqual(Set(points.map(\.y)), Set(-2...2))
        XCTAssertEqual(Set(points.map(\.z)), Set(-1...1))
        XCTAssertEqual(points.reduce(0) { $0 + Lattice.forwardNeighbors(of: $1).count }, 170)
        for point in points {
            for neighbor in Lattice.forwardNeighbors(of: point) {
                XCTAssertTrue(points.contains(neighbor))
                XCTAssertEqual(abs(point.x - neighbor.x) + abs(point.y - neighbor.y) + abs(point.z - neighbor.z), 1)
            }
        }
    }

    func testProjectionAtZeroNinetyAndFullTurn() {
        let point = Lattice.Point(2, 1, -1)
        let zero = Lattice.project(point, azimuth: 0, elevation: 0)
        XCTAssertEqual(zero.x, 2)
        XCTAssertEqual(zero.y, -1)
        XCTAssertEqual(zero.depth, 1)
        let rotated = Lattice.project(point, azimuth: 90, elevation: 0)
        XCTAssertEqual(rotated.x, -1, accuracy: 1e-12)
        XCTAssertEqual(rotated.y, -1, accuracy: 1e-12)
        XCTAssertEqual(rotated.depth, 2, accuracy: 1e-12)
        let fullTurn = Lattice.project(point, azimuth: 360, elevation: 0)
        XCTAssertEqual(fullTurn.x, zero.x, accuracy: 1e-12)
        XCTAssertEqual(fullTurn.depth, zero.depth, accuracy: 1e-12)
    }
}
