import XCTest

@testable import Frostline

final class ChallengeTests: XCTestCase {
    let events = (try? EventEngine.load()) ?? []

    func testEveryAssignmentHasAPlayableCompletion() throws {
        for trial in Trial.all {
            var g = SurvivalEngine.start(seed: 713, mode: .challenges, difficulty: trial.difficulty, trial: trial)
            for _ in 0..<160 where g.ending == nil {
                let action = try decision(trial, g)
                g = try SurvivalEngine.perform(action, in: g, events: events)
            }
            XCTAssertEqual(g.ending, "Challenge complete", trial.id)
        }
    }

    private func decision(_ trial: Trial, _ g: Expedition) throws -> Action {
        if g.pending != nil { return .event(1) }
        if g.vitals.hydration < 45 && InventorySystem.has(.water, g) { return .drink }
        if g.vitals.fullness < 43 && InventorySystem.has(.food, g) { return .consume(.food) }
        switch trial.metric {
        case .fires: return .craft("Campfire")
        case .steps: return .travel(g.position == WorldGenerator.start ? g.position + 1 : WorldGenerator.start)
        case .camps:
            if g.camp.level == 2 { return .travel(g.position - 8) }
            return .craft(g.camp.level == 0 ? "Windbreak" : "Insulated tent")
        case .clues:
            if g.site.kind.landmark && !g.site.investigated { return .investigate }
            return try toward(g) { g.tiles[$0].kind.landmark && !g.tiles[$0].investigated }
        case .finds:
            if g.weight > 21 { return .discard(.wood) }
            if g.site.stock > 0 { return .search }
            return try toward(g) { g.tiles[$0].stock > 0 }
        case .days:
            if g.position != WorldGenerator.start + 1 { return .travel(WorldGenerator.start + 1) }
            if g.camp.level < 2 { return .craft(g.camp.level == 0 ? "Windbreak" : "Insulated tent") }
            if g.vitals.hydration < 50 && g.pack[.water, default: 0] == 0 { return .drawWater }
            if g.vitals.fullness < 50 && g.pack[.food, default: 0] == 0 { return .forage }
            if g.vitals.warmth < 42 && !g.camp.burning(g.time) && InventorySystem.has(.wood, g) && InventorySystem.has(.twigs, g)
            {
                return .craft("Campfire")
            }
            return .rest
        case .visited: return try toward(g) { !g.tiles[$0].visited }
        case .meals: return InventorySystem.has(.meal, g) ? .consume(.meal) : .cook
        case .surveys: return .survey
        case .crafts:
            let jobs = ["Campfire", "Windbreak", "Water flask", "Mend parka", "Field tools"]
            return .craft(jobs[g.stats.crafts])
        case .rests: return .rest
        case .gear: return .craft("Snowshoes")
        case .water:
            if g.position != WorldGenerator.start + 1 { return .travel(WorldGenerator.start + 1) }
            return .drawWater
        case .repair: return .craft("Mend parka")
        }
    }

    private func toward(_ g: Expedition, where condition: (Int) -> Bool) throws -> Action {
        var queue = WorldGenerator.neighbors(g.position).map { ($0, $0) }
        var seen: Set<Int> = [g.position]
        var cursor = 0
        while cursor < queue.count {
            let (cell, first) = queue[cursor]
            cursor += 1
            if !seen.insert(cell).inserted { continue }
            if condition(cell) { return .travel(first) }
            for n in WorldGenerator.neighbors(cell) where !seen.contains(n) { queue.append((n, first)) }
        }
        throw RuleError("Unreachable trial objective")
    }
}
