import SwiftUI

struct FieldRoot: View {
    @EnvironmentObject var vm: FieldStore
    var fieldTabs: Bool { [.field, .map, .inventory, .craft, .status, .shelter, .forecast, .journal].contains(vm.screen) }
    var indexTabs: Bool { [.home, .profile, .stats, .achievements].contains(vm.screen) }
    var body: some View {
        ZStack {
            Paper()
            VStack(spacing: 0) {
                FieldHeader(
                    home: vm.screen == .home, trail: fieldTabs ? "Expedition control" : "Polar survey division",
                    right: fieldTabs ? "pause.fill" : vm.screen == .settings ? "info" : "slider.horizontal.3",
                    target: fieldTabs ? .pause : vm.screen == .settings ? .about : .settings)
                Rule().padding(.horizontal, 21)
                Group {
                    switch vm.screen {
                    case .home: Basecamp()
                    case .modes, .trials, .difficulty, .intro: SetupPage()
                    case .profile, .edit, .achievements, .stats, .settings, .about: ArchivePage()
                    default: if let g = vm.game { ExpeditionPages(g: g) } else { Basecamp() }
                    }
                }.id(vm.screen).frame(maxWidth: .infinity, maxHeight: .infinity)
                if fieldTabs || indexTabs { FieldTabs(inGame: fieldTabs) }
            }
        }.buttonStyle(.plain).foregroundColor(.ink)
            .alert("Field notice", isPresented: Binding(get: { vm.message != nil }, set: { if !$0 { vm.message = nil } })) {
                Button("Close") { vm.message = nil }
            } message: {
                Text(verbatim: vm.message ?? "")
            }
    }
}

struct Basecamp: View {
    @EnvironmentObject var vm: FieldStore
    var body: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Micro("Expedition atlas", .rust)
                        Spacer()
                        Micro("VOL. I  /  KESTREL", .faded, 9)
                    }.padding(.top, 18)
                    Text("FROSTLINE").font(displayFont(100)).tracking(-4).lineLimit(1).minimumScaleFactor(0.55).frame(
                        maxWidth: .infinity, alignment: .leading
                    ).padding(.vertical, -9).accessibilityAddTraits(.isHeader)
                    Text(verbatim: "A turn-based winter survival expedition.").font(.system(size: 15, weight: .medium))
                        .foregroundColor(.faded).padding(.bottom, 15)
                    ZStack(alignment: .bottomLeading) {
                        Plate(name: "range")
                        VStack {
                            HStack {
                                HStack(spacing: 6) {
                                    Circle().fill(Color.orange).frame(width: 6, height: 6)
                                    Micro("Northern sector", .white, 8.5)
                                }.padding(7).background(Color.ink)
                                Spacer()
                            }
                            Spacer()
                        }.padding(12)
                        LinearGradient(colors: [.clear, .black.opacity(0.52)], startPoint: .center, endPoint: .bottom)
                        HStack(alignment: .bottom) {
                            VStack(alignment: .leading, spacing: 1) {
                                Micro("Topographic plate 01", .white.opacity(0.9), 8.5)
                                Text(verbatim: "Kestrel Massif").font(displayFont(34)).foregroundColor(.white)
                            }
                            Spacer()
                            Image(systemName: "scope").font(.system(size: 25, weight: .thin)).foregroundColor(.white)
                        }.padding(14)
                    }.frame(height: max(205, geo.size.height - 286)).clipped()
                    HStack {
                        Micro("68°24′ N  /  149°12′ W", .faded, 8)
                        Spacer()
                        Micro("1 : 50 000", .faded, 8)
                    }.padding(.vertical, 7)
                    Primary(title: vm.active ? "Resume expedition" : "Begin expedition", id: "home-primary") {
                        if vm.active { vm.resume() } else { vm.prepareRun() }
                    }
                    HStack {
                        Image(systemName: vm.active ? "plus" : "book").font(.system(size: 13))
                        Button {
                            if vm.active { vm.prepareRun() } else { vm.go(.about) }
                        } label: {
                            Micro(vm.active ? "New expedition" : "Field manual", .ink)
                        }
                        Spacer()
                        Micro("FIELD ED.  /  01", .faded, 8)
                    }.padding(.vertical, 14)
                }.padding(.horizontal, 21)
            }.scrollIndicators(.hidden)
        }
    }
}

struct SetupPage: View {
    @EnvironmentObject var vm: FieldStore
    @State private var confirm = false
    @FocusState private var editingSeed: Bool
    var body: some View {
        switch vm.screen {
        case .modes:
            Page(code: "Field operations", title: "Select a mode") {
                ForEach(Array(Mode.allCases.enumerated()), id: \.offset) { idx, mode in
                    Button {
                        vm.selectedMode = mode
                        vm.selectedTrial = nil
                        vm.go(mode == .challenges ? .trials : .difficulty)
                    } label: {
                        ZStack(alignment: .bottomLeading) {
                            Plate(name: ["station", "river", "pass"][idx])
                            LinearGradient(
                                colors: [.black.opacity(0.05), .ink.opacity(0.13), .black.opacity(0.82)], startPoint: .top,
                                endPoint: .bottom)
                            VStack(alignment: .leading, spacing: 1) {
                                Micro(["30-day campaign", "Open-ended survival", "15 field assignments"][idx], .white, 9)
                                HStack {
                                    Text(verbatim: mode.rawValue).font(displayFont(34))
                                    Spacer()
                                    Image(systemName: "arrow.up.right").font(.system(size: 20))
                                }
                            }.foregroundColor(.white).padding(14)
                        }.frame(height: 157).clipped().contentShape(Rectangle())
                    }.accessibilityLabel(mode.rawValue).accessibilityAddTraits(.isButton).accessibilityIdentifier(
                        "mode-" + String(idx))
                }
            }
        case .trials:
            Page(code: "Challenge register", title: "Assignments") {
                ForEach(Array(Trial.all.enumerated()), id: \.offset) { idx, t in
                    Button {
                        vm.selectedTrial = t
                        vm.selectedDifficulty = t.difficulty
                        vm.go(.intro)
                    } label: {
                        HStack(spacing: 14) {
                            Micro(String(format: "%02d", idx + 1), .rust, 14)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: t.id).font(displayFont(24))
                                Text(verbatim: t.goal).font(.system(size: 13))
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right")
                        }.frame(maxWidth: .infinity, alignment: .leading)
                    }.accessibilityIdentifier("trial-" + String(idx))
                    Rule()
                }
            }
        case .difficulty:
            Page(code: "Expedition parameters", title: "Difficulty") {
                ArtPanel(art: "pass", tag: "Weather exposure", title: "The high pass", height: 165)
                ForEach(Array(Difficulty.allCases.enumerated()), id: \.offset) { i, d in
                    Button {
                        vm.selectedDifficulty = d
                        vm.tap()
                    } label: {
                        HStack(spacing: 13) {
                            Image(systemName: vm.selectedDifficulty == d ? "largecircle.fill.circle" : "circle").foregroundColor(
                                .rust)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(verbatim: d.rawValue).font(displayFont(25))
                                Text(
                                    verbatim: [
                                        "Clear skies, full provisions and gentler exposure.",
                                        "Cloud cover, leaner supplies and greater heat loss.",
                                        "Snow at departure, worn clothing and severe exposure.",
                                    ][i]
                                ).font(.system(size: 13)).foregroundColor(.faded)
                            }
                            Spacer()
                        }.padding(13).frame(maxWidth: .infinity, alignment: .leading).background(
                            vm.selectedDifficulty == d ? Color.parchment : .clear
                        ).overlay(Rectangle().strokeBorder(vm.selectedDifficulty == d ? Color.ink : Color.hair, lineWidth: 0.8))
                    }.accessibilityIdentifier("difficulty-" + String(i))
                }
                Primary(title: "Read briefing", id: "briefing") { vm.go(.intro) }
            }
        default:
            Page(code: vm.selectedMode.rawValue, title: "Field briefing") {
                ArtPanel(art: "station", tag: "Northern relay network", title: "Station Kestrel", height: 215)
                Text(verbatim: vm.selectedTrial?.id ?? (vm.selectedMode == .endless ? "Hold the line" : "Beyond radio range"))
                    .font(displayFont(31))
                Text(
                    verbatim: vm.selectedTrial?.goal
                        ?? (vm.selectedMode == .endless
                            ? "The supply flight is gone. Build a winter camp and keep your journal running as the seasons grow colder."
                            : "Your survey flight went down south of Kestrel Massif. The radio is silent. Reach the rescue station to the northeast before the thirtieth day ends.")
                ).font(.system(size: 16)).fixedSize(horizontal: false, vertical: true)
                SectionLine(title: "World seed", right: vm.selectedDifficulty.rawValue)
                HStack {
                    TextField("World seed", text: $vm.seedText).keyboardType(.numberPad).font(labelFont(16)).focused(
                        $editingSeed
                    ).accessibilityIdentifier("world-seed")
                    if editingSeed { Button("Done") { editingSeed = false }.accessibilityIdentifier("seed-done") }
                    Button {
                        vm.seedText = String(UInt64.random(in: 100000...999999))
                        vm.tap()
                    } label: {
                        Image(systemName: "shuffle").frame(width: 40, height: 30)
                    }.accessibilityLabel("Random seed")
                }.padding(10).overlay(Rectangle().strokeBorder(Color.hair, lineWidth: 0.8).allowsHitTesting(false))
                Primary(title: "Enter the field", id: "begin") { if vm.active { confirm = true } else { vm.begin() } }
            }.alert("Close the current expedition?", isPresented: $confirm) {
                Button("Cancel", role: .cancel) {}
                Button("Begin expedition", role: .destructive) { vm.begin() }
            } message: {
                Text(verbatim: "Your current route will be added to your records.")
            }
        }
    }
}
