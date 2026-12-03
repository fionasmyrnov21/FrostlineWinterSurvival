import Foundation

enum Item: String, CaseIterable, Codable {
    case wood = "Firewood"
    case twigs = "Branches"
    case stone = "Stone"
    case cloth = "Canvas"
    case rope = "Rope"
    case food = "Rations"
    case water = "Water"
    case medicine = "Medical supplies"
    case parts = "Gear parts"
    case tools = "Field tools"
    case clothing = "Parka"
    case torch = "Pitch torch"
    case bottle = "Water flask"
    case kit = "Repair kit"
    case shoes = "Snowshoes"
    case meal = "Hot meal"
    case frame = "Pack frame"
    case blanket = "Wool lining"
    case lens = "Survey scope"
    case pot = "Cookpot"
    case axe = "Wood axe"
    case pole = "Walking pole"
    case goggles = "Snow goggles"
    case bedroll = "Bedroll"
    case beacon = "Radio beacon"
    case map = "Route chart"
    var mass: Double {
        switch self {
        case .stone, .wood: return 0.8
        case .tools, .clothing, .axe, .pot: return 1.2
        case .water, .meal: return 0.5
        default: return 0.25
        }
    }
    var symbol: String {
        switch self {
        case .wood, .twigs, .axe: return "leaf"
        case .stone, .parts: return "hexagon"
        case .cloth, .clothing, .blanket, .bedroll: return "square.3.layers.3d"
        case .rope: return "link"
        case .water, .bottle: return "drop"
        case .food, .meal, .pot: return "fork.knife"
        case .medicine, .kit: return "cross.case"
        case .tools: return "wrench.and.screwdriver"
        case .torch: return "flame"
        case .shoes, .pole: return "figure.walk"
        case .frame: return "backpack"
        case .lens, .goggles: return "binoculars"
        case .beacon: return "antenna.radiowaves.left.and.right"
        case .map: return "map"
        }
    }
}

enum InventorySystem {
    static func weight(_ pack: [Item: Int]) -> Double { pack.reduce(0) { $0 + $1.key.mass * Double($1.value) } }
    static func add(_ item: Item, _ amount: Int, to g: inout Expedition) throws {
        let newCount = g.pack[item, default: 0] + amount
        guard newCount >= 0 else { throw RuleError("Missing supplies") }
        guard amount <= 0 || g.weight + Double(amount) * item.mass <= g.capacity + 0.001 else { throw RuleError("Pack is full") }
        g.pack[item] = newCount == 0 ? nil : newCount
    }
    static func has(_ item: Item, _ g: Expedition) -> Bool { g.pack[item, default: 0] > 0 }
}
