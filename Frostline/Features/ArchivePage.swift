import PhotosUI
import SwiftUI

struct ArchivePage: View {
    @EnvironmentObject var vm: FieldStore
    @State private var reset = false
    @State private var remove = false
    var p: Profile { vm.profile }
    var body: some View {
        switch vm.screen {
        case .edit: ProfileEditor()
        case .profile:
            Page(code: "Personnel archive", title: "Explorer dossier") {
                HStack(spacing: 16) {
                    PortraitView(photo: vm.avatar).frame(width: 90, height: 98)
                    VStack(alignment: .leading, spacing: 4) {
                        Micro("Field operator", .rust)
                        Text(verbatim: p.name).font(displayFont(31)).lineLimit(2)
                        Button {
                            vm.go(.edit)
                        } label: {
                            Micro("Edit profile ↗", .ink)
                        }.accessibilityIdentifier("edit-profile")
                    }
                    Spacer()
                }
                Rule()
                HStack {
                    miniStat("\(p.completed)", "Expeditions")
                    miniStat("\(p.best)", "Best days")
                    miniStat("\(p.totalHours) h", "Field time")
                }
                HStack {
                    Micro("Active playtime")
                    Spacer()
                    Micro(
                        String(
                            format: "%02d:%02d:%02d", Int(p.playSeconds ?? 0) / 3600, (Int(p.playSeconds ?? 0) / 60) % 60,
                            Int(p.playSeconds ?? 0) % 60), .ink)
                }
                ArtPanel(art: "compass", tag: "Personal archive", title: "Survey records", height: 177)
                FieldRow(icon: "seal", title: "Achievements", trailing: "\(p.badges.count) / \(ProgressionSystem.badges.count)") {
                    vm.go(.achievements)
                }
                Rule()
                FieldRow(icon: "book", title: "Session history", trailing: "\(p.history.count)") { vm.go(.stats) }
            }
        case .stats:
            Page(code: "Expedition archive", title: "Field records") {
                ArtPanel(art: "station", tag: "Northern relay network", title: "Operations ledger", height: 152)
                HStack {
                    miniStat("\(p.totalDays)", "Days survived")
                    miniStat("\(p.totalSites)", "Sites visited")
                    miniStat("\(p.completed)", "Rescues")
                }
                Rule()
                HStack {
                    miniStat("\(p.best)", "Longest run")
                    miniStat("\(p.items.values.reduce(0,+))", "Crafted")
                    miniStat("\(p.totalHours) h", "Field time")
                }
                HStack {
                    Micro("Sectors charted")
                    Spacer()
                    Micro(String(p.totalSurveyed ?? 0), .ink)
                }
                FieldRow(icon: "seal", title: "Achievements", trailing: "\(p.badges.count) / 8") { vm.go(.achievements) }
                SectionLine(title: "Discovered endings", right: "\(Set(p.history.map(\.ending)).count)")
                if p.history.isEmpty {
                    Text(verbatim: "Complete an expedition to file its ending and route here.").font(.system(size: 14))
                        .foregroundColor(.faded)
                } else {
                    ForEach(Array(Set(p.history.map(\.ending))).sorted(), id: \.self) { Micro($0, .rust) }
                }
                SectionLine(title: "Session history")
                ForEach(p.history.reversed()) { r in
                    VStack(alignment: .leading, spacing: 5) {
                        Micro(r.mode.rawValue + " · " + String(r.seed), .rust)
                        Text(verbatim: r.ending).font(displayFont(24))
                        Micro("\(r.hours) h  /  \(r.explored) " + "sectors" + "  /  \(r.crafted) " + "Crafted")
                    }
                    Rule()
                }
                if !p.items.isEmpty {
                    SectionLine(title: "Workshop totals")
                    ForEach(p.items.keys.sorted(), id: \.self) { k in
                        HStack {
                            Text(verbatim: k)
                            Spacer()
                            Micro("×\(p.items[k,default:0])")
                        }
                    }
                }
            }
        case .achievements:
            Page(code: "Personnel distinctions", title: "Achievements") {
                SectionLine(title: "Earned in the field", right: "\(p.badges.count) / 8")
                ForEach(ProgressionSystem.badges, id: \.0) { name, desc, _, _, icon in
                    HStack(spacing: 13) {
                        Image(systemName: icon).font(.system(size: 24, weight: .light)).frame(width: 46, height: 46).background(
                            p.badges.contains(name) ? Color.ink : Color.parchment
                        ).foregroundColor(p.badges.contains(name) ? .paper : .faded)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(verbatim: name).font(displayFont(23))
                            Text(verbatim: desc).font(.system(size: 13)).foregroundColor(.faded)
                        }
                        Spacer()
                        Image(systemName: p.badges.contains(name) ? "checkmark.seal.fill" : "lock").foregroundColor(.faded)
                    }
                    Rule()
                }
            }
        case .settings:
            Page(code: "Field preferences", title: "Settings") {
                SectionLine(title: "Sound & feedback")
                Toggle("Sound effects", isOn: Binding(get: { !vm.settings.muted }, set: { vm.settings.muted = !$0 }))
                HStack {
                    Image(systemName: "speaker.wave.1")
                    Slider(value: $vm.settings.volume)
                    Micro("\(Int(vm.settings.volume*100))%")
                }.accessibilityLabel("Volume")
                Toggle("Haptic feedback", isOn: $vm.settings.haptics)
                SectionLine(title: "Display")
                Toggle("Reduce animations", isOn: $vm.settings.reduced)
                VStack(alignment: .leading) {
                    Text(verbatim: "Weather effects")
                    HStack {
                        Image(systemName: "snowflake")
                        Slider(value: $vm.settings.intensity)
                        Micro("\(Int(vm.settings.intensity*100))%")
                    }
                }
                SectionLine(title: "Local data")
                FieldRow(icon: "hand.raised", title: "Privacy policy") { vm.go(.privacy) }
                FieldRow(icon: "book", title: "Field manual") { vm.go(.about) }
                if vm.avatar != nil { FieldRow(icon: "person.crop.square", title: "Remove photograph") { remove = true } }
                FieldRow(
                    icon: "arrow.counterclockwise", title: "Reset progress",
                    sub: "Clear routes, achievements and the active expedition."
                ) { reset = true }
            }.tint(.rust).alert("Reset all progress?", isPresented: $reset) {
                Button("Cancel", role: .cancel) {}
                Button("Reset progress", role: .destructive) { vm.resetProgress() }
            } message: {
                Text(verbatim: "This permanently clears your expedition records.")
            }.alert("Remove photograph?", isPresented: $remove) {
                Button("Cancel", role: .cancel) {}
                Button("Remove", role: .destructive) { vm.removePhoto() }
            }
        case .privacy:
            Page(code: "Local data", title: "Privacy policy") {
                SectionLine(title: "On this device")
                Text("Frostline runs offline. Your game, play time, settings and explorer name are stored on this device. Frostline does not collect, transmit or share personal data, use analytics or track you.")
                SectionLine(title: "Optional profile photo")
                Text("If you choose a picture in the system photo picker, Frostline saves a cropped copy in your profile. Use Settings → Remove photograph to delete that copy.")
                SectionLine(title: "Managing your records")
                Text("Settings → Reset progress clears your expedition, play time and achievements. Change your name in Dossier → Edit profile. Deleting the app removes its local data.")
            }
        default:
            Page(code: "Operator reference", title: "Field manual") {
                ArtPanel(art: "range", tag: "Frostline · Field edition", title: "Kestrel Massif", height: 168)
                ForEach(Self.manual, id: \.0) { t, b in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(verbatim: t).font(displayFont(25))
                        Text(verbatim: b).font(.system(size: 15)).foregroundColor(.faded).fixedSize(
                            horizontal: false, vertical: true)
                    }
                    Rule()
                }
                Micro("Frostline 1.0 · Offline field edition")
            }
        }
    }
    static let manual = [
        (
            "Choose a mode",
            "In Expedition, reach the rescue station within 30 days. Two clues reveal it on the atlas. Endless Survival lasts as long as you survive. In Challenges, pick an assignment and work toward its stated goal."
        ),
        (
            "Field encounters",
            "Every fourth field action can bring a new encounter. Your sector and earlier choices determine which stories are available. Choose a response to continue your route."
        ),
        (
            "Reading the atlas",
            "Tap a sector, then confirm travel. Only edge-adjacent sectors are reachable in one move. Survey the surrounding area to lift the fog. Different terrain takes one to three hours before weather and fatigue."
        ),
        (
            "Staying warm",
            "Campfires burn for eight hours at their site. Shelter and clothing protect your heat. Low heat and energy slow demanding work. Critical hunger, thirst, cold or exhaustion reduce health each hour."
        ),
        (
            "Supplies and load",
            "Search for provisions or gather local materials. A site has a finite stock. Use items in the pack, or leave some behind. Craft a pack frame for more capacity."
        ),
        (
            "Reading the weather",
            "The twelve-hour outlook uses the same weather sequence as your expedition. Plan difficult crossings around the next clear interval."
        ),
        (
            "The local archive",
            "Every completed action is saved on this device. A world seed repeats the terrain and initial random sequence. Your journal records the cost and outcome of each decision."
        ),
    ]
}

struct PortraitView: View {
    let photo: UIImage?
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.parchment
                if let p = photo {
                    Image(uiImage: p).resizable().scaledToFill().frame(width: geo.size.width, height: geo.size.height).clipped()
                } else {
                    AlpineMark().frame(width: geo.size.width * 0.62, height: geo.size.width * 0.55)
                }
            }.overlay(Rectangle().strokeBorder(Color.hair, lineWidth: 0.8))
        }
    }
}

struct ProfileEditor: View {
    @EnvironmentObject var vm: FieldStore
    @State private var name = ""
    @State private var selection: PhotosPickerItem?
    @State private var candidate: UIImage?
    @State private var zoom: CGFloat = 1
    @State private var offset = CGSize.zero
    @State private var anchor = CGSize.zero
    @State private var remove = false
    @State private var loading = false
    var body: some View {
        Page(code: "Personnel archive", title: "Edit profile") {
            SectionLine(title: "Operator name")
            TextField("Explorer name", text: $name).textInputAutocapitalization(.words).textFieldStyle(.roundedBorder)
            SectionLine(title: "Identification photo")
            if let img = candidate {
                GeometryReader { geo in
                    let side = geo.size.width
                    let scale = max(side / img.size.width, side / img.size.height) * zoom
                    let w = img.size.width * scale
                    let h = img.size.height * scale
                    ZStack {
                        Image(uiImage: img).resizable().frame(width: w, height: h).position(
                            x: side / 2 + offset.width * side, y: side / 2 + offset.height * side)
                    }.frame(width: side, height: side).clipped().contentShape(Rectangle()).gesture(
                        DragGesture().onChanged { value in
                            offset = bounded(
                                CGSize(
                                    width: anchor.width + value.translation.width / side,
                                    height: anchor.height + value.translation.height / side), img: img)
                        }.onEnded { _ in anchor = offset })
                }.aspectRatio(1, contentMode: .fit).frame(maxWidth: 240).frame(maxWidth: .infinity)
                Text(verbatim: "Drag to crop. Adjust scale below.").font(.caption)
                Slider(value: $zoom, in: 1...3).onChange(of: zoom) { _ in
                    offset = bounded(offset, img: img)
                    anchor = offset
                }
            } else {
                PortraitView(photo: remove ? nil : vm.avatar).frame(width: 144, height: 144).frame(maxWidth: .infinity)
            }
            PhotosPicker(selection: $selection, matching: .images) {
                Label("Choose photograph", systemImage: "photo.on.rectangle").frame(maxWidth: .infinity).padding(10)
                    .background(Color.parchment)
            }
            if loading { ProgressView() }
            if candidate != nil || (vm.avatar != nil && !remove) {
                Button("Remove photograph") {
                    candidate = nil
                    selection = nil
                    remove = true
                    loading = false
                }.foregroundColor(.rust)
            }
            Primary(title: "Save profile", id: "save-profile") { save() }.disabled(loading)
        }.tint(.rust).onAppear { name = vm.profile.name }.task(id: selection) {
            guard let chosen = selection else { return }
            loading = true
            defer { if selection == chosen { loading = false } }
            do {
                guard let data = try await chosen.loadTransferable(type: Data.self) else {
                    throw RuleError("The photograph could not be read.")
                }
                try Task.checkCancellation()
                let photo = try vm.portrait.read(data)
                candidate = photo
                zoom = 1
                offset = .zero
                anchor = .zero
                remove = false
            } catch {
                if !Task.isCancelled { vm.message = (error as? RuleError)?.message ?? "The photograph could not be read." }
            }
        }
    }
    func bounded(_ value: CGSize, img: UIImage) -> CGSize {
        let scale = max(1 / img.size.width, 1 / img.size.height) * zoom
        let dx = max(0, (img.size.width * scale - 1) / 2)
        let dy = max(0, (img.size.height * scale - 1) / 2)
        return CGSize(width: value.width.limited(-dx, dx), height: value.height.limited(-dy, dy))
    }
    func save() {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else {
            vm.message = "Enter an explorer name."
            return
        }
        do {
            if let img = candidate {
                try vm.portrait.save(img, zoom: zoom, offset: offset)
            } else if remove {
                try vm.portrait.remove()
            }
            vm.avatar = vm.portrait.load()
            vm.archive.profile.name = String(cleaned.prefix(48))
            vm.save()
            vm.back()
        } catch { vm.message = (error as? RuleError)?.message ?? "The profile could not be saved." }
    }
}
