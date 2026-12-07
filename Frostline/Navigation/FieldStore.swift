import SwiftUI

enum Screen: String {
    case home, difficulty, trials, intro, field, map, status, inventory, craft, shelter, forecast, encounter, journal,
        pause, ending, stats, achievements, profile, edit, settings, about, privacy
}

struct Settings: Codable {
    var volume = 0.55, intensity = 0.55
    var muted = false, haptics = true, reduced = false
}

@MainActor final class FieldStore: ObservableObject {
    @Published var archive: Archive
    @Published var settings: Settings {
        didSet {
            if let d = try? JSONEncoder().encode(settings) { defaults.set(d, forKey: "field.settings") }
            ambience()
        }
    }
    @Published var stack: [Screen] = [.home]
    @Published var message: String?
    @Published var selectedMode = Mode.expedition
    @Published var selectedDifficulty = Difficulty.explorer
    @Published var selectedTrial: Trial?
    @Published var seedText = ""
    @Published var avatar: UIImage?
    @Published var mapSelection = WorldGenerator.start
    let disk: PersistenceService
    let portrait: ProfileService
    let events: [StoryEvent]
    let audio = AudioService()
    let defaults: UserDefaults
    var screen: Screen { stack.last ?? .home }
    var game: Expedition? { archive.game }
    var profile: Profile { archive.profile }
    var currentEvent: StoryEvent? { events.first { $0.id == game?.pending } }
    var active: Bool { game != nil && game?.ending == nil }
    private var playStart: TimeInterval?
    var foreground = true
    var playing: Bool {
        foreground && active
            && [.field, .map, .status, .inventory, .craft, .shelter, .forecast, .journal, .encounter].contains(screen)
    }
    func accountPlaytime() {
        let now = ProcessInfo.processInfo.systemUptime
        if let since = playStart { archive.profile.playSeconds = (archive.profile.playSeconds ?? 0) + max(0, now - since) }
        playStart = playing ? now : nil
    }
    init() {
        var path: URL?
        var prefs = UserDefaults.standard
        #if DEBUG
            if let scope = ProcessInfo.processInfo.environment["FROSTLINE_TEST_SCOPE"],
                scope.range(of: "^[A-Za-z0-9-]+$", options: .regularExpression) != nil
            {
                path = FileManager.default.temporaryDirectory.appendingPathComponent("field-tests-" + scope)
                prefs = UserDefaults(suiteName: "field-tests-" + scope) ?? .standard
            }
        #endif
        defaults = prefs
        disk = PersistenceService(root: path)
        portrait = ProfileService(store: disk)
        let loaded = disk.load()
        archive = loaded.0
        message = loaded.1
        settings =
            (prefs.data(forKey: "field.settings").flatMap { try? JSONDecoder().decode(Settings.self, from: $0) }) ?? Settings()
        do { events = try EventEngine.load() } catch {
            events = []
            message = (error as? RuleError)?.message ?? "The event archive could not be loaded."
        }
        if let id = archive.game?.pending, !events.contains(where: { $0.id == id }) {
            archive.game?.pending = nil
            message = "An unavailable encounter was removed from the route."
        }
        avatar = portrait.load()
    }
    func tap(_ sound: Sound = .interface) {
        HapticService.tick(settings.haptics)
        if !settings.muted { audio.play(sound, volume: settings.volume) }
    }
    func ambience() {
        accountPlaytime()
        guard foreground, !settings.muted else {
            audio.stop()
            return
        }
        guard playing, let g = game else {
            audio.stopAmbience()
            return
        }
        let s: Sound = g.camp.burning(g.time) ? .fire : g.wind.level >= 2 ? .snow : .wind
        audio.play(s, volume: settings.volume, loop: true)
    }
    func go(_ s: Screen) {
        tap()
        if stack.last != s { stack.append(s) }
        ambience()
    }
    func back() {
        tap()
        if stack.count > 1 { stack.removeLast() }
        ambience()
    }
    func root(_ s: Screen) {
        stack = s == .home ? [.home] : [.home, s]
        ambience()
    }
    func save() {
        accountPlaytime()
        do { try disk.write(archive) } catch { message = "Unable to save the field record." }
    }
    func prepareRun(_ mode: Mode) {
        selectedMode = mode
        selectedTrial = nil
        selectedDifficulty = .explorer
        seedText = String(UInt64.random(in: 100000...999999))
        go(mode == .challenges ? .trials : .difficulty)
    }
    func begin() {
        guard let seed = UInt64(seedText.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            message = "Enter a whole-number seed."
            return
        }
        if active, let old = game, let end = try? SurvivalEngine.perform(.withdraw, in: old, events: events) {
            ProgressionSystem.record(end, before: old, profile: &archive.profile)
        }
        let g = SurvivalEngine.start(seed: seed, mode: selectedMode, difficulty: selectedDifficulty, trial: selectedTrial)
        archive.game = g
        ProgressionSystem.record(g, before: nil, profile: &archive.profile)
        mapSelection = g.position
        save()
        tap()
        root(.field)
    }
    func resume() {
        if let g = game {
            mapSelection = g.position
            root(g.ending != nil ? .ending : g.pending != nil ? .encounter : .field)
        }
    }
    func act(_ action: Action) {
        guard let old = game else { return }
        do {
            let g = try SurvivalEngine.perform(action, in: old, events: events)
            archive.game = g
            ProgressionSystem.record(g, before: old, profile: &archive.profile)
            switch action {
            case .travel:
                tap(.steps)
                mapSelection = g.position
            case .craft, .cook: tap(.craft)
            default: tap()
            }
            save()
            if g.ending != nil {
                root(.ending)
            } else if g.pending != nil {
                root(.encounter)
            } else if screen == .encounter {
                root(.field)
            }
            ambience()
        } catch { message = (error as? RuleError)?.message ?? "This action could not be completed." }
    }
    func resetProgress() {
        var cleared = Archive()
        cleared.profile.name = profile.name
        do {
            try disk.reset(cleared)
            playStart = nil
            archive = cleared
            root(.home)
        } catch { message = (error as? RuleError)?.message ?? "Progress could not be reset." }
    }
    func removePhoto() {
        do {
            try portrait.remove()
            avatar = nil
        } catch { message = (error as? RuleError)?.message ?? "The photograph could not be removed." }
    }
}
