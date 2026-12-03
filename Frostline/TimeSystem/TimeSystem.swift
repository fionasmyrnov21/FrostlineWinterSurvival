import Foundation

enum TimeSystem {
    static func advance(_ g: inout Expedition, hours: Int, resting: Bool, outside: Bool) {
        for _ in 0..<hours {
            let difficulty = [0.8, 1.0, 1.22][g.difficulty.level]
            let shelter = outside ? 0 : ShelterSystem.protection(g)
            let heatLoss =
                (InventorySystem.has(.clothing, g) ? 0.6 : 2.3) + g.site.kind.exposure + Double(-g.temperature) / 18
                + (100 - g.vitals.clothing) / 70
            let insulation = InventorySystem.has(.blanket, g) ? 0.9 : 0
            g.vitals.warmth += shelter + insulation - heatLoss * difficulty
            g.vitals.fullness -= (1.45 + Double(g.wind.level) * 0.07) * difficulty
            g.vitals.hydration -= 2.0 * difficulty
            g.vitals.energy +=
                resting
                ? (8 + shelter + (InventorySystem.has(.bedroll, g) ? 3 : 0))
                : -(1.6 + (outside && g.site.kind == .pass ? 0.8 : 0)) * difficulty
            g.vitals.clothing -= outside ? 0.34 + (g.site.kind == .valley ? 0.15 : 0) + Double(g.wind.level) * 0.09 : 0.12
            if resting && g.vitals.fullness > 28 && g.vitals.hydration > 28 && g.vitals.warmth > 28 { g.vitals.health += 1.5 }
            for value in [g.vitals.warmth, g.vitals.fullness, g.vitals.hydration, g.vitals.energy] where value < 18 {
                g.vitals.health -= value < 4 ? 3.2 : 1.0
            }
            g.vitals.normalize()
            WeatherSystem.advance(&g)
            if g.hour == 0 && g.day.isMultiple(of: 3) {
                for i in g.tiles.indices where [.forest, .valley, .lake, .plain].contains(g.tiles[i].kind) {
                    g.tiles[i].stock = min(6, g.tiles[i].stock + 1)
                }
            }
            if g.vitals.health <= 0 {
                g.ending = "The last bivouac"
                break
            }
            if g.mode == .expedition && g.day > 30 {
                g.ending = "The silent frequency"
                break
            }
        }
    }
}
