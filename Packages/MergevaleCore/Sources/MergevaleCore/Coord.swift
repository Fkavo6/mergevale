/// A cell position. `x` is the column from 0 at the left, `y` is the row from 0 at the top.
public struct Coord: Hashable, Codable, Sendable {
    public let x: Int
    public let y: Int

    public init(_ x: Int, _ y: Int) {
        self.x = x
        self.y = y
    }

    /// The number of king moves between two cells: diagonal steps count as one.
    public func chebyshevDistance(to other: Coord) -> Int {
        max(abs(x - other.x), abs(y - other.y))
    }
}
