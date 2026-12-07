import Foundation

enum SurvivalEngine {
    static func start(seed: UInt64, mode: Mode, difficulty: Difficulty, trial: Trial? = nil) -> Expedition {
        var rng = SeededRandom(state: seed)
        let (world, goal) = WorldGenerator.generate(&rng)
        let d = trial?.difficulty ?? difficulty
        var supplies: [Item: Int] = [
            .wood: 3, .twigs: 4, .stone: 2, .cloth: 3, .rope: 2, .food: 6 - d.level, .water: 6 - d.level, .medicine: 2, .parts: 2,
            .tools: 1, .clothing: 1,
        ]
        if let t = trial { supplies[t.bonus, default: 0] += t.amount }
        let weather = WeatherTrack(current: Weather.allCases[d.level], random: SeededRandom(state: rng.next()))
        var g = Expedition(
            seed: seed, random: rng, mode: mode, difficulty: d, challenge: trial?.id, tiles: world,
            position: WorldGenerator.start, rescue: goal, weather: weather, pack: supplies)
        g.vitals.clothing -= Double(d.level * 12)
        let objective: String
        switch mode {
        case .expedition: objective = "The radio is silent. The rescue station lies northeast."
        case .endless: objective = "Keep your camp supplied and survive as winter deepens."
        case .challenges: objective = trial?.goal ?? "Complete the field assignment."
        }
        g.log("First light at basecamp", objective)
        return g
    }

    static func duration(_ action: Action, in g: Expedition, events: [StoryEvent]) -> Int {
        let strain = (g.vitals.energy < 30 || g.vitals.warmth < 30) ? 1 : 0
        switch action {
        case .travel(let i): return MovementSystem.hours(to: i, in: g)
        case .survey, .search, .forage, .investigate: return 2 + strain
        case .gather: return 1 + strain
        case .rest: return 4
        case .craft(let name): return (CraftingSystem.recipes.first { $0.id == name }?.hours ?? 1) + strain
        case .event(let index):
            guard let e = events.first(where: { $0.id == g.pending }), e.choices.indices.contains(index) else { return 0 }
            return e.choices[index].hours
        case .withdraw, .discard: return 0
        default: return 1
        }
    }

    static func perform(_ action: Action, in original: Expedition, events: [StoryEvent]) throws -> Expedition {
        guard original.ending == nil else { throw RuleError("Expedition has ended") }
        var g = original
        if g.pending != nil {
            switch action {
            case .event, .withdraw: break
            default: throw RuleError("Resolve the field encounter first")
            }
        }
        let hours = duration(action, in: g, events: events)
        var title = ""
        var outside = false
        switch action {
        case .travel(let i):
            guard WorldGenerator.neighbors(g.position).contains(i) else { throw RuleError("Choose an adjacent sector") }
            g.trail = Array(((g.trail ?? [g.position]) + [i]).suffix(64))
            g.position = i
            g.tiles[i].visited = true
            g.stats.steps += 1
            MovementSystem.reveal(&g, radius: g.wind.level >= 4 ? 0 : 1)
            outside = true
            title = "Crossing · " + WorldGenerator.grid(i)
        case .survey:
            var range = 2 + (InventorySystem.has(.lens, g) ? 1 : 0) + (InventorySystem.has(.torch, g) ? 1 : 0)
            if g.wind.level >= 3 && !InventorySystem.has(.goggles, g) { range -= 1 }
            MovementSystem.reveal(&g, radius: range)
            g.stats.surveys += 1
            outside = true
            title = "Survey completed"
        case .gather, .search:
            guard g.site.stock > 0 else { throw RuleError("Site depleted. Explore another sector.") }
            let search = action == .search
            let pool = search ? [.food, .water] + g.site.kind.supplies : g.site.kind.supplies
            let i = pool[g.random.index(pool.count)]
            var n = search ? 2 : 1
            if !search && g.vitals.tools >= 35 && InventorySystem.has(.tools, g) { n += 1 }
            if !search && g.site.kind == .forest && InventorySystem.has(.axe, g) { n += 1 }
            if g.vitals.warmth < 25 { n = max(1, n - 1) }
            try InventorySystem.add(i, n, to: &g)
            g.tiles[g.position].stock -= 1
            g.vitals.tools -= search ? 1 : 5
            g.stats.finds += 1
            outside = true
            title = search ? "Supplies recovered" : "Materials gathered"
        case .forage, .drawWater:
            let food = action == .forage
            let places: [Terrain] = food ? [.forest, .valley, .plain] : [.valley, .lake]
            guard places.contains(g.site.kind) else { throw RuleError("Choose a suitable gathering site") }
            guard g.site.stock > 0 else { throw RuleError("Site depleted. Explore another sector.") }
            try InventorySystem.add(food ? .food : .water, g.vitals.warmth < 25 ? 1 : 2, to: &g)
            g.tiles[g.position].stock -= 1
            g.stats.finds += 1
            outside = true
            title = food ? "Foraged provisions" : "Water collected"
        case .rest:
            g.stats.rests += 1
            title = "Rested at camp"
        case .eat, .consume:
            let meal: Bool
            if case .consume(let item) = action {
                guard item == .food || item == .meal else { throw RuleError("Select edible provisions") }
                meal = item == .meal
            } else {
                meal = InventorySystem.has(.meal, g)
            }
            try InventorySystem.add(meal ? .meal : .food, -1, to: &g)
            g.vitals.fullness += meal ? 52 : 33
            g.vitals.warmth += meal ? 12 : 3
            if meal { g.stats.meals += 1 }
            title = meal ? "A hot meal" : "Ate a ration"
        case .drink:
            try InventorySystem.add(.water, -1, to: &g)
            g.vitals.hydration += 42
            title = "Drank water"
        case .treat:
            try InventorySystem.add(.medicine, -1, to: &g)
            g.vitals.health += 32
            title = "Used medical supplies"
        case .cook, .craft:
            let name: String
            if case .craft(let key) = action { name = key } else { name = "Trail meal" }
            guard let recipe = CraftingSystem.recipes.first(where: { $0.id == name }) else { throw RuleError("Unknown recipe") }
            try CraftingSystem.apply(recipe, &g)
            title = name
        case .melt:
            let lit = g.camp.burning(g.time)
            if !lit { try InventorySystem.add(.twigs, -1, to: &g) }
            try InventorySystem.add(.water, InventorySystem.has(.bottle, g) ? 2 : 1, to: &g)
            title = "Melted snow"
        case .investigate:
            guard g.site.kind.landmark, !g.site.investigated else { throw RuleError("Find an unexamined landmark") }
            g.tiles[g.position].investigated = true
            g.stats.clues += 1
            title = "Expedition trace found"
        case .event(let i):
            guard let e = events.first(where: { $0.id == g.pending }), e.choices.indices.contains(i) else {
                throw RuleError("Encounter unavailable")
            }
            try EventEngine.resolve(e.choices[i], &g)
            title = e.title + " · " + e.choices[i].label
        case .discard(let item):
            guard item != .frame || g.weight - item.mass <= 24 || g.pack[.frame, default: 0] > 1 else {
                throw RuleError("Reduce pack weight first")
            }
            try InventorySystem.add(item, -1, to: &g)
            title = "Unpacked · " + item.rawValue
        case .repair:
            try InventorySystem.add(.kit, -1, to: &g)
            g.vitals.tools += 40
            g.vitals.clothing += 30
            title = "Equipment repaired"
        case .withdraw:
            g.ending = "Returned to base"
            g.pending = nil
            title = "Expedition closed"
        }
        g.vitals.normalize()
        TimeSystem.advance(&g, hours: hours, resting: action == .rest, outside: outside)
        if g.ending == nil {
            if g.mode == .expedition && g.position == g.rescue {
                if g.flags.contains("companion") {
                    g.ending = "Two on the ridge"
                } else if InventorySystem.has(.beacon, g) {
                    g.ending = "A signal through snow"
                } else if g.stats.clues >= 3 {
                    g.ending = "The recovered archive"
                } else if g.vitals.health < 45 {
                    g.ending = "Shelter at dawn"
                } else if [.pass, .cave].allSatisfy({ kind in g.tiles.contains(where: { $0.visited && $0.kind == kind }) }) {
                    g.ending = "The high traverse"
                } else {
                    g.ending = "First light"
                }
            } else if let t = Trial.all.first(where: { $0.id == g.challenge }), t.metric.value(g) >= t.target {
                g.ending = "Challenge complete"
            }
        }
        if g.stats.clues >= 2 { g.tiles[g.rescue].revealed = true }
        let delta = summary(before: original, after: g)
        g.log(title, delta)
        switch action {
        case .event, .discard, .withdraw: break
        default:
            g.decisions += 1
            if g.ending == nil { EventEngine.draw(&g, from: events) }
        }
        return g
    }

    static func summary(before a: Expedition, after b: Expedition) -> String {
        var parts = ["\(b.time-a.time) h"]
        for item in Item.allCases {
            let n = b.pack[item, default: 0] - a.pack[item, default: 0]
            if n != 0 { parts.append(String(format: "%+d", n) + " " + item.rawValue) }
        }
        for (name, k) in [
            ("Heat", \Vitals.warmth), ("Health", \.health), ("Energy", \.energy), ("Satiety", \.fullness),
            ("Hydration", \.hydration), ("Clothing", \.clothing), ("Tools", \.tools),
        ] {
            let diff = Int(b.vitals[keyPath: k].rounded()) - Int(a.vitals[keyPath: k].rounded())
            if diff != 0 { parts.append(name + " " + String(format: "%+d", diff)) }
        }
        if b.known > a.known { parts.append("+\(b.known-a.known) sectors") }
        if b.stats.clues > a.stats.clues { parts.append("+\(b.stats.clues-a.stats.clues) clues") }
        if a.wind != b.wind { parts.append(b.wind.rawValue) }
        return parts.joined(separator: " · ")
    }
}
