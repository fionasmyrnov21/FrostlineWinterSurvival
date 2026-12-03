import Foundation

struct Archive: Codable, Equatable {
    var version = 1
    var game: Expedition?
    var profile = Profile()
}

struct PersistenceService {
    var root: URL
    init(root: URL? = nil) {
        self.root =
            root
            ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent(
                "Frostline", isDirectory: true)
    }
    var file: URL { root.appendingPathComponent("expedition-v1.json") }
    var backup: URL { root.appendingPathComponent("expedition-previous.json") }
    func prepare() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        var path = root
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try path.setResourceValues(values)
    }
    func decode(_ url: URL) throws -> Archive {
        let a = try JSONDecoder().decode(Archive.self, from: Data(contentsOf: url))
        guard a.version == 1 else { throw RuleError("Unsupported save version") }
        guard (0...1_000_000_000_000).contains(a.profile.playSeconds ?? 0) else { throw RuleError("Invalid expedition archive") }
        if let g = a.game {
            guard g.tiles.count == 64, g.tiles.indices.contains(g.position), g.tiles.indices.contains(g.rescue),
                (6...100_000_000).contains(g.time),
                g.camps.allSatisfy({
                    g.tiles.indices.contains($0.key) && (0...3).contains($0.value.level) && $0.value.fireUntil >= 0
                }), g.tiles.allSatisfy({ (0...6).contains($0.stock) }), g.pack.values.allSatisfy({ (0...150).contains($0) }),
                g.weight <= g.capacity + 0.001,
                [
                    g.vitals.warmth, g.vitals.health, g.vitals.fullness, g.vitals.hydration, g.vitals.energy, g.vitals.tools,
                    g.vitals.clothing,
                ].allSatisfy({ (0...100).contains($0) })
            else { throw RuleError("Invalid expedition archive") }
        }
        return a
    }
    func load() -> (Archive, String?) {
        if let a = try? decode(file) { return (a, nil) }
        if let a = try? decode(backup) { return (a, "Recovered the previous field record.") }
        if FileManager.default.fileExists(atPath: file.path) {
            let copy = root.appendingPathComponent("unreadable-" + UUID().uuidString + ".json")
            try? FileManager.default.copyItem(at: file, to: copy)
            return (Archive(), "The field record was damaged. A copy was retained.")
        }
        return (Archive(), nil)
    }
    func write(_ a: Archive) throws {
        try prepare()
        let data = try JSONEncoder().encode(a)
        if (try? decode(file)) != nil { try Data(contentsOf: file).write(to: backup, options: .atomic) }
        try data.write(to: file, options: .atomic)
    }
    func reset(_ a: Archive) throws {
        try write(a)
        try Data(contentsOf: file).write(to: backup, options: .atomic)
        for url in try FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)
        where url.lastPathComponent.hasPrefix("unreadable-") { try FileManager.default.removeItem(at: url) }
    }
}
