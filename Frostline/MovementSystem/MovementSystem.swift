import Foundation

enum MovementSystem {
    static func hours(to cell: Int, in g: Expedition) -> Int {
        guard g.tiles.indices.contains(cell) else { return 0 }
        let kind = g.tiles[cell].kind
        let equipment = (InventorySystem.has(.shoes, g) ? 1 : 0) + (kind == .pass && InventorySystem.has(.pole, g) ? 1 : 0)
        return max(1, kind.cost + g.wind.level / 3 + (g.vitals.energy < 30 ? 1 : 0) + (g.vitals.warmth < 30 ? 1 : 0) - equipment)
    }
    static func reveal(_ g: inout Expedition, radius: Int) {
        for i in g.tiles.indices where WorldGenerator.distance(g.position, i) <= radius { g.tiles[i].revealed = true }
    }
}
