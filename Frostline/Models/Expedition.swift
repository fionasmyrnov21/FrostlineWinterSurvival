import Foundation

enum Mode: String, Codable, CaseIterable {
    case expedition = "Expedition"
    case endless = "Endless Survival"
    case challenges = "Challenges"
}
enum Difficulty: String, Codable, CaseIterable {
    case explorer = "Explorer"
    case survivor = "Survivor"
    case extreme = "Extreme"
    var level: Int { Self.allCases.firstIndex(of: self) ?? 0 }
}

struct Vitals: Codable, Equatable {
    var health = 100.0
    var warmth = 86.0
    var fullness = 88.0
    var hydration = 90.0
    var energy = 92.0
    var clothing = 90.0
    var tools = 90.0
    mutating func normalize() {
        for key in [\Self.health, \.warmth, \.fullness, \.hydration, \.energy, \.clothing, \.tools] {
            self[keyPath: key] = self[keyPath: key].limited(0, 100)
        }
    }
}

struct Note: Codable, Equatable {
    var time: Int
    var title: String
    var detail: String
}

struct Counters: Codable, Equatable {
    var steps = 0, finds = 0, clues = 0, camps = 0, fires = 0, rests = 0, surveys = 0, meals = 0
    var crafted: [String: Int] = [:]
    var crafts: Int { crafted.values.reduce(0, +) }
}

struct Expedition: Codable, Equatable {
    var id = UUID()
    var seed: UInt64
    var random: SeededRandom
    var mode: Mode
    var difficulty: Difficulty
    var challenge: String?
    var tiles: [Tile]
    var position: Int
    var rescue: Int
    var trail: [Int]? = [WorldGenerator.start]
    var time = 6
    var weather: WeatherTrack
    var vitals = Vitals()
    var pack: [Item: Int]
    var camps: [Int: Camp] = [:]
    var stats = Counters()
    var notes: [Note] = []
    var seenEvents: [String] = []
    var pending: String?
    var flags: Set<String> = []
    var decisions = 0
    var ending: String?
    var day: Int { time / 24 + 1 }
    var hour: Int { time % 24 }
    var site: Tile { tiles[position] }
    var camp: Camp { camps[position] ?? Camp() }
    var known: Int { tiles.filter(\.revealed).count }
    var visited: Int { tiles.filter(\.visited).count }
    var clock: String { String(format: "%02d:00", hour) }
    var weight: Double { InventorySystem.weight(pack) }
    var capacity: Double { pack[.frame, default: 0] > 0 ? 34 : 24 }
    var wind: Weather { weather.current }
    var temperature: Int { WeatherSystem.temperature(self) }
    mutating func log(_ title: String, _ detail: String) {
        notes.append(Note(time: time, title: title, detail: detail))
        if notes.count > 240 { notes.removeFirst(notes.count - 240) }
    }
}

enum Action: Equatable {
    case travel(Int)
    case survey, gather, search, forage, drawWater, rest, eat
    case consume(Item)
    case drink, treat, cook, melt, investigate
    case craft(String)
    case event(Int)
    case discard(Item)
    case repair, withdraw
}

struct RuleError: LocalizedError {
    var message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}
