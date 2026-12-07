import Foundation

struct SeededRandom: Codable, Equatable {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }

    mutating func index(_ count: Int) -> Int { Int(next() % UInt64(max(1, count))) }
}

extension Comparable {
    func limited(_ low: Self, _ high: Self) -> Self { min(high, max(low, self)) }
}
