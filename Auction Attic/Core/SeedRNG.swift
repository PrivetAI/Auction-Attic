import Foundation

/// Deterministic SplitMix64 generator. All procedural content in the game
/// flows through this so that a given seed always yields identical output.
struct SplitMix64 {
    private(set) var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func nextUInt64() -> UInt64 {
        state = state &+ 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    /// Uniform in [0, 1)
    mutating func nextDouble() -> Double {
        return Double(nextUInt64() >> 11) * (1.0 / 9007199254740992.0)
    }

    mutating func int(in range: ClosedRange<Int>) -> Int {
        let span = UInt64(range.upperBound - range.lowerBound + 1)
        return range.lowerBound + Int(nextUInt64() % span)
    }

    mutating func double(in range: ClosedRange<Double>) -> Double {
        return range.lowerBound + nextDouble() * (range.upperBound - range.lowerBound)
    }

    mutating func pick<T>(_ items: [T]) -> T {
        precondition(!items.isEmpty, "pick from empty array")
        return items[int(in: 0...(items.count - 1))]
    }

    mutating func chance(_ p: Double) -> Bool {
        return nextDouble() < p
    }
}

/// Mixes an arbitrary list of components into one 64-bit seed.
func auaMixSeed(_ parts: [UInt64]) -> UInt64 {
    var h: UInt64 = 0x9E3779B97F4A7C15
    for p in parts {
        h ^= p &+ 0x9E3779B97F4A7C15 &+ (h << 6) &+ (h >> 2)
    }
    var s = SplitMix64(seed: h)
    return s.nextUInt64()
}

/// Stable (non-random) hash for strings, used to derive per-item seeds.
func auaStableHash(_ s: String) -> UInt64 {
    var h: UInt64 = 0xcbf29ce484222325
    for b in s.utf8 {
        h ^= UInt64(b)
        h = h &* 0x100000001b3
    }
    return h
}
