import Foundation

enum Measure: String {
    case steps, finds, clues, camps, fires, rests, surveys, meals, crafts, days, visited, gear, water, repair
    func value(_ g: Expedition) -> Int {
        switch self {
        case .steps: return g.stats.steps
        case .finds: return g.stats.finds
        case .clues: return g.stats.clues
        case .camps: return g.stats.camps
        case .fires: return g.stats.fires
        case .rests: return g.stats.rests
        case .surveys: return g.stats.surveys
        case .meals: return g.stats.meals
        case .crafts: return g.stats.crafts
        case .days: return g.day - 1
        case .visited: return g.visited
        case .gear: return g.pack[.shoes, default: 0]
        case .water: return g.pack[.water, default: 0]
        case .repair: return g.stats.crafted["Mend parka", default: 0]
        }
    }
}

struct Trial: Identifiable {
    let id: String, goal: String, metric: Measure, target: Int, difficulty: Difficulty, bonus: Item, amount: Int
    static let all: [Trial] = [
        .init(
            id: "First embers", goal: "Light two campfires.", metric: .fires, target: 2, difficulty: .explorer, bonus: .wood,
            amount: 2),
        .init(
            id: "White traverse", goal: "Travel across twelve grid edges.", metric: .steps, target: 12, difficulty: .survivor,
            bonus: .shoes, amount: 1),
        .init(
            id: "Canvas town", goal: "Build three shelter stages.", metric: .camps, target: 3, difficulty: .explorer,
            bonus: .cloth, amount: 4),
        .init(
            id: "Signal hunter", goal: "Recover four expedition clues.", metric: .clues, target: 4, difficulty: .survivor,
            bonus: .lens, amount: 1),
        .init(
            id: "The quartermaster", goal: "Complete six supply searches.", metric: .finds, target: 6, difficulty: .survivor,
            bonus: .frame, amount: 1),
        .init(
            id: "Five sunrises", goal: "Survive five midnight crossings.", metric: .days, target: 5, difficulty: .explorer,
            bonus: .blanket, amount: 1),
        .init(
            id: "Fresh tracks", goal: "Visit ten different sites.", metric: .visited, target: 10, difficulty: .extreme,
            bonus: .pole, amount: 1),
        .init(
            id: "Field kitchen", goal: "Eat three cooked meals.", metric: .meals, target: 3, difficulty: .explorer, bonus: .pot,
            amount: 1),
        .init(
            id: "Atlas maker", goal: "Survey four times from the field.", metric: .surveys, target: 4, difficulty: .survivor,
            bonus: .goggles, amount: 1),
        .init(
            id: "The outfitter", goal: "Complete five workshop recipes.", metric: .crafts, target: 5, difficulty: .explorer,
            bonus: .parts, amount: 4),
        .init(
            id: "Quiet nights", goal: "Rest in four shifts.", metric: .rests, target: 4, difficulty: .extreme, bonus: .bedroll,
            amount: 1),
        .init(
            id: "Walk on snow", goal: "Craft a pair of snowshoes.", metric: .gear, target: 1, difficulty: .survivor,
            bonus: .twigs, amount: 3),
        .init(
            id: "Water carrier", goal: "Carry ten units of water.", metric: .water, target: 10, difficulty: .explorer,
            bonus: .bottle, amount: 1),
        .init(
            id: "Winter tailor", goal: "Mend your parka twice.", metric: .repair, target: 2, difficulty: .extreme, bonus: .cloth,
            amount: 3),
        .init(
            id: "Long watch", goal: "Survive eight midnight crossings.", metric: .days, target: 8, difficulty: .survivor,
            bonus: .pot, amount: 1),
    ]
}

struct Record: Codable, Equatable, Identifiable {
    var id: UUID, mode: Mode, ending: String, days: Int, explored: Int, crafted: Int, hours: Int, seed: UInt64
}

struct Profile: Codable, Equatable {
    var name = "Explorer"
    var history: [Record] = []
    var badges: Set<String> = []
    var totalHours = 0, totalSites = 0, totalDays = 0
    var items: [String: Int] = [:]
    var totalSurveyed: Int?
    var playSeconds: Double?
    var best = 0
    var completed: Int { history.filter { $0.mode == .expedition && ProgressionSystem.rescues.contains($0.ending) }.count }
}

enum ProgressionSystem {
    static let rescues = [
        "First light", "The recovered archive", "Two on the ridge", "A signal through snow", "Shelter at dawn",
        "The high traverse",
    ]
    static let badges: [(String, String, Measure, Int, String)] = [
        ("Firekeeper", "Light your first campfire.", .fires, 1, "flame"),
        ("Cartographer", "Visit eight different sites.", .visited, 8, "map"),
        ("Field hand", "Complete four recipes.", .crafts, 4, "wrench.and.screwdriver"),
        ("Archivist", "Collect three expedition clues.", .clues, 3, "book"),
        ("Winter keeper", "Survive three full days.", .days, 3, "snowflake"),
        ("Shelterwright", "Build two shelter stages.", .camps, 2, "tent"),
        ("Trail cook", "Eat a cooked meal.", .meals, 1, "fork.knife"),
        ("Long stride", "Make twenty crossings.", .steps, 20, "figure.walk"),
    ]
    static func record(_ g: Expedition, before: Expedition?, profile p: inout Profile) {
        p.totalHours += g.time - (before?.time ?? g.time)
        p.totalSurveyed = (p.totalSurveyed ?? 0) + g.known - (before?.known ?? 0)
        p.totalSites += g.visited - (before?.visited ?? 0)
        p.totalDays += g.day - (before?.day ?? 1)
        p.best = max(p.best, g.day - 1)
        for (key, n) in g.stats.crafted { p.items[key, default: 0] += n - (before?.stats.crafted[key] ?? 0) }
        for (key, _, metric, n, _) in badges where metric.value(g) >= n { p.badges.insert(key) }
        if let end = g.ending, !p.history.contains(where: { $0.id == g.id }) {
            p.history.append(
                Record(
                    id: g.id, mode: g.mode, ending: end, days: g.day - 1, explored: g.visited, crafted: g.stats.crafts,
                    hours: g.time - 6, seed: g.seed))
        }
    }
}
