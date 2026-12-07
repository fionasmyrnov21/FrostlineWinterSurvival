import SwiftUI

extension Color {
    init(hex: Int) {
        self.init(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
    static let paper = Color(hex: 0xE8F0F5), parchment = Color(hex: 0xD7E3E7), ink = Color(hex: 0x0B1928),
        faded = Color(hex: 0x536779), rust = Color(hex: 0xB44326), orange = Color(hex: 0xFFB35C), hair = Color(hex: 0xA2B0B7),
        blueIce = Color(hex: 0x78BDD4)
}

func displayFont(_ size: CGFloat) -> Font { .custom("AvenirNextCondensed-Heavy", fixedSize: size) }
func labelFont(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
    .system(size: size, weight: weight, design: .monospaced)
}

struct Micro: View {
    var s: String, color: Color, size: CGFloat
    init(_ s: String, _ color: Color = .faded, _ size: CGFloat = 10) {
        self.s = s
        self.color = color
        self.size = size
    }
    var body: some View {
        Text(verbatim: s.uppercased()).font(labelFont(size, .semibold)).tracking(1.05).foregroundColor(color)
    }
}

struct AlpineMark: View {
    var body: some View {
        Canvas { c, s in
            let k = s.width / 38
            c.scaleBy(x: k, y: k)
            var peak = Path()
            peak.move(to: CGPoint(x: 1, y: 29))
            peak.addLine(to: CGPoint(x: 15, y: 7))
            peak.addLine(to: CGPoint(x: 20, y: 14))
            peak.addLine(to: CGPoint(x: 25, y: 4))
            peak.addLine(to: CGPoint(x: 38, y: 29))
            peak.closeSubpath()
            c.fill(peak, with: .color(.ink))
            var snow = Path()
            snow.move(to: CGPoint(x: 6, y: 25))
            snow.addLine(to: CGPoint(x: 15, y: 11))
            snow.addLine(to: CGPoint(x: 19, y: 18))
            snow.addLine(to: CGPoint(x: 15, y: 16))
            snow.addLine(to: CGPoint(x: 12, y: 21))
            snow.addLine(to: CGPoint(x: 12, y: 18))
            snow.closeSubpath()
            c.fill(snow, with: .color(.paper))
            var line = Path()
            line.move(to: CGPoint(x: 19, y: 25))
            line.addLine(to: CGPoint(x: 25, y: 10))
            line.addLine(to: CGPoint(x: 29, y: 19))
            line.addLine(to: CGPoint(x: 25, y: 16))
            line.closeSubpath()
            c.fill(line, with: .color(.paper))
            c.fill(Path(ellipseIn: CGRect(x: 2, y: 3, width: 6, height: 6)), with: .color(.rust))
        }.accessibilityHidden(true)
    }
}

struct Paper: View {
    var body: some View {
        ZStack {
            Color.paper
            Canvas { c, s in
                var rng = SeededRandom(state: 7264)
                for _ in 0..<Int(s.width * s.height / 95) {
                    let x = CGFloat(rng.index(10000)) / 10000 * s.width
                    let y = CGFloat(rng.index(10000)) / 10000 * s.height
                    c.fill(
                        Path(CGRect(x: x, y: y, width: CGFloat(rng.index(3) + 1) / 2, height: 0.6)),
                        with: .color(.ink.opacity(0.065)))
                }
            }.allowsHitTesting(false)
        }.ignoresSafeArea()
    }
}

struct Rule: View { var body: some View { Rectangle().fill(Color.hair.opacity(0.8)).frame(height: 0.75) } }

struct Plate: View {
    var name: String
    var body: some View {
        GeometryReader { geo in
            if let ui = PlateCache.image(name) {
                Image(uiImage: ui).resizable().scaledToFill().frame(width: geo.size.width, height: geo.size.height).clipped()
            }
        }.clipped().allowsHitTesting(false).accessibilityHidden(true)
    }
}

enum PlateCache {
    static let images: [String: UIImage] = Dictionary(
        uniqueKeysWithValues: ["range", "pass", "camp", "station", "pack", "compass", "river"].compactMap { name in
            guard let url = Bundle.main.url(forResource: name, withExtension: "jpg"), let img = UIImage(contentsOfFile: url.path)
            else { return nil }
            return (name, img)
        })
    static func image(_ name: String) -> UIImage? { images[name] }
}

struct FieldHeader: View {
    @EnvironmentObject var vm: FieldStore
    var home = false
    var trail = "Field operations"
    var right = "slider.horizontal.3"
    var target = Screen.settings
    var body: some View {
        HStack(spacing: 9) {
            if home {
                AlpineMark().frame(width: 39, height: 32)
            } else {
                Button {
                    vm.back()
                } label: {
                    Image(systemName: "arrow.left").font(.system(size: 18, weight: .medium)).frame(
                        width: 36, height: 39, alignment: .leading)
                }.accessibilityLabel("Back").accessibilityIdentifier("back")
            }
            VStack(alignment: .leading, spacing: 1) {
                Text("FROSTLINE").font(displayFont(17)).tracking(1.45)
                Micro(trail, .faded, 8)
            }
            Spacer()
            Button {
                vm.go(target)
            } label: {
                Image(systemName: right).font(.system(size: 17, weight: .medium)).frame(width: 40, height: 38).overlay(
                    Rectangle().stroke(Color.ink.opacity(0.4), lineWidth: 0.8))
            }.accessibilityLabel(target.rawValue.capitalized).accessibilityIdentifier("header-" + target.rawValue)
        }.foregroundColor(.ink).padding(.horizontal, 21).padding(.top, 3).padding(.bottom, 10)
    }
}

struct Heading: View {
    let code: String, title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 7) {
                Rectangle().fill(Color.rust).frame(width: 16, height: 2)
                Micro(code, .rust)
            }
            Text(verbatim: title.uppercased()).font(displayFont(47)).tracking(-1.6).foregroundColor(.ink).lineLimit(1)
                .minimumScaleFactor(0.55)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SectionLine: View {
    var title: String, right: String = ""
    var body: some View {
        HStack(spacing: 9) {
            Micro(title, .ink)
            Rectangle().fill(Color.hair).frame(height: 0.7)
            if !right.isEmpty { Micro(right, .faded, 9) }
        }
    }
}

struct Primary: View {
    var title: String, icon: String = "arrow.up.right", id: String = ""
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack {
                Text(verbatim: title).font(.system(size: 17, weight: .bold))
                Spacer()
                Image(systemName: icon).font(.system(size: 18, weight: .semibold))
            }.foregroundColor(.white).padding(.horizontal, 18).frame(height: 52).background(Color.rust)
        }.accessibilityIdentifier(id.isEmpty ? title : id)
    }
}

struct FieldRow: View {
    var icon: String, title: String, sub: String = "", trailing: String = "", id: String = ""
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon).font(.system(size: 18, weight: .medium)).foregroundColor(.rust).frame(width: 26)
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: title).font(.system(size: 16, weight: .semibold))
                    if !sub.isEmpty {
                        Text(verbatim: sub).font(.system(size: 12)).foregroundColor(.faded).fixedSize(
                            horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 4)
                if !trailing.isEmpty { Micro(trailing, .faded, 10) }
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundColor(.faded)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 11).contentShape(Rectangle())
        }.foregroundColor(.ink).accessibilityIdentifier(id.isEmpty ? title : id)
    }
}

struct Page<Content: View>: View {
    let code: String, title: String
    @ViewBuilder var content: () -> Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 17) {
                Heading(code: code, title: title)
                content()
            }.padding(.horizontal, 21).padding(.top, 10).padding(.bottom, 22)
        }.scrollDismissesKeyboard(.interactively)
    }
}

struct ArtPanel: View {
    var art: String, tag: String, title: String, height: CGFloat = 220
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Plate(name: art)
            LinearGradient(colors: [.clear, .ink.opacity(0.15), .black.opacity(0.73)], startPoint: .center, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 1) {
                Micro(tag, .white, 9)
                Text(verbatim: title).font(displayFont(31)).foregroundColor(.white)
            }.padding(14)
        }.frame(height: height).clipped().overlay(Rectangle().strokeBorder(Color.ink.opacity(0.45), lineWidth: 0.7))
    }
}

struct FieldTabs: View {
    @EnvironmentObject var vm: FieldStore
    var inGame: Bool
    var tabs: [(Screen, String, String)] {
        inGame
            ? [
                (.field, "Field", "location.north"), (.map, "Map", "map"), (.inventory, "Pack", "backpack"),
                (.journal, "Journal", "book"),
            ] : [(.home, "Basecamp", "tent"), (.stats, "Records", "chart.bar"), (.profile, "Dossier", "person.crop.rectangle")]
    }
    var body: some View {
        VStack(spacing: 0) {
            Rule()
            HStack(spacing: 0) {
                ForEach(tabs, id: \.0) { s, name, icon in
                    let on =
                        vm.screen == s || (s == .field && [.status, .shelter, .forecast].contains(vm.screen))
                        || (s == .inventory && vm.screen == .craft) || (s == .stats && vm.screen == .achievements)
                    Button {
                        vm.tap()
                        vm.root(s)
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: icon).font(.system(size: 17, weight: on ? .bold : .regular))
                            Micro(name, on ? .rust : .faded, 8.5)
                        }.frame(maxWidth: .infinity).padding(.top, 11).padding(.bottom, 4).foregroundColor(on ? .rust : .faded)
                            .overlay(alignment: .top) { if on { Rectangle().fill(Color.rust).frame(width: 26, height: 2) } }
                    }.accessibilityIdentifier("tab-" + s.rawValue)
                }
            }
        }.background(Color.paper)
    }
}
