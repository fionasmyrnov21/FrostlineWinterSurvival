import SwiftUI

struct ExpeditionPages: View {
    @EnvironmentObject var vm: FieldStore
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    let g: Expedition
    @State private var recipe: String?
    @State private var item: Item?
    @State private var filter = "All"
    @State private var confirm = false
    var e: StoryEvent? { vm.currentEvent }
    var body: some View {
        Group {
            switch vm.screen {
            case .field: field
            case .map: map
            case .status: status
            case .inventory: inventory
            case .craft: workshop
            case .shelter: shelter
            case .forecast: forecast
            case .encounter: encounter
            case .journal: journal
            case .pause: pause
            case .ending: ending
            default: EmptyView()
            }
        }.sheet(
            isPresented: Binding(
                get: { recipe != nil || item != nil },
                set: {
                    if !$0 {
                        recipe = nil
                        item = nil
                    }
                })
        ) {
            ZStack {
                Paper()
                ScrollView {
                    VStack(alignment: .leading, spacing: 17) {
                        HStack {
                            Micro(recipe != nil ? "Workshop pattern" : "Pack manifest", .rust)
                            Spacer()
                            Button {
                                recipe = nil
                                item = nil
                            } label: {
                                Image(systemName: "xmark").padding(8)
                            }.accessibilityLabel("Close")
                        }
                        if let name = recipe, let r = CraftingSystem.recipes.first(where: { $0.id == name }) {
                            Text(verbatim: r.id).font(displayFont(39))
                            Text(verbatim: r.effect)
                            SectionLine(title: "Materials", right: hours(.craft(r.id)))
                            ForEach(Item.allCases.filter { r.materials[$0] != nil }, id: \.self) { i in
                                HStack {
                                    Image(systemName: i.symbol).frame(width: 22)
                                    Text(verbatim: i.rawValue)
                                    Spacer()
                                    Micro(
                                        "\(g.pack[i,default:0]) / \(r.materials[i,default:0])",
                                        g.pack[i, default: 0] >= r.materials[i, default: 0] ? .faded : .rust)
                                }
                            }
                            if let reason = CraftingSystem.reason(r, g) {
                                Micro(reason, .rust)
                            } else {
                                Primary(title: "Craft item", id: "confirm-craft") {
                                    recipe = nil
                                    vm.act(.craft(r.id))
                                }
                            }
                        } else if let i = item {
                            Text(verbatim: i.rawValue).font(displayFont(39))
                            Micro("\(g.pack[i,default:0]) × " + String(format: "%.2f kg", i.mass))
                            Text(
                                verbatim: CraftingSystem.recipes.first(where: { $0.output == i })?.effect
                                    ?? "Physical supplies carried on this expedition.")
                            if let a = use(i) {
                                Primary(title: "Use item", id: "use-item") {
                                    item = nil
                                    vm.act(a)
                                }
                            }
                            Button {
                                item = nil
                                vm.act(.discard(i))
                            } label: {
                                Text(verbatim: "Discard one unit").underline()
                            }
                        }
                    }.padding(24)
                }
            }.presentationDetents([.medium, .large]).foregroundColor(.ink).buttonStyle(.plain)
        }
    }
    func use(_ i: Item) -> Action? {
        switch i {
        case .meal, .food: return .consume(i)
        case .water: return .drink
        case .medicine: return .treat
        case .kit: return .repair
        default: return nil
        }
    }
    func hours(_ a: Action) -> String { "\(SurvivalEngine.duration(a,in:g,events:vm.events)) h" }
    func action(_ name: String, _ symbol: String, _ a: Action, _ sub: String = "") -> some View {
        FieldRow(icon: symbol, title: name, sub: sub, trailing: hours(a)) { vm.act(a) }
    }
    func route(_ name: String, _ symbol: String, _ s: Screen, _ sub: String = "") -> some View {
        FieldRow(icon: symbol, title: name, sub: sub, id: "go-" + s.rawValue) { vm.go(s) }
    }
    var strip: some View {
        HStack {
            Micro("Day", .rust)
            Micro(String(format: "%02d", g.day), .rust)
            Spacer()
            Image(systemName: "clock")
            Micro(g.clock, .ink)
            Text(" / ")
            Micro(WorldGenerator.grid(g.position), .ink)
        }.font(labelFont(11))
    }
    var report: some View {
        Group {
            if let n = g.notes.last, g.decisions > 0 {
                VStack(alignment: .leading, spacing: 4) {
                    Micro("Last action", .rust, 9)
                    Text(verbatim: n.title).font(.system(size: 15, weight: .semibold))
                    Text(verbatim: n.detail).font(labelFont(10)).foregroundColor(.faded).fixedSize(
                        horizontal: false, vertical: true)
                }.padding(12).frame(maxWidth: .infinity, alignment: .leading).background(Color.parchment)
            }
        }
    }
    var field: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .bottom) {
                    Heading(code: g.mode.rawValue + " · " + g.difficulty.rawValue, title: "Day " + String(format: "%02d", g.day))
                    Spacer()
                    VStack(alignment: .trailing, spacing: 3) {
                        Micro("Local time", .faded, 8)
                        Text(g.clock).font(labelFont(20, .bold))
                    }
                }.padding(.top, 10)
                ZStack(alignment: .bottomLeading) {
                    ArtPanel(
                        art: g.site.kind.plate, tag: "Sector " + WorldGenerator.grid(g.position), title: g.site.kind.rawValue,
                        height: 187)
                    Color(hex: 0x102B50).opacity((cos(Double(g.hour) * Double.pi / 12) + 1) * 0.115)
                        .animation(reduceMotion || vm.settings.reduced ? nil : .easeInOut(duration: 0.6), value: g.hour)
                        .allowsHitTesting(false)
                    WeatherVeil(g: g)
                    VStack {
                        HStack {
                            Spacer()
                            Button {
                                vm.go(.forecast)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: g.wind.symbol)
                                    Text("\(g.temperature)°").font(labelFont(13, .bold))
                                }.padding(7).background(Color.paper).foregroundColor(.ink)
                            }.accessibilityIdentifier("weather-chip")
                        }
                        Spacer()
                    }.padding(10)
                    if g.vitals.warmth < 28 { Rectangle().stroke(Color.blueIce.opacity(0.75), lineWidth: 6) }
                }.frame(height: 187).clipped()
                HStack {
                    Micro("Condition", .ink)
                    Spacer()
                    Button {
                        vm.go(.status)
                    } label: {
                        Micro("Full report ↗", .rust)
                    }.accessibilityIdentifier("go-status")
                }
                HStack(spacing: 12) {
                    mini("Health", "heart", g.vitals.health)
                    mini("Heat", "thermometer.medium", g.vitals.warmth)
                    mini("Energy", "bolt", g.vitals.energy)
                }
                if min(g.vitals.health, g.vitals.warmth, g.vitals.fullness, g.vitals.hydration, g.vitals.energy) < 24 {
                    Button {
                        vm.go(.status)
                    } label: {
                        Label("Critical condition · Open report", systemImage: "exclamationmark.triangle.fill").font(
                            .caption.bold()
                        ).foregroundColor(.rust)
                    }
                }
                if g.mode == .expedition {
                    HStack(spacing: 7) {
                        Image(systemName: "flag").foregroundColor(.rust)
                        Text(verbatim: g.tiles[g.rescue].revealed ? "Reach the rescue station" : "Locate the northeast relay")
                            .font(.system(size: 13, weight: .medium))
                        Spacer()
                        Micro(
                            g.tiles[g.rescue].revealed
                                ? WorldGenerator.grid(g.rescue) : "Traces " + String(min(2, g.stats.clues)) + "/2", .rust,
                            9)
                    }.padding(9).background(Color.parchment)
                } else if let trial = Trial.all.first(where: { $0.id == g.challenge }) {
                    HStack {
                        Text(verbatim: trial.goal).font(.system(size: 13, weight: .medium))
                        Spacer()
                        Micro("\(trial.metric.value(g))/\(trial.target)", .rust)
                    }.padding(9).background(Color.parchment)
                } else if g.mode == .endless {
                    Label("Keep your camp supplied and survive the deepening winter.", systemImage: "infinity")
                        .font(.system(size: 13, weight: .medium)).padding(9).background(Color.parchment)
                }
                SectionLine(title: "Field actions", right: g.challenge ?? "Turn-based")
                HStack(spacing: 9) {
                    tile("Explore map", "map", .map)
                    tile("Workshop", "wrench.and.screwdriver", .craft)
                }
                VStack(spacing: 0) {
                    action("Search supplies", "backpack", .search, "Inspect the site for provisions.")
                    Rule()
                    route("Manage camp", "tent", .shelter, "Build, warm up and rest.")
                    Rule()
                    action("Gather materials", "leaf", .gather)
                    Rule()
                    if [.forest, .valley, .plain].contains(g.site.kind) {
                        action("Forage food", "leaf", .forage)
                        Rule()
                    }
                    if [.valley, .lake].contains(g.site.kind) {
                        action("Collect water", "drop", .drawWater)
                        Rule()
                    }
                    action(
                        "Examine landmark", "binoculars", .investigate,
                        g.site.investigated ? "Already documented" : "Look for an expedition trace.")
                    Rule()
                    route("Weather outlook", "cloud.sun", .forecast)
                }
                if let t = Trial.all.first(where: { $0.id == g.challenge }) {
                    SectionLine(title: t.id, right: "\(t.metric.value(g)) / \(t.target)")
                    Text(verbatim: t.goal)
                }
                report
            }.padding(.horizontal, 21).padding(.bottom, 20)
        }.scrollIndicators(.hidden)
    }
    func mini(_ title: String, _ symbol: String, _ value: Double) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 4) {
                Image(systemName: symbol).font(.system(size: 11))
                Micro(title, .ink, 8)
                Spacer()
                Text("\(Int(value))").font(labelFont(11, .bold))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Rectangle().fill(Color.hair.opacity(0.5))
                    Rectangle().fill(value < 25 ? Color.rust : Color.ink).frame(width: geo.size.width * value / 100)
                }
            }.frame(height: 3)
        }.padding(.vertical, 4)
    }
    func tile(_ title: String, _ icon: String, _ s: Screen) -> some View {
        Button {
            vm.go(s)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 17))
                Text(verbatim: title).font(.system(size: 14, weight: .semibold))
                Spacer()
                Image(systemName: "arrow.up.right").font(.system(size: 12))
            }.frame(maxWidth: .infinity).padding(10).frame(height: 48).background(s == .map ? Color.ink : Color.parchment)
                .foregroundColor(s == .map ? .white : .ink)
        }.accessibilityIdentifier("go-" + s.rawValue)
    }

    var map: some View {
        let i = vm.mapSelection
        let cell = g.tiles[i]
        let adjacent = WorldGenerator.neighbors(g.position).contains(i)
        return Page(code: "Navigation survey", title: "Sector atlas") {
            HStack {
                Micro("Kestrel range", .ink)
                Spacer()
                Micro("GRID 08 × 08", .faded)
            }
            MapBoard(g: g)
            HStack {
                legend(.rust, "Position")
                legend(.parchment, "Surveyed")
                legend(.ink, "Unknown")
                Spacer()
                Micro("\(g.known)/64", .ink)
            }
            Rule()
            HStack {
                VStack(alignment: .leading) {
                    Micro("Sector " + WorldGenerator.grid(i), .rust)
                    Text(verbatim: cell.revealed ? cell.kind.rawValue : "Uncharted terrain").font(displayFont(30))
                }
                Spacer()
                Image(systemName: "scope").font(.system(size: 28, weight: .light))
            }
            if cell.revealed {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: cell.kind.hazard).font(.system(size: 14)).foregroundColor(.faded)
                    Micro(cell.kind.supplies.map { $0.rawValue }.joined(separator: " · "), .faded, 8)
                }
            }
            if i == g.position {
                Text(verbatim: "Select an adjacent sector to preview a crossing.").font(.system(size: 14)).foregroundColor(
                    .faded)
            } else if adjacent {
                Primary(title: "Travel to " + WorldGenerator.grid(i) + "   /   " + hours(.travel(i)), id: "travel") {
                    vm.act(.travel(i))
                }
            } else {
                Micro("Choose an adjacent sector", .rust)
            }
            SectionLine(title: "Adjacent sectors")
            HStack {
                ForEach(WorldGenerator.neighbors(g.position), id: \.self) { n in
                    Button {
                        vm.mapSelection = n
                    } label: {
                        Micro(WorldGenerator.grid(n), n == i ? .white : .ink).padding(9).frame(maxWidth: .infinity).background(
                            n == i ? Color.ink : Color.parchment)
                    }.accessibilityIdentifier("cell-" + String(n))
                }
            }
            action("Survey surroundings", "binoculars", .survey, "Reveal nearby terrain without travelling.")
        }
    }
    func legend(_ color: Color, _ name: String) -> some View {
        HStack(spacing: 4) {
            Rectangle().fill(color).frame(width: 9, height: 9).border(Color.hair, width: 0.6)
            Micro(name, .faded, 8)
        }
    }
    var status: some View {
        Page(code: "Survival report", title: "Condition") {
            strip
            ForEach(
                Array(
                    [
                        ("Health", "heart", g.vitals.health, "Medical supplies and protected rest restore health."),
                        ("Body heat", "thermometer.medium", g.vitals.warmth, "Fire, shelter and hot meals offset exposure."),
                        ("Satiety", "fork.knife", g.vitals.fullness, "Eat a ration or a cooked meal."),
                        ("Hydration", "drop", g.vitals.hydration, "Drink water or melt fresh snow."),
                        ("Energy", "bolt", g.vitals.energy, "Rest to shorten demanding actions."),
                        ("Clothing", "square.3.layers.3d", g.vitals.clothing, "Mend your parka to reduce heat loss."),
                        ("Tools", "wrench.and.screwdriver", g.vitals.tools, "Working tools increase material yield."),
                    ].enumerated()), id: \.offset
            ) { _, entry in
                VStack(alignment: .leading, spacing: 6) {
                    mini(entry.0, entry.1, entry.2)
                    Text(verbatim: entry.3).font(.system(size: 13)).foregroundColor(.faded)
                }
            }
            SectionLine(title: "Recovery")
            action("Eat provisions", "fork.knife", .eat)
            action("Drink water", "drop", .drink)
            action("Use medical supplies", "cross.case", .treat)
            action("Rest four hours", "moon", .rest)
            report
        }
    }
    var inventory: some View {
        Page(code: "Equipment register", title: "Field pack") {
            HStack(spacing: 0) {
                Plate(name: "pack").frame(width: 126, height: 133)
                VStack(alignment: .leading, spacing: 6) {
                    Micro("Carried load", .paper, 9)
                    Text(String(format: "%.1f", g.weight) + " kg").font(displayFont(36)).foregroundColor(.white)
                    Micro("Capacity  " + String(format: "%.0f kg", g.capacity), .paper, 8)
                }.padding(14).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).background(Color.ink)
            }.frame(height: 133)
            HStack { SectionLine(title: "Manifest", right: "\(g.pack.values.reduce(0,+)) " + "units") }
            VStack(spacing: 0) {
                ForEach(Item.allCases.filter { g.pack[$0, default: 0] > 0 }, id: \.self) { i in
                    FieldRow(
                        icon: i.symbol, title: i.rawValue,
                        trailing: String(format: "%.1f kg   ×%02d", i.mass * Double(g.pack[i, default: 0]), g.pack[i, default: 0])
                    ) { item = i }
                    Rule()
                }
            }
            route("Open workshop", "wrench.and.screwdriver", .craft)
        }
    }
    var workshop: some View {
        let list = CraftingSystem.recipes.filter { filter == "All" || $0.group == filter }
        return Page(code: "Equipment fabrication", title: "Workshop") {
            HStack(spacing: 0) {
                Plate(name: "pack").frame(width: 105, height: 90)
                VStack(alignment: .leading, spacing: 4) {
                    Micro("Pattern catalogue", .paper)
                    Text(verbatim: "24 field recipes").font(displayFont(26)).foregroundColor(.paper)
                }.padding(.leading, 15).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).background(
                    Color.ink)
            }.frame(height: 90)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(["All", "Shelter", "Tools", "Equipment", "Provisions"], id: \.self) { f in
                        Button {
                            filter = f
                        } label: {
                            Micro(f, filter == f ? .white : .ink, 9).padding(8).background(
                                filter == f ? Color.ink : Color.parchment)
                        }
                    }
                }
            }
            VStack(spacing: 0) {
                ForEach(list) { r in
                    Button {
                        recipe = r.id
                    } label: {
                        HStack(spacing: 11) {
                            Image(systemName: r.output?.symbol ?? (r.id == "Campfire" ? "flame" : "tent")).foregroundColor(.rust)
                                .frame(width: 29)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: r.id).font(.system(size: 16, weight: .semibold))
                                Text(
                                    verbatim: Item.allCases.filter { r.materials[$0] != nil }.map {
                                        $0.rawValue + " ×" + String(r.materials[$0] ?? 0)
                                    }.joined(separator: " · ")
                                ).font(labelFont(9)).foregroundColor(.faded)
                            }
                            Spacer()
                            Micro(hours(.craft(r.id)), .ink)
                            Image(systemName: "chevron.right").font(.caption)
                        }.padding(.vertical, 12).contentShape(Rectangle())
                    }.accessibilityIdentifier("recipe-" + r.id)
                    Rule()
                }
            }
        }
    }
    var shelter: some View {
        Page(code: "Camp management", title: "Shelter") {
            ArtPanel(
                art: g.camp.level > 0 || g.site.kind == .camp ? "camp" : g.site.kind.plate,
                tag: "Sector " + WorldGenerator.grid(g.position),
                title: ["Open bivouac", "Windbreak", "Insulated tent", "Snow lodge"][g.camp.level.limited(0, 3)], height: 197)
            SectionLine(title: "Fire status", right: g.camp.burning(g.time) ? "\(g.camp.fireUntil-g.time) h" : "Cold")
            VStack(spacing: 0) {
                FieldRow(
                    icon: "flame", title: "Light campfire", sub: "Firewood ×1 · Branches ×1", trailing: hours(.craft("Campfire"))
                ) { vm.act(.craft("Campfire")) }
                Rule()
                if g.camp.level < 3 {
                    let n = ["Windbreak", "Insulated tent", "Snow lodge"][g.camp.level]
                    FieldRow(icon: "tent", title: n, sub: "Inspect materials and construction time.") { recipe = n }
                    Rule()
                }
                action("Rest four hours", "moon", .rest)
                Rule()
                action("Cook a meal", "fork.knife", .cook, "Requires fire or a cookpot")
                Rule()
                action("Melt snow", "drop", .melt, g.camp.burning(g.time) ? "Use the lit campfire." : "Uses one branch for heat.")
                Rule()
                action("Repair equipment", "wrench", .repair, "Consumes one repair kit.")
            }
            report
        }
    }
    var forecast: some View {
        let list = WeatherSystem.forecast(g).enumerated().filter { $0.offset % 3 == 0 }.map(\.element)
        return Page(code: "Meteorological station", title: "Weather outlook") {
            ArtPanel(art: g.wind.level >= 3 ? "pass" : "river", tag: g.wind.rawValue, title: "\(g.temperature)°C", height: 193)
            SectionLine(title: "Twelve-hour forecast", right: "°C")
            HStack(spacing: 0) {
                ForEach(list, id: \.0) { hour, w, temp in
                    VStack(spacing: 9) {
                        Micro(String(format: "%02d:00", hour % 24), .faded, 8)
                        Image(systemName: w.symbol).font(.system(size: 21))
                        Text("\(temp)°").font(labelFont(14, .bold))
                    }.frame(maxWidth: .infinity)
                }
            }.padding(.vertical, 13).background(Color.parchment)
            VStack(spacing: 0) {
                ForEach(list, id: \.0) { hour, w, temp in
                    HStack {
                        Micro(String(format: "%02d:00", hour % 24), .rust)
                        Text(verbatim: w.rawValue).font(.system(size: 15, weight: .medium))
                        Spacer()
                        Micro("\(temp)°C", .ink)
                    }.padding(.vertical, 10)
                    Rule()
                }
            }
            Text(
                verbatim: "Weather changes in four-hour intervals. Dense snowfall costs crossing time and shortens survey range."
            ).font(.system(size: 14)).foregroundColor(.faded)
        }
    }
    var encounter: some View {
        Page(code: "Expedition encounter", title: "Field signal") {
            if let e = e {
                ArtPanel(art: e.art, tag: "Archive " + e.id.suffix(2), title: e.title, height: 223)
                Micro("Day " + String(g.day) + " · " + WorldGenerator.grid(g.position) + " · " + g.clock, .rust)
                Text(verbatim: e.body).font(.system(size: 19, weight: .medium, design: .serif))
                    .lineSpacing(3)
                SectionLine(title: "Your decision")
                ForEach(Array(e.choices.enumerated()), id: \.offset) { i, o in
                    Button {
                        vm.act(.event(i))
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(verbatim: o.label).font(.system(size: 15, weight: .bold))
                                Spacer()
                                Image(systemName: "arrow.up.right")
                            }
                            Text(verbatim: optionDetail(o)).font(labelFont(10))
                        }.padding(13).frame(maxWidth: .infinity, alignment: .leading).background(
                            i == 0 ? Color.ink : Color.parchment
                        ).foregroundColor(i == 0 ? .paper : .ink)
                    }.accessibilityIdentifier("choice-" + String(i))
                }
            }
        }
    }
    func optionDetail(_ o: EventOption) -> String {
        var p = ["\(o.hours) h"]
        for (k, v) in o.cost.sorted(by: { $0.key < $1.key }) { p.append("−\(v) " + k) }
        for (k, v) in o.reward.sorted(by: { $0.key < $1.key }) { p.append("+\(v) " + k) }
        for (n, v) in [("Heat", o.warmth), ("Energy", o.energy), ("clues", o.clues)] where v != 0 {
            p.append(String(format: "%+d", v) + " " + n)
        }
        if let r = o.require { p.append("Requires equipment " + r) }
        return p.joined(separator: " · ")
    }
    var journal: some View {
        Page(code: "Expedition archive", title: "Trail journal") {
            ArtPanel(art: "compass", tag: "Route record", title: "Seed " + String(g.seed), height: 130)
            SectionLine(title: "Field entries", right: String(format: "%03d", g.notes.count))
            ForEach(Array(g.notes.enumerated().reversed()), id: \.offset) { _, n in
                VStack(alignment: .leading, spacing: 5) {
                    Micro("Day " + String(n.time / 24 + 1) + "  /  " + String(format: "%02d:00", n.time % 24), .rust, 9)
                    Text(verbatim: n.title).font(displayFont(24))
                    Text(verbatim: n.detail).font(.system(size: 13)).foregroundColor(.faded)
                }
                Rule()
            }
        }
    }
    var pause: some View {
        Page(code: "Expedition control", title: "Paused") {
            ArtPanel(art: g.site.kind.plate, tag: g.mode.rawValue, title: "Day " + String(g.day) + "  /  " + g.clock, height: 210)
            Micro("Field record saved", .rust)
            Primary(title: "Return to field") { vm.resume() }
            route("Settings", "slider.horizontal.3", .settings)
            FieldRow(icon: "tent", title: "Return to basecamp", sub: "Keep this expedition in progress.") { vm.root(.home) }
            FieldRow(icon: "flag", title: "End expedition", sub: "Close this route and file its record.") { confirm = true }
        }.alert("End this expedition?", isPresented: $confirm) {
            Button("Cancel", role: .cancel) {}
            Button("End expedition", role: .destructive) { vm.act(.withdraw) }
        }
    }
    var ending: some View {
        Page(code: "Expedition debrief", title: "Final record") {
            ArtPanel(
                art: ProgressionSystem.rescues.contains(g.ending ?? "") ? "station" : "range", tag: g.mode.rawValue,
                title: g.ending ?? "", height: 237)
            Text(verbatim: Self.endings[g.ending ?? ""] ?? "Your route has been filed in the expedition archive.").font(
                .system(size: 18, design: .serif))
            strip
            SectionLine(title: "Expedition record")
            HStack {
                miniStat("\(g.visited)", "Sites visited")
                miniStat("\(g.stats.clues)", "Traces")
                miniStat("\(g.stats.crafts)", "Crafted")
            }
            Primary(title: "Return to basecamp") { vm.root(.home) }
            route("Expedition records", "book", .stats)
        }
    }
    static let endings = [
        "The high traverse":
            "Your footprints connect the high pass to the ice cave. The station files a new winter approach under your name.",
        "First light": "A lamp burns behind the station window. The operator opens the door before you can knock.",
        "The recovered archive":
            "Your notebooks fill the gaps in the lost survey. The station transmits every recovered bearing.",
        "Two on the ridge": "Two sets of tracks reach the relay. The surveyor takes the second chair by the stove.",
        "A signal through snow":
            "Your rebuilt beacon wakes the relay before you crest the ridge. A lamp answers across the snow.",
        "Shelter at dawn": "The last crossing takes all your strength. The station crew meets you at the lower gate.",
        "The last bivouac": "The weather closes over your final bivouac. Your field record preserves the route.",
        "The silent frequency": "The rescue window closes on the thirtieth night. The last call fades into static.",
        "Challenge complete": "The assignment is complete. Your log and equipment counts have been filed.",
        "Returned to base": "You closed the expedition and filed the route for another winter.",
    ]
}

func miniStat(_ n: String, _ title: String) -> some View {
    VStack(alignment: .leading, spacing: 2) {
        Text(n).font(displayFont(32))
        Micro(title, .faded, 8)
    }.frame(maxWidth: .infinity, alignment: .leading)
}
