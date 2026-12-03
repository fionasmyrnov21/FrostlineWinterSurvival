import SpriteKit
import SwiftUI

final class AtlasScene: SKScene {
    private var selectCell: ((Int) -> Void)?
    static let mapSize: CGFloat = 768, margin: CGFloat = 37
    func configure(_ g: Expedition, selected: Int, motion: Bool, choose: @escaping (Int) -> Void) {
        selectCell = choose
        removeAllChildren()
        size = CGSize(width: Self.mapSize, height: Self.mapSize)
        scaleMode = .aspectFit
        let image = AtlasDrawing.render(g, selected: selected)
        let node = SKSpriteNode(texture: SKTexture(image: image), size: size)
        node.anchorPoint = .zero
        addChild(node)
        let side = (size.width - 2 * Self.margin) / 8
        let pos = CGPoint(
            x: Self.margin + (CGFloat(g.position % 8) + 0.5) * side,
            y: size.height - Self.margin - (CGFloat(g.position / 8) + 0.5) * side)
        let ring = SKShapeNode(circleOfRadius: 22)
        ring.position = pos
        ring.strokeColor = UIColor(Color.orange)
        ring.lineWidth = 3
        addChild(ring)
        if motion {
            ring.run(
                .repeatForever(
                    .sequence([
                        .group([.scale(to: 1.55, duration: 1.4), .fadeOut(withDuration: 1.4)]), .scale(to: 1, duration: 0),
                        .fadeIn(withDuration: 0),
                    ])))
        }
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let p = touches.first?.location(in: self) else { return }
        let unit = (Self.mapSize - 2 * Self.margin) / 8
        let x = (p.x - Self.margin) / unit
        let y = (Self.mapSize - p.y - Self.margin) / unit
        if x >= 0, y >= 0, x < 8, y < 8 { selectCell?(Int(y) * 8 + Int(x)) }
    }
}

enum AtlasDrawing {
    static func render(_ g: Expedition, selected: Int) -> UIImage {
        let size = AtlasScene.mapSize
        let margin = AtlasScene.margin
        let step = (size - 2 * margin) / 8
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: CGSize(width: size, height: size), format: format).image { renderer in
            let c = renderer.cgContext
            let dark = UIColor(Color.ink)
            let wash = UIColor(red: 0.77, green: 0.84, blue: 0.81, alpha: 1)
            let light = UIColor(Color.paper)
            let muted = UIColor(Color.faded)
            func stroke(_ pts: [CGPoint], _ col: UIColor, _ width: CGFloat = 1) {
                guard let p = pts.first else { return }
                c.beginPath()
                c.move(to: p)
                for q in pts.dropFirst() { c.addLine(to: q) }
                c.setStrokeColor(col.cgColor)
                c.setLineWidth(width)
                c.strokePath()
            }
            func label(_ text: String, _ p: CGPoint, _ color: UIColor, _ size: CGFloat) {
                let a: [NSAttributedString.Key: Any] = [
                    .font: UIFont.monospacedSystemFont(ofSize: size, weight: .semibold), .foregroundColor: color,
                ]
                let t = text as NSString
                let sz = t.size(withAttributes: a)
                t.draw(at: CGPoint(x: p.x - sz.width / 2, y: p.y - sz.height / 2), withAttributes: a)
            }
            c.setFillColor(UIColor(Color.parchment).cgColor)
            c.fill(CGRect(origin: .zero, size: CGSize(width: size, height: size)))
            for n in 0..<8 {
                label(String(Array("ABCDEFGH")[n]), CGPoint(x: margin + (CGFloat(n) + 0.5) * step, y: 18), muted, 15)
                label(String(n + 1), CGPoint(x: 17, y: margin + (CGFloat(n) + 0.5) * step), muted, 15)
            }
            for i in g.tiles.indices {
                let t = g.tiles[i]
                let x = margin + CGFloat(i % 8) * step
                let y = margin + CGFloat(i / 8) * step
                let r = CGRect(x: x, y: y, width: step, height: step)
                c.saveGState()
                c.clip(to: r)
                c.setFillColor(
                    (t.revealed
                        ? (t.kind == .lake || t.kind == .valley ? UIColor(red: 0.55, green: 0.72, blue: 0.73, alpha: 1) : wash)
                        : UIColor(red: 0.11, green: 0.22, blue: 0.27, alpha: 1)).cgColor)
                c.fill(r)
                var rng = SeededRandom(state: g.seed &+ UInt64(i * 33))
                let col = t.revealed ? muted.withAlphaComponent(0.52) : light.withAlphaComponent(0.14)
                for n in 0..<(t.revealed ? 15 : 0) {
                    var path: [CGPoint] = []
                    for j in 0...21 {
                        let xx = CGFloat(j) * step / 20
                        let yy =
                            CGFloat(n) * 8 - 15 + sin((xx + x) * 0.018 + (y * 0.003)) * 7 + cos((xx + x) * 0.048 + y * 0.014) * 3
                        path.append(CGPoint(x: x + xx, y: y + yy))
                    }
                    stroke(path, col, 0.85)
                }
                if t.revealed {
                    for _ in 0..<(t.kind == .forest ? 13 : 4) {
                        let xx = x + CGFloat(rng.index(70) + 8)
                        let yy = y + CGFloat(rng.index(59) + 13)
                        if t.kind == .forest || t.kind == .plain {
                            stroke(
                                [
                                    CGPoint(x: xx - 4, y: yy + 6), CGPoint(x: xx, y: yy - 6), CGPoint(x: xx + 4, y: yy + 6),
                                    CGPoint(x: xx - 4, y: yy + 6),
                                ], muted, 1.3)
                            stroke([CGPoint(x: xx, y: yy), CGPoint(x: xx, y: yy + 9)], muted)
                        } else if t.kind == .pass || t.kind == .cave {
                            stroke(
                                [CGPoint(x: xx - 9, y: yy + 7), CGPoint(x: xx, y: yy - 6), CGPoint(x: xx + 11, y: yy + 7)], muted,
                                1.5)
                        }
                    }
                    if t.kind.landmark || t.kind == .lake {
                        let symbol =
                            t.kind == .rescue
                            ? "antenna.radiowaves.left.and.right"
                            : t.kind == .camp
                                ? "tent.fill" : t.kind == .cave ? "triangle.fill" : t.kind == .lake ? "water.waves" : "house.fill"
                        UIImage(systemName: symbol)?.withTintColor(dark, renderingMode: .alwaysOriginal).draw(
                            in: CGRect(x: r.midX - 12, y: r.midY - 11, width: 24, height: 22))
                    }
                } else {
                    label("·", CGPoint(x: r.midX, y: r.midY), light.withAlphaComponent(0.4), 20)
                }
                c.restoreGState()
                c.setStrokeColor(muted.withAlphaComponent(0.55).cgColor)
                c.setLineWidth(1)
                c.stroke(r)
                if i == selected {
                    c.setStrokeColor(UIColor(Color.orange).cgColor)
                    c.setLineWidth(5)
                    c.stroke(r.insetBy(dx: 2.5, dy: 2.5))
                }
                if i == g.position {
                    let p = CGRect(x: r.midX - 17, y: r.midY - 17, width: 34, height: 34)
                    c.setFillColor(UIColor(Color.rust).cgColor)
                    c.fillEllipse(in: p)
                    c.setStrokeColor(light.cgColor)
                    c.setLineWidth(3)
                    c.strokeEllipse(in: p)
                    label("▲", CGPoint(x: r.midX, y: r.midY), light, 16)
                } else if t.visited {
                    c.setFillColor(UIColor(Color.rust).cgColor)
                    c.fillEllipse(in: CGRect(x: r.maxX - 12, y: r.maxY - 12, width: 6, height: 6))
                }
            }
            c.saveGState()
            let fog = CGMutablePath()
            for i in g.tiles.indices where !g.tiles[i].revealed {
                fog.addRect(
                    CGRect(
                        x: margin + CGFloat(i % 8) * step + 1, y: margin + CGFloat(i / 8) * step + 1, width: step - 2,
                        height: step - 2))
            }
            c.addPath(fog)
            c.clip()
            let centers: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                (0.39, 0.28, 1.0, 0.66), (1.04, 0.69, 0.64, 1.35), (-0.15, 0.84, 0.83, 1.24),
            ]
            for (index, hill) in centers.enumerated() {
                let center = CGPoint(x: hill.0 * size, y: hill.1 * size)
                for band in 1...23 {
                    let path = CGMutablePath()
                    for k in 0...120 {
                        let angle = CGFloat(k) * 2 * CGFloat.pi / 120
                        let phase = CGFloat(index) + CGFloat(g.seed % 37) * 0.024
                        let radius =
                            CGFloat(band) * 8.4 * (1 + 0.18 * sin(angle * 3 + phase) + 0.085 * cos(angle * 5 - phase)) + CGFloat(
                                band) * 0.38 * sin(angle * 8 + CGFloat(band) * 0.12)
                        let pt = CGPoint(
                            x: center.x + cos(angle) * radius * hill.2 + sin(angle) * radius * 0.39,
                            y: center.y + sin(angle) * radius * hill.3)
                        if k == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                    }
                    c.addPath(path)
                    c.setStrokeColor(UIColor(Color.blueIce).withAlphaComponent(band % 5 == 0 ? 0.49 : 0.25).cgColor)
                    c.setLineWidth(band % 5 == 0 ? 1.65 : 1.05)
                    c.strokePath()
                }
            }
            if [19, 20, 21, 27, 28, 29].allSatisfy({ !g.tiles[$0].revealed }) {
                let box = CGRect(x: margin + step * 3.2, y: margin + step * 2.7, width: step * 2.5, height: 26)
                c.setFillColor(UIColor(red: 0.11, green: 0.22, blue: 0.27, alpha: 0.94).cgColor)
                c.fill(box)
                label(
                    "Unsurveyed".uppercased(), CGPoint(x: box.midX, y: box.midY),
                    UIColor(Color.paper).withAlphaComponent(0.82), 16)
            }
            c.restoreGState()
            let trail = g.trail ?? [g.position]
            for (from, to) in zip(trail, trail.dropFirst()).suffix(12) {
                guard g.tiles.indices.contains(from), g.tiles.indices.contains(to) else { continue }
                let dx = CGFloat(to % 8 - from % 8)
                let dy = CGFloat(to / 8 - from / 8)
                for k in 1...4 {
                    let t = CGFloat(k) / 5
                    let side = CGFloat(k % 2 == 0 ? 2 : -2)
                    let x = margin + (CGFloat(from % 8) + 0.5 + dx * t) * step + dy * side
                    let y = margin + (CGFloat(from / 8) + 0.5 + dy * t) * step - dx * side
                    c.setFillColor(UIColor(Color.rust).withAlphaComponent(0.90).cgColor)
                    c.fillEllipse(in: CGRect(x: x - 2, y: y - 3, width: dx == 0 ? 3 : 6, height: dx == 0 ? 6 : 3))
                }
            }
            label("N ↑", CGPoint(x: size - 42, y: size - 16), dark, 16)
        }
    }
}

struct MapBoard: View {
    @EnvironmentObject var vm: FieldStore
    @Environment(\.accessibilityReduceMotion) var reduce
    let g: Expedition
    @State private var scene = AtlasScene()
    var body: some View {
        SpriteView(scene: scene, preferredFramesPerSecond: 20).aspectRatio(1, contentMode: .fit).onAppear { draw() }.onChange(
            of: vm.mapSelection
        ) { _ in draw() }.onChange(of: g) { _ in draw() }.accessibilityLabel("Sector map")
    }
    func draw() {
        scene.configure(g, selected: vm.mapSelection, motion: !reduce && !vm.settings.reduced) {
            vm.mapSelection = $0
            vm.tap()
        }
    }
}
