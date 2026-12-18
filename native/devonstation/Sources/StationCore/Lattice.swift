import Foundation

public struct Lattice: Equatable, Sendable {
    public struct Point: Equatable, Hashable, Sendable {
        public let x: Int
        public let y: Int
        public let z: Int

        public init(_ x: Int, _ y: Int, _ z: Int) {
            self.x = x
            self.y = y
            self.z = z
        }
    }

    public struct Projection: Equatable, Sendable {
        public let x: Double
        public let y: Double
        public let depth: Double
    }

    public static let points: [Point] = (-2...2).flatMap { x in
        (-2...2).flatMap { y in
            (-1...1).map { z in Point(x, y, z) }
        }
    }

    public static func project(_ point: Point, azimuth: Double, elevation: Double = 25) -> Projection {
        let x = Double(point.x)
        let y = Double(point.y)
        let z = Double(point.z)
        let yaw = azimuth * .pi / 180
        let pitch = elevation * .pi / 180
        let horizontal = x * cos(yaw) - y * sin(yaw)
        let receding = x * sin(yaw) + y * cos(yaw)
        return Projection(x: horizontal, y: z * cos(pitch) - receding * sin(pitch),
                          depth: receding * cos(pitch) + z * sin(pitch))
    }

    public static func forwardNeighbors(of point: Point) -> [Point] {
        var result: [Point] = []
        if point.x < 2 { result.append(Point(point.x + 1, point.y, point.z)) }
        if point.y < 2 { result.append(Point(point.x, point.y + 1, point.z)) }
        if point.z < 1 { result.append(Point(point.x, point.y, point.z + 1)) }
        return result
    }
}
