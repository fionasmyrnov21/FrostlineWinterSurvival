import Foundation

enum Terrain: String, CaseIterable, Codable {
    case forest = "Snow forest"
    case pass = "Mountain pass"
    case lake = "Frozen lake"
    case valley = "River valley"
    case plain = "Open tundra"
    case cave = "Ice cave"
    case camp = "Abandoned camp"
    case station = "Research station"
    case ruins = "Ruined settlement"
    case rescue = "Rescue station"
    var cost: Int {
        switch self {
        case .pass, .cave: return 3
        case .forest, .valley, .ruins: return 2
        default: return 1
        }
    }
    var supplies: [Item] {
        switch self {
        case .forest: return [.wood, .twigs, .food]
        case .valley, .lake: return [.water, .food, .stone]
        case .cave, .pass: return [.stone, .parts, .twigs]
        case .camp, .station, .ruins, .rescue: return [.cloth, .parts, .rope, .medicine, .food]
        case .plain: return [.twigs, .stone, .food]
        }
    }
    var exposure: Double {
        switch self {
        case .forest: return -0.5
        case .cave: return -0.7
        case .pass: return 0.9
        case .lake: return 0.65
        case .plain: return 0.45
        case .valley: return 0.15
        case .camp: return -0.15
        case .station, .rescue: return -0.55
        case .ruins: return -0.2
        }
    }
    var hazard: String {
        switch self {
        case .forest: return "Trees reduce wind exposure."
        case .pass: return "Exposed ridges drain extra energy."
        case .lake: return "Wind over open ice accelerates heat loss."
        case .valley: return "Wet banks increase clothing wear."
        case .plain: return "Open ground offers little wind protection."
        case .cave: return "Rock walls shelter resting travellers."
        case .camp: return "Old canvas offers light wind cover."
        case .station: return "Station walls shelter the approach."
        case .rescue: return "The relay is sheltered from the wind."
        case .ruins: return "Broken walls provide partial cover."
        }
    }
    var plate: String {
        switch self {
        case .camp: return "camp"
        case .station, .rescue, .ruins: return "station"
        case .forest, .lake, .valley: return "river"
        case .pass, .cave: return "pass"
        case .plain: return "range"
        }
    }
    var landmark: Bool { [.camp, .station, .ruins, .cave, .rescue].contains(self) }
}

struct Tile: Equatable, Codable {
    var kind: Terrain
    var revealed = false, visited = false, investigated = false
    var stock = 4
}

enum WorldGenerator {
    static let side = 8, start = 49
    static func neighbors(_ index: Int) -> [Int] {
        let x = index % side
        let y = index / side
        return [(x + 1, y), (x, y - 1), (x - 1, y), (x, y + 1)].filter { (0..<side).contains($0.0) && (0..<side).contains($0.1) }
            .map { $0.1 * side + $0.0 }
    }
    static func distance(_ a: Int, _ b: Int) -> Int { abs(a % side - b % side) + abs(a / side - b / side) }
    static func grid(_ id: Int) -> String { "\(Array("ABCDEFGH")[id%side])\(id/side+1)" }

    static func generate(_ rng: inout SeededRandom) -> ([Tile], Int) {
        let types: [Terrain] = [.forest, .forest, .pass, .lake, .valley, .plain, .plain, .cave, .ruins, .camp, .station]
        var tiles = (0..<64).map { _ in Tile(kind: types[rng.index(types.count)], stock: 3 + rng.index(4)) }
        let goal = (5 + rng.index(3)) + 8 * rng.index(2)
        for (i, t) in [
            (start, Terrain.camp), (start - 8, .forest), (start + 1, .valley), (start - 1, .plain), (start + 8, .lake),
            (19, .station), (29, .ruins), (13, .pass), (35, .cave), (goal, .rescue),
        ] { tiles[i].kind = t }
        for i in tiles.indices { tiles[i].revealed = distance(start, i) <= 3 }
        tiles[start].visited = true
        return (tiles, goal)
    }
}
