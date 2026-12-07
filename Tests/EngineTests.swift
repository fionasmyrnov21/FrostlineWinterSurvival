import UIKit
import XCTest

@testable import Frostline

final class EngineTests: XCTestCase {
    let events = (try? EventEngine.load()) ?? []
    func start(_ seed: UInt64 = 827, _ d: Difficulty = .explorer) -> Expedition {
        SurvivalEngine.start(seed: seed, mode: .expedition, difficulty: d)
    }
    func step(_ a: Action, _ g: Expedition) throws -> Expedition { try SurvivalEngine.perform(a, in: g, events: events) }
    func temporary() -> PersistenceService {
        PersistenceService(root: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
    }
    func testTimeAndMidnight() throws {
        var g = start()
        g.time = 23
        g = try step(.rest, g)
        XCTAssertEqual(g.day, 2)
        XCTAssertEqual(g.hour, 3)
    }
    func testExposureFatigueAndRecovery() throws {
        var g = start(50, .extreme)
        g.vitals.warmth = 12
        g.vitals.energy = 18
        g.vitals.hydration = 5
        let n = MovementSystem.hours(to: g.position - 8, in: g)
        let next = try step(.travel(g.position - 8), g)
        XCTAssertLessThan(next.vitals.health, g.vitals.health)
        XCTAssertLessThan(next.vitals.warmth, g.vitals.warmth)
        XCTAssertGreaterThan(n, 2)
        XCTAssertGreaterThan(try step(.drink, next).vitals.hydration, next.vitals.hydration)
    }
    func testWorldAndStationReachability() {
        for seed in 0..<90 {
            let g = start(UInt64(seed))
            let copy = start(UInt64(seed))
            XCTAssertEqual(g.tiles, copy.tiles)
            XCTAssertEqual(g.random, copy.random)
            var seen: Set<Int> = [g.position]
            var queue = [g.position]
            while let n = queue.popLast() {
                for i in WorldGenerator.neighbors(n) where seen.insert(i).inserted { queue.append(i) }
            }
            XCTAssertEqual(seen.count, 64)
            XCTAssertTrue(seen.contains(g.rescue))
            XCTAssertEqual(g.tiles[g.rescue].kind, .rescue)
        }
        XCTAssertNotEqual(start(101).tiles, start(102).tiles)
    }
    func testForecastMatchesEveryHour() {
        for seed in 1...12 {
            var g = start(UInt64(seed), .extreme)
            let predicted = WeatherSystem.forecast(g, hours: 48)
            for (index, w) in predicted.enumerated() {
                if index > 0 {
                    let previous = g.wind
                    WeatherSystem.advance(&g)
                    XCTAssertLessThanOrEqual(abs(previous.level - g.wind.level), 1)
                }
                XCTAssertEqual(w.0, g.time)
                XCTAssertEqual(w.1, g.wind)
                XCTAssertEqual(w.2, g.temperature)
            }
        }
    }
    func testCraftConsumptionAndSiteProtection() throws {
        let g = start()
        let fire = try step(.craft("Campfire"), g)
        XCTAssertEqual(fire.pack[.wood], g.pack[.wood, default: 0] - 1)
        XCTAssertTrue(fire.camp.burning(fire.time))
        XCTAssertGreaterThan(fire.vitals.warmth, g.vitals.warmth)
        var empty = g
        empty.pack = [:]
        XCTAssertThrowsError(try step(.craft("Windbreak"), empty))
        XCTAssertEqual(empty.time, 6)
        var shelter = try step(.craft("Windbreak"), g)
        shelter = try step(.craft("Insulated tent"), shelter)
        XCTAssertEqual(shelter.camp.level, 2)
        XCTAssertThrowsError(try step(.craft("Windbreak"), shelter))
        XCTAssertEqual(Set(CraftingSystem.recipes.map(\.id)).count, 24)
    }
    func testWeightAndNonnegativeInventory() throws {
        var g = start()
        g.pack = [.wood: 30]
        XCTAssertThrowsError(try InventorySystem.add(.twigs, 1, to: &g))
        XCTAssertThrowsError(try InventorySystem.add(.wood, -31, to: &g))
        XCTAssertEqual(g.pack[.wood], 30)
        XCTAssertThrowsError(try step(.drink, g))
        XCTAssertEqual(g.time, 6)
    }
    func testEventsAreReplayableAndConditional() throws {
        XCTAssertEqual(Set(events.map(\.id)).count, 42)
        var g = start()
        g.decisions = 3
        let a = try step(.survey, g)
        let b = try step(.survey, g)
        XCTAssertEqual(a, b)
        XCTAssertNotNil(a.pending)
        XCTAssertThrowsError(try step(.rest, a))
        XCTAssertNil(try step(.event(1), a).pending)
        let ally = try XCTUnwrap(events.first { $0.choices.first?.flag == "companion" })
        g.pending = ally.id
        g.pack[.food] = nil
        XCTAssertThrowsError(try step(.event(0), g))
        g.pack[.food] = 1
        let rescued = try step(.event(0), g)
        XCTAssertTrue(rescued.flags.contains("companion"))
        XCTAssertNil(rescued.pack[.food])
    }
    func testArchiveRoundTripAndRecovery() throws {
        let disk = temporary()
        defer { try? FileManager.default.removeItem(at: disk.root) }
        var a = Archive(game: try step(.search, start()))
        try disk.write(a)
        XCTAssertEqual(disk.load().0, a)
        let backup = a
        a.game = try step(.rest, try XCTUnwrap(a.game))
        try disk.write(a)
        try Data([0, 5, 9]).write(to: disk.file)
        XCTAssertEqual(disk.load().0, backup)
        XCTAssertNotNil(disk.load().1)
        try disk.reset(Archive())
        XCTAssertNil(try disk.decode(disk.backup).game)
    }
    func testProfileAndPhotographPersistence() throws {
        let disk = temporary()
        let service = ProfileService(store: disk)
        defer { try? FileManager.default.removeItem(at: disk.root) }
        var a = Archive()
        a.profile.name = "Mira"
        a.profile.badges.insert("Cartographer")
        try disk.write(a)
        XCTAssertEqual(disk.load().0.profile, a.profile)
        let img = UIGraphicsImageRenderer(size: CGSize(width: 400, height: 250)).image { ctx in
            UIColor.blue.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 400, height: 250))
        }
        let selected = try service.read(try XCTUnwrap(img.pngData()))
        try service.save(selected, zoom: 1.6, offset: CGSize(width: 0.1, height: 0))
        XCTAssertEqual(service.load()?.cgImage?.width, 512)
        XCTAssertEqual(service.load()?.cgImage?.height, 512)
        try service.remove()
        XCTAssertNil(service.load())
        XCTAssertThrowsError(try service.read(Data([3, 5])))
    }
    func testModesDeadlinesAndEndings() throws {
        var g = start()
        g.time = 719
        XCTAssertEqual(try step(.rest, g).ending, "The silent frequency")
        g.mode = .endless
        XCTAssertNil(try step(.rest, g).ending)
        let trials = Trial.all
        XCTAssertEqual(Set(trials.map(\.id)).count, 15)
        var t = SurvivalEngine.start(seed: 29, mode: .challenges, difficulty: .survivor, trial: trials[0])
        t = try step(.craft("Campfire"), t)
        t = try step(.craft("Campfire"), t)
        XCTAssertEqual(t.ending, "Challenge complete")
        for (index, ending) in ProgressionSystem.rescues.enumerated() {
            var g = start()
            g.position = WorldGenerator.neighbors(g.rescue)[0]
            switch index {
            case 1: g.stats.clues = 3
            case 2: g.flags.insert("companion")
            case 3: g.pack[.beacon] = 1
            case 4: g.vitals.health = 30
            case 5:
                g.tiles[13].kind = .pass
                g.tiles[13].visited = true
                g.tiles[35].visited = true
            default: break
            }
            XCTAssertEqual(try step(.travel(g.rescue), g).ending, ending)
        }
    }
    func testEveryRecipeConsumesItsBillOfMaterials() throws {
        for recipe in CraftingSystem.recipes {
            var g = start()
            g.pack = recipe.materials
            g.camps[g.position] = Camp(
                level: recipe.id == "Snow lodge" ? 2 : recipe.id == "Insulated tent" ? 1 : 0, fireUntil: 15)
            let result = try step(.craft(recipe.id), g)
            XCTAssertEqual(result.stats.crafted[recipe.id], 1, recipe.id)
            XCTAssertEqual(result.time - g.time, recipe.hours, recipe.id)
            let expected: [Item: Int] = recipe.output.map { [$0: 1] } ?? [:]
            XCTAssertEqual(result.pack, expected, recipe.id)
        }
    }
    func testSelectedFoodAndTravelValidation() throws {
        var g = start()
        g.pack[.meal] = 1
        let r = try step(.consume(.food), g)
        XCTAssertEqual(r.pack[.meal], 1)
        XCTAssertEqual(r.pack[.food], g.pack[.food, default: 0] - 1)
        XCTAssertThrowsError(try step(.travel(-1), g))
        XCTAssertThrowsError(try step(.travel(64), g))
        XCTAssertThrowsError(try step(.travel(g.rescue), g))
    }
    func testLegacyLanguagePreferencePreservesOtherSettings() throws {
        let data = Data(#"{"volume":0.3,"intensity":0.2,"muted":true,"haptics":false,"reduced":true,"language":"System"}"#.utf8)
        let settings = try JSONDecoder().decode(Settings.self, from: data)
        XCTAssertEqual(settings.volume, 0.3)
        XCTAssertEqual(settings.intensity, 0.2)
        XCTAssertTrue(settings.muted)
        XCTAssertFalse(settings.haptics)
        XCTAssertTrue(settings.reduced)
        let saved = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(settings)) as? [String: Any])
        XCTAssertNil(saved["language"])
        XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey: "CFBundleLocalizations") as? [String], ["en"])
    }
    func testProgressionCountsActualActionsOnce() throws {
        let g = start()
        let next = try step(.craft("Campfire"), g)
        var p = Profile()
        ProgressionSystem.record(g, before: nil, profile: &p)
        ProgressionSystem.record(next, before: g, profile: &p)
        XCTAssertEqual(p.totalHours, 1)
        XCTAssertEqual(p.totalSites, 1)
        XCTAssertEqual(p.items["Campfire"], 1)
        XCTAssertTrue(p.badges.contains("Firekeeper"))
    }
    func testStrategySimulations() throws {
        for difficulty in Difficulty.allCases {
            for strategy in 0..<4 {
                var victories = 0
                for seed in 701...708 {
                    var g = start(UInt64(seed), difficulty)
                    for _ in 0..<110 where g.ending == nil {
                        let knownStation = g.tiles.indices.first { g.tiles[$0].revealed && g.tiles[$0].kind == .rescue }
                        let a: Action
                        if g.pending != nil {
                            a = .event(1)
                        } else if g.vitals.hydration < 45 && InventorySystem.has(.water, g) {
                            a = .drink
                        } else if g.vitals.fullness < 40 && InventorySystem.has(.food, g) {
                            a = .eat
                        } else if g.vitals.warmth < 42 && !g.camp.burning(g.time) && InventorySystem.has(.wood, g)
                            && InventorySystem.has(.twigs, g)
                        {
                            a = .craft("Campfire")
                        } else if g.vitals.warmth < 54 && g.camp.burning(g.time) {
                            a = .rest
                        } else if strategy == 0 && knownStation == nil && g.site.kind.landmark && !g.site.investigated {
                            a = .investigate
                        } else if strategy == 0 && g.stats.surveys < 2 && g.stats.steps >= g.stats.surveys * 2 {
                            a = .survey
                        } else if strategy == 2 && g.stats.camps < 2 {
                            a = .craft(g.stats.camps == 0 ? "Windbreak" : "Insulated tent")
                        } else if strategy == 3 && g.stats.finds < 3 && g.site.stock > 0 && g.weight < 21 {
                            a = .gather
                        } else {
                            let landmarks = g.tiles.indices.filter {
                                g.tiles[$0].revealed && g.tiles[$0].kind.landmark && !g.tiles[$0].investigated
                            }
                            let nearby = landmarks.min {
                                WorldGenerator.distance(g.position, $0) < WorldGenerator.distance(g.position, $1)
                            }
                            let frontier = g.tiles.indices.filter { !g.tiles[$0].visited }.min {
                                WorldGenerator.distance($0, 7) < WorldGenerator.distance($1, 7)
                            }
                            let target = try XCTUnwrap(knownStation ?? (strategy == 0 ? nearby : nil) ?? frontier)
                            let next = WorldGenerator.neighbors(g.position).filter {
                                WorldGenerator.distance($0, target) < WorldGenerator.distance(g.position, target)
                            }.min { MovementSystem.hours(to: $0, in: g) < MovementSystem.hours(to: $1, in: g) }
                            a = .travel(try XCTUnwrap(next))
                        }
                        g = try step(a, g)
                        XCTAssertTrue(g.pack.values.allSatisfy { $0 >= 0 })
                        XCTAssertLessThanOrEqual(g.weight, g.capacity + 0.001)
                    }
                    if ProgressionSystem.rescues.contains(g.ending ?? "") { victories += 1 }
                }
                print("FROSTLINE_SIM \(difficulty.rawValue) strategy=\(strategy) rescues=\(victories)/8")
                XCTAssertGreaterThan(victories, 0, "\(difficulty.rawValue), strategy \(strategy)")
            }
        }
    }
}
