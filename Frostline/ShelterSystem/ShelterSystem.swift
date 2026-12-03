import Foundation

struct Camp: Codable, Equatable {
    var level = 0, fireUntil = 0
    func burning(_ time: Int) -> Bool { fireUntil > time }
}

enum ShelterSystem {
    static func protection(_ g: Expedition) -> Double {
        Double(g.camp.level) * 1.6 + (g.camp.burning(g.time) ? 5 : 0) + (g.site.kind == .cave ? 1.7 : 0)
    }
}
