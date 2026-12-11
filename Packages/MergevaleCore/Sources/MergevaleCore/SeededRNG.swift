/// SplitMix64: a tiny, well known generator. The same seed always gives the same sequence on every
/// machine and every Swift version, which keeps tests repeatable. Copied from TileStride (WendwayCore).
///
/// The helpers below (`nextInt(below:)`, `shuffle`, `chance`) are written out here instead of using
/// the standard library's `random(in:using:)` and `shuffle(using:)`, because the standard library does
/// not promise those algorithms stay the same between Swift releases.
public struct SeededRNG: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        state = seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// A uniform integer in `0..<bound` (no modulo bias). `bound` must be positive.
    public mutating func nextInt(below bound: Int) -> Int {
        precondition(bound > 0, "bound must be positive")
        let bound64 = UInt64(bound)
        let limit = UInt64.max - UInt64.max % bound64
        var r = next()
        while r >= limit { r = next() }
        return Int(r % bound64)
    }

    /// A uniform integer in the closed range.
    public mutating func nextInt(in range: ClosedRange<Int>) -> Int {
        range.lowerBound + nextInt(below: range.upperBound - range.lowerBound + 1)
    }

    /// A uniform double in `0..<1`.
    public mutating func nextDouble() -> Double {
        Double(next() >> 11) * (1.0 / 9_007_199_254_740_992.0)
    }

    /// True with probability `p`.
    public mutating func chance(_ p: Double) -> Bool {
        nextDouble() < p
    }

    /// Fisher-Yates shuffle.
    public mutating func shuffle<T>(_ items: inout [T]) {
        guard items.count > 1 else { return }
        for i in stride(from: items.count - 1, to: 0, by: -1) {
            items.swapAt(i, nextInt(below: i + 1))
        }
    }

    /// A random element, nil for an empty array.
    public mutating func pick<T>(_ items: [T]) -> T? {
        items.isEmpty ? nil : items[nextInt(below: items.count)]
    }

    /// Picks an index with probability proportional to its weight. Weights must not all be zero.
    public mutating func pickWeighted(_ weights: [Int]) -> Int {
        let total = weights.reduce(0, +)
        precondition(total > 0, "weights must add up to more than zero")
        var roll = nextInt(below: total)
        for (i, weight) in weights.enumerated() {
            if roll < weight { return i }
            roll -= weight
        }
        return weights.count - 1
    }
}
