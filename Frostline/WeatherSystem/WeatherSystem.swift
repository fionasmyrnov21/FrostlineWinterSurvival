import Foundation

enum Weather: String, Codable, CaseIterable {
    case clear = "Clear frost"
    case cloud = "Cloud cover"
    case flurry = "Light snow"
    case snow = "Heavy snow"
    case blizzard = "Blizzard"
    case storm = "Snowstorm"
    case freeze = "Extreme frost"
    var level: Int { Self.allCases.firstIndex(of: self) ?? 0 }
    var symbol: String {
        ["sun.max", "cloud", "cloud.snow", "snowflake", "wind.snow", "tornado", "thermometer.snowflake"][level]
    }
}

struct WeatherTrack: Codable, Equatable {
    var current: Weather
    var random: SeededRandom
}

enum WeatherSystem {
    static func step(_ track: inout WeatherTrack, difficulty: Difficulty, endlessDays: Int) {
        let roll = track.random.index(100)
        let threshold = min(66, 34 + difficulty.level * 6 + endlessDays / 3)
        let change = roll < threshold ? 1 : roll > 72 ? -1 : 0
        track.current = Weather.allCases[(track.current.level + change).limited(0, 6)]
    }
    static func temperature(_ game: Expedition) -> Int {
        -9 - game.wind.level * 3 - game.difficulty.level * 2 - ((game.hour < 6 || game.hour >= 19) ? 5 : 0)
            - (game.mode == .endless ? min(30, game.day / 5) : 0)
    }
    static func forecast(_ game: Expedition, hours: Int = 12) -> [(Int, Weather, Int)] {
        var g = game
        return (0...hours).map { i in
            if i > 0 { advance(&g) }
            return (g.time, g.wind, g.temperature)
        }
    }
    static func advance(_ g: inout Expedition) {
        g.time += 1
        if g.time % 4 == 0 { step(&g.weather, difficulty: g.difficulty, endlessDays: g.mode == .endless ? g.day : 0) }
    }
}
