import Foundation

struct Recipe: Identifiable {
    var id: String
    var group: String
    var hours: Int
    var materials: [Item: Int]
    var output: Item?
    var effect: String
    init(_ id: String, _ group: String, _ hours: Int, _ materials: [Item: Int], _ output: Item?, _ effect: String) {
        self.id = id
        self.group = group
        self.hours = hours
        self.materials = materials
        self.output = output
        self.effect = effect
    }
}

enum CraftingSystem {
    static let recipes = [
        Recipe("Campfire", "Shelter", 1, [.wood: 1, .twigs: 1], nil, "Provides eight hours of warmth at this site."),
        Recipe("Windbreak", "Shelter", 2, [.twigs: 2, .cloth: 1], nil, "Creates a basic shelter at this site."),
        Recipe("Insulated tent", "Shelter", 3, [.wood: 2, .cloth: 2, .rope: 1], nil, "Upgrades a windbreak for warmer rest."),
        Recipe("Snow lodge", "Shelter", 4, [.wood: 3, .stone: 2, .rope: 1], nil, "Upgrades an insulated tent to maximum cover."),
        Recipe("Pitch torch", "Tools", 1, [.twigs: 1, .cloth: 1], .torch, "Reveals more terrain during a survey."),
        Recipe(
            "Field tools", "Tools", 2, [.stone: 2, .twigs: 1, .rope: 1], .tools, "Restores tool condition and improves gathering."
        ),
        Recipe("Water flask", "Equipment", 1, [.parts: 1, .cloth: 1], .bottle, "Doubles water obtained from melting snow."),
        Recipe("Repair kit", "Equipment", 1, [.parts: 1, .cloth: 1], .kit, "Use in camp to restore tools and clothing."),
        Recipe("Snowshoes", "Equipment", 3, [.twigs: 3, .rope: 1, .cloth: 1], .shoes, "Cuts travel time across snow."),
        Recipe("Trail meal", "Provisions", 1, [.food: 1, .water: 1], .meal, "Restores more fullness than a ration."),
        Recipe("Pack frame", "Equipment", 2, [.wood: 2, .rope: 1], .frame, "Raises carrying capacity to 34 kg."),
        Recipe("Wool lining", "Equipment", 2, [.cloth: 2, .rope: 1], .blanket, "Slows heat loss while travelling."),
        Recipe("Survey scope", "Tools", 2, [.parts: 2, .rope: 1], .lens, "Extends the reach of a survey."),
        Recipe("Cookpot", "Tools", 2, [.parts: 2, .stone: 1], .pot, "Allows cooking away from a campfire."),
        Recipe("Wood axe", "Tools", 2, [.stone: 2, .wood: 1, .rope: 1], .axe, "Collects extra material at wooded sites."),
        Recipe("Walking pole", "Tools", 1, [.twigs: 2, .cloth: 1], .pole, "Shortens mountain crossings."),
        Recipe("Snow goggles", "Equipment", 2, [.parts: 1, .cloth: 2], .goggles, "Preserves survey visibility in storms."),
        Recipe("Bedroll", "Equipment", 2, [.cloth: 2, .twigs: 1], .bedroll, "Improves energy recovery during rest."),
        Recipe("Radio beacon", "Tools", 3, [.parts: 3, .rope: 1], .beacon, "Establishes a second rescue signal."),
        Recipe("Route chart", "Tools", 2, [.cloth: 1, .parts: 1], .map, "Reveals the bearing of the rescue station."),
        Recipe("Braided cord", "Equipment", 1, [.twigs: 3], .rope, "Twists branches into one length of rope."),
        Recipe("Field dressing", "Provisions", 1, [.cloth: 2], .medicine, "Creates one pack of medical supplies."),
        Recipe("Mend parka", "Equipment", 1, [.cloth: 1], nil, "Restores 35 points of clothing condition."),
        Recipe("Refit tools", "Tools", 1, [.stone: 1, .parts: 1], nil, "Restores 50 points of tool condition."),
    ]
    static func reason(_ r: Recipe, _ g: Expedition) -> String? {
        if let m = Item.allCases.first(where: { g.pack[$0, default: 0] < r.materials[$0, default: 0] }) {
            return "Missing supplies · " + m.rawValue
        }
        if r.id == "Windbreak" && g.camp.level > 0 { return "Shelter already built" }
        if r.id == "Insulated tent" && g.camp.level != 1 { return "Requires a windbreak" }
        if r.id == "Snow lodge" && g.camp.level != 2 { return "Requires an insulated tent" }
        if r.output == .meal && !g.camp.burning(g.time) && !InventorySystem.has(.pot, g) { return "Requires fire or a cookpot" }
        if r.output == .frame && InventorySystem.has(.frame, g) { return "Already equipped" }
        return nil
    }
    static func apply(_ r: Recipe, _ g: inout Expedition) throws {
        if let reason = reason(r, g) { throw RuleError(reason) }
        for (i, n) in r.materials { try InventorySystem.add(i, -n, to: &g) }
        if let i = r.output { try InventorySystem.add(i, 1, to: &g) }
        switch r.id {
        case "Campfire":
            g.camps[g.position, default: Camp()].fireUntil = max(g.time, g.camp.fireUntil) + 8
            g.stats.fires += 1
        case "Windbreak", "Insulated tent", "Snow lodge":
            g.camps[g.position, default: Camp()].level += 1
            g.stats.camps += 1
        case "Mend parka": g.vitals.clothing += 35
        case "Refit tools", "Field tools": g.vitals.tools += 50
        case "Route chart": g.tiles[g.rescue].revealed = true
        default: break
        }
        g.stats.crafted[r.id, default: 0] += 1
    }
}
