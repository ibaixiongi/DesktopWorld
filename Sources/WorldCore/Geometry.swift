import Foundation

/// Coordinates are in virtual pixels, increasing downwards from the top left.
public struct Point: Hashable, Sendable {
    public var x: Int
    public var y: Int
    public init(_ x: Int, _ y: Int) {
        self.x = x
        self.y = y
    }
    public static let zero = Point(0, 0)
    public func offset(_ dx: Int, _ dy: Int) -> Point { Point(x + dx, y + dy) }
    public static func + (a: Point, b: Point) -> Point { a.offset(b.x, b.y) }
    public static func - (a: Point, b: Point) -> Point { a.offset(-b.x, -b.y) }
    public func distance(to p: Point) -> Double {
        hypot(Double(p.x - x), Double(p.y - y) * 1.45)
    }
    public func lerp(to p: Point, _ t: Double) -> Point {
        Point(x + Int((Double(p.x - x) * t).rounded()), y + Int((Double(p.y - y) * t).rounded()))
    }
}

public enum Map {
    public static let width = 576
    public static let height = 384
    public static let size = 288
    public static let streets = [96, 192]
    public static func project(_ u: Int, _ v: Int, _ height: Int = 0) -> Point {
        Point(288 + u - v, 58 + (u + v) / 2 - height)
    }
}

public struct Seed: RandomNumberGenerator, Sendable {
    private var state: UInt64
    public init(_ seed: UInt64) { state = seed }
    public mutating func next() -> UInt64 {
        state &+= 0x9e3779b97f4a7c15
        var z = state
        z = (z ^ (z >> 30)) &* 0xbf58476d1ce4e5b9
        z = (z ^ (z >> 27)) &* 0x94d049bb133111eb
        return z ^ (z >> 31)
    }
    public mutating func int(_ range: ClosedRange<Int>) -> Int {
        range.lowerBound + Int(next() % UInt64(range.count))
    }
    public mutating func pick<T>(_ values: [T]) -> T { values[int(0...(values.count - 1))] }
}
