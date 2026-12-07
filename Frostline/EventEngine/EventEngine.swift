import Foundation

struct EventOption: Codable, Equatable {
    var label: String
    var hours: Int
    var require: String?
    var cost: [String: Int]
    var reward: [String: Int]
    var warmth: Int
    var energy: Int
    var clues: Int
    var flag: String?
}

struct StoryEvent: Codable, Equatable, Identifiable {
    var id: String
    var title: String
    var body: String
    var terrain: [String]
    var needsFlag: String?
    var art: String
    var choices: [EventOption]
}

enum EventEngine {
    static func load(bundle: Bundle = .main) throws -> [StoryEvent] {
        guard let url = bundle.url(forResource: "events", withExtension: "json") else {
            throw RuleError("Event archive unavailable")
        }
        return try JSONDecoder().decode([StoryEvent].self, from: Data(contentsOf: url))
    }
    static func draw(_ g: inout Expedition, from events: [StoryEvent]) {
        guard g.pending == nil, g.decisions % 4 == 0 else { return }
        let eligible = events.filter {
            !g.seenEvents.contains($0.id) && ($0.terrain.isEmpty || $0.terrain.contains(g.site.kind.rawValue))
                && ($0.needsFlag.map { g.flags.contains($0) } ?? true)
        }
        guard !eligible.isEmpty else { return }
        let event = eligible[g.random.index(eligible.count)]
        g.pending = event.id
        g.seenEvents.append(event.id)
    }
    static func resolve(_ option: EventOption, _ g: inout Expedition) throws {
        if let key = option.require, let item = Item(rawValue: key), !InventorySystem.has(item, g) {
            throw RuleError("Requires equipment · " + key)
        }
        for (key, n) in option.cost { if let item = Item(rawValue: key) { try InventorySystem.add(item, -n, to: &g) } }
        for (key, n) in option.reward { if let item = Item(rawValue: key) { try InventorySystem.add(item, n, to: &g) } }
        g.vitals.warmth += Double(option.warmth)
        g.vitals.energy += Double(option.energy)
        g.stats.clues += option.clues
        if let flag = option.flag { g.flags.insert(flag) }
        g.pending = nil
    }
}
